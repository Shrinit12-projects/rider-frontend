import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../../auth/auth.dart';
import 'party.dart';

String? riderIdFromAccessToken(String? token) {
  if (token == null || token.trim().isEmpty) return null;
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (claims is! Map<String, dynamic>) return null;
    final id = claims['rider_id'] ?? claims['riderId'];
    return id is String && id.trim().isNotEmpty ? id.trim() : null;
  } on FormatException {
    return null;
  }
}

class PartyApi {
  static const _baseUrl = 'https://wanderer.reistta.com';
  static const _timeout = Duration(seconds: 20);

  static Future<List<Party>> list(String token) async {
    final value = await _request('GET', '/parties', token);
    final list = value is List
        ? value
        : (value is Map ? value['parties'] : null);
    if (list is! List) {
      throw const AuthException('The server returned an invalid party list.');
    }
    return list
        .whereType<Map>()
        .map((item) => Party.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<Party> create(
    String token,
    String name,
    String region,
    String riderId,
  ) async {
    final value = await _request('POST', '/parties', token, {
      'name': name,
      'home_region': region,
      'members': [
        {'rider_id': riderId},
      ],
    });
    return _party(value);
  }

  static Future<Party> get(String token, String id) async => _party(
    await _request('GET', '/parties/${Uri.encodeComponent(id)}', token),
  );

  static Future<void> invite(
    String token,
    String partyId,
    String riderId,
  ) async {
    await _request(
      'POST',
      '/parties/${Uri.encodeComponent(partyId)}/invites',
      token,
      {'rider_id': riderId},
    );
  }

  static Future<void> setRole(
    String token,
    String partyId,
    String riderId,
    String role,
  ) async {
    await _request(
      'PUT',
      '/parties/${Uri.encodeComponent(partyId)}/members/${Uri.encodeComponent(riderId)}/role',
      token,
      {'role': role},
    );
  }

  static Future<void> removeMember(
    String token,
    String partyId,
    String riderId,
  ) async => _request(
    'DELETE',
    '/parties/${Uri.encodeComponent(partyId)}/members/${Uri.encodeComponent(riderId)}',
    token,
  );

  static Future<void> leave(String token, String partyId) async =>
      _request('POST', '/parties/${Uri.encodeComponent(partyId)}/leave', token);

  static Future<void> delete(String token, String partyId) async =>
      _request('DELETE', '/parties/${Uri.encodeComponent(partyId)}', token);

  static Party _party(dynamic value) {
    if (value is Map<String, dynamic>) return Party.fromJson(value);
    if (value is Map) return Party.fromJson(Map<String, dynamic>.from(value));
    throw const AuthException('The server returned invalid party details.');
  }

  static Future<dynamic> _request(
    String method,
    String path,
    String token, [
    Map<String, dynamic>? payload,
  ]) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client
          .openUrl(method, Uri.parse('$_baseUrl$path'))
          .timeout(_timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (payload != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(payload));
      }
      final response = await request.close().timeout(_timeout);
      final body = await utf8.decoder.bind(response).join().timeout(_timeout);
      dynamic decoded;
      if (body.trim().isNotEmpty) {
        try {
          decoded = jsonDecode(body);
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic>
            ? AuthApi.responseMessage(decoded, body.trim())
            : body.trim().isEmpty
            ? 'Party request failed. Please try again.'
            : body.trim();
        throw AuthException(message, statusCode: response.statusCode);
      }
      return decoded;
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException('The request timed out. Please try again.');
    } on SocketException {
      throw const AuthException(
        'Unable to reach the server. Check your connection.',
      );
    } on HttpException {
      throw const AuthException('A network error occurred. Please try again.');
    } finally {
      client.close(force: true);
    }
  }
}

class PartyController extends GetxController {
  PartyController(this._auth);
  final AuthController _auth;

  final parties = <Party>[].obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  String? get currentRiderId => riderIdFromAccessToken(_auth.savedAccessToken);

  Future<T> _authorized<T>(Future<T> Function(String token) action) async {
    var token = _auth.savedAccessToken;
    if (token == null || token.isEmpty) {
      throw const AuthException('Please sign in again to manage parties.');
    }
    try {
      return await action(token);
    } on AuthException catch (error) {
      if (error.statusCode != HttpStatus.unauthorized) rethrow;
      token = await _auth.refreshAccessToken();
      return action(token);
    }
  }

  Future<void> loadParties() async {
    isLoading.value = true;
    try {
      parties.assignAll(await _authorized(PartyApi.list));
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not load parties', error.message);
    } finally {
      isLoading.value = false;
    }
  }

  Future<Party?> loadParty(String id) async {
    try {
      return await _authorized((token) => PartyApi.get(token, id));
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not load party', error.message);
      return null;
    }
  }

  Future<bool> createParty({
    required String name,
    required String region,
    required String invitedRiderId,
  }) async => _mutate(() async {
    await _authorized(
      (token) => PartyApi.create(token, name, region, invitedRiderId),
    );
    await loadParties();
  });

  Future<bool> invite(String partyId, String riderId) async =>
      _mutate(() async {
        await _authorized((token) => PartyApi.invite(token, partyId, riderId));
        AppFeedback.showToast(
          'Invite sent',
          'The rider has been invited.',
          success: true,
        );
      });

  Future<bool> changeRole(String partyId, String riderId, String role) async =>
      _mutate(() async {
        await _authorized(
          (token) => PartyApi.setRole(token, partyId, riderId, role),
        );
      });

  Future<bool> removeMember(String partyId, String riderId) async =>
      _mutate(() async {
        await _authorized(
          (token) => PartyApi.removeMember(token, partyId, riderId),
        );
      });

  Future<bool> leave(String partyId) async => _mutate(() async {
    await _authorized((token) => PartyApi.leave(token, partyId));
    parties.removeWhere((party) => party.id == partyId);
  });

  Future<bool> deleteParty(String partyId) async => _mutate(() async {
    await _authorized((token) => PartyApi.delete(token, partyId));
    parties.removeWhere((party) => party.id == partyId);
  });

  Future<bool> _mutate(Future<void> Function() action) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      await action();
      return true;
    } on AuthException catch (error) {
      AppFeedback.showToast('Party update failed', error.message);
      return false;
    } finally {
      isSaving.value = false;
    }
  }
}

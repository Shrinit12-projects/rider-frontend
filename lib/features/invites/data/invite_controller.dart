import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../../auth/auth.dart';
import 'invite.dart';

enum InviteDirection { received, sent }

enum InviteTypeFilter { all, rides, parties }

class InviteController extends GetxController {
  InviteController(this._auth);
  final AuthController _auth;

  static const _baseUrl = 'https://wanderer.reistta.com';
  static const _timeout = Duration(seconds: 20);
  final received = <RidePartyInvite>[].obs;
  final sent = <RidePartyInvite>[].obs;
  final receivedCounts = const InviteCounts().obs;
  final sentCounts = const InviteCounts().obs;
  final isLoading = false.obs;
  final isUpdating = <String>{}.obs;
  final direction = InviteDirection.received.obs;
  final typeFilter = InviteTypeFilter.all.obs;

  int get pendingCount => receivedCounts.value.pending;

  List<RidePartyInvite> get visibleInvites {
    final source = direction.value == InviteDirection.received
        ? received
        : sent;
    return source.where((invite) {
      switch (typeFilter.value) {
        case InviteTypeFilter.all:
          return true;
        case InviteTypeFilter.rides:
          return !invite.isParty;
        case InviteTypeFilter.parties:
          return invite.isParty;
      }
    }).toList();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      await Future.wait([_loadReceived(), _loadSent()]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadReceived() async {
    try {
      await _loadReceived();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadReceived() async {
    try {
      final value = await _authorized(
        (token) => _request('GET', '/invites?type=all', token),
      );
      final data = _responseData(value);
      received.assignAll(_parseInvites(data['invites']));
      receivedCounts.value = InviteCounts.fromJson(
        data['counts'],
        fallback: received.length,
      );
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not load invites', error.message);
    }
  }

  Future<void> _loadSent() async {
    try {
      final value = await _authorized(
        (token) => _request('GET', '/invites/sent?type=all', token),
      );
      final data = _responseData(value);
      sent.assignAll(_parseInvites(data['invites']));
      sentCounts.value = InviteCounts.fromJson(
        data['counts'],
        fallback: sent.where((invite) => invite.status == 'pending').length,
      );
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not load sent invites', error.message);
    }
  }

  Future<bool> respond(RidePartyInvite invite, {required bool accept}) async {
    if (isUpdating.contains(invite.id)) return false;
    isUpdating.add(invite.id);
    try {
      await _authorized(
        (token) => _request(
          'PATCH',
          '/invites/${Uri.encodeComponent(invite.id)}',
          token,
          {'status': accept ? 'accepted' : 'rejected'},
        ),
      );
      await load();
      AppFeedback.showToast(
        accept ? 'Invite accepted' : 'Invite declined',
        invite.heading,
        success: accept,
      );
      return true;
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not update invite', error.message);
      return false;
    } finally {
      isUpdating.remove(invite.id);
    }
  }

  List<RidePartyInvite> _parseInvites(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map(
          (item) => RidePartyInvite.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Map<String, dynamic> _responseData(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const AuthException('The server returned invalid invite data.');
  }

  Future<T> _authorized<T>(Future<T> Function(String token) action) async {
    var token = _auth.savedAccessToken;
    if (token == null || token.isEmpty) {
      throw const AuthException('Please sign in again to view your invites.');
    }
    try {
      return await action(token);
    } on AuthException catch (error) {
      if (error.statusCode != HttpStatus.unauthorized) rethrow;
      token = await _auth.refreshAccessToken();
      return action(token);
    }
  }

  Future<dynamic> _request(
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
            ? 'Invite request failed. Please try again.'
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

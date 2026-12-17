import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';

import '../../../shared/widgets/app_widgets.dart';
import '../../auth/auth.dart';
import 'bike.dart';

class BikeApi {
  static const _baseUrl = 'https://wanderer.reistta.com';
  static const _timeout = Duration(seconds: 20);

  static Future<List<Bike>> list(String token) async {
    final response = await _request('GET', '/bikes', token);
    if (response is! List) {
      throw const AuthException('The server returned an invalid bike list.');
    }
    return response
        .whereType<Map<String, dynamic>>()
        .map(Bike.fromJson)
        .toList();
  }

  static Future<Bike> get(String token, String id) async {
    final response = await _request('GET', '/bikes/$id', token);
    if (response is! Map<String, dynamic>) {
      throw const AuthException('The server returned invalid bike details.');
    }
    return Bike.fromJson(response);
  }

  static Future<Bike> create(String token, Map<String, dynamic> data) async {
    final response = await _request('POST', '/bikes', token, data);
    if (response is! Map<String, dynamic>) {
      throw const AuthException('The server returned invalid bike details.');
    }
    return Bike.fromJson(response);
  }

  static Future<Bike> update(
    String token,
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _request('PUT', '/bikes/$id', token, data);
    if (response is! Map<String, dynamic>) {
      throw const AuthException('The server returned invalid bike details.');
    }
    return Bike.fromJson(response);
  }

  static Future<void> delete(String token, String id) async {
    await _request('DELETE', '/bikes/$id', token);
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
            ? 'Bike request failed. Please try again.'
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

class BikeController extends GetxController {
  BikeController(this._auth);

  final AuthController _auth;
  final bikes = <Bike>[].obs;
  final isLoading = false.obs;
  final isSaving = false.obs;

  Future<dynamic> _authorized(
    Future<dynamic> Function(String token) action,
  ) async {
    var token = _auth.savedAccessToken;
    if (token == null || token.isEmpty) {
      throw const AuthException('Please sign in again to manage bikes.');
    }
    try {
      return await action(token);
    } on AuthException catch (error) {
      if (error.statusCode != HttpStatus.unauthorized) rethrow;
      token = await _auth.refreshAccessToken();
      return action(token);
    }
  }

  Future<void> loadBikes() async {
    isLoading.value = true;
    try {
      final result = await _authorized(BikeApi.list);
      bikes.assignAll(result as List<Bike>);
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not load bikes', error.message);
    } finally {
      isLoading.value = false;
    }
  }

  Future<Bike?> loadBike(String id) async {
    try {
      return await _authorized((token) => BikeApi.get(token, id)) as Bike;
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not load bike details', error.message);
      return null;
    }
  }

  Future<bool> saveBike({String? id, required Bike bike}) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      final saved =
          await _authorized(
                (token) => id == null
                    ? BikeApi.create(token, bike.toJson())
                    : BikeApi.update(token, id, bike.toJson()),
              )
              as Bike;
      final existingIndex = bikes.indexWhere((item) => item.id == saved.id);
      if (existingIndex == -1) {
        bikes.insert(0, saved);
      } else {
        bikes[existingIndex] = saved;
      }
      return true;
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not save bike', error.message);
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> deleteBike(String id) async {
    try {
      await _authorized((token) => BikeApi.delete(token, id));
      bikes.removeWhere((bike) => bike.id == id);
      await loadBikes();
      AppFeedback.showToast(
        'Bike deleted',
        'The bike was removed.',
        success: true,
      );
      return true;
    } on AuthException catch (error) {
      AppFeedback.showToast('Could not delete bike', error.message);
      return false;
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth.dart';
import '../map/crown_pin_images.dart';

class YetToConquerPlace {
  const YetToConquerPlace({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.routeNotes,
    required this.status,
  });

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String routeNotes;
  final String status;

  factory YetToConquerPlace.fromJson(Map<String, dynamic> json) => YetToConquerPlace(
    id: (json['id'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    address: (json['address'] ?? '').toString(),
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    routeNotes: (json['route_notes'] ?? '').toString(),
    status: (json['status'] ?? 'unplanned').toString(),
  );
}

class YetToConquerApi {
  static const _baseUrl = 'https://wanderer.reistta.com';
  static const _timeout = Duration(seconds: 20);

  static Future<List<YetToConquerPlace>> list(AuthController auth, {String? status}) async {
    final path = status == null ? '/yet-to-conquer' : '/yet-to-conquer?status=${Uri.encodeQueryComponent(status)}';
    final value = await _authorized(auth, (token) => _request('GET', path, token));
    if (value is! List) throw const AuthException('The server returned an invalid saved routes list.');
    return value.whereType<Map<String, dynamic>>().map(YetToConquerPlace.fromJson).toList();
  }

  static Future<YetToConquerPlace> create(AuthController auth, {
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required String routeNotes,
  }) async {
    final value = await _authorized(auth, (token) => _request('POST', '/yet-to-conquer', token, {
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'route_notes': routeNotes,
    }));
    if (value is! Map<String, dynamic>) throw const AuthException('The server returned invalid saved route details.');
    return YetToConquerPlace.fromJson(value);
  }

  static Future<void> updateStatus(AuthController auth, YetToConquerPlace place, String status) async {
    await _authorized(auth, (token) => _request('PUT', '/yet-to-conquer/${Uri.encodeComponent(place.id)}', token, {
      'name': place.name,
      'address': place.address,
      'latitude': place.latitude,
      'longitude': place.longitude,
      'route_notes': place.routeNotes,
      'status': status,
    }));
  }

  static Future<void> delete(AuthController auth, String id) async {
    await _authorized(auth, (token) => _request('DELETE', '/yet-to-conquer/${Uri.encodeComponent(id)}', token));
  }

  static Future<dynamic> _authorized(AuthController auth, Future<dynamic> Function(String) action) async {
    var token = auth.savedAccessToken;
    if (token == null || token.isEmpty) throw const AuthException('Please sign in again to manage saved routes.');
    try {
      return await action(token);
    } on AuthException catch (error) {
      if (error.statusCode != HttpStatus.unauthorized) rethrow;
      token = await auth.refreshAccessToken();
      return action(token);
    }
  }

  static Future<dynamic> _request(String method, String path, String token, [Map<String, dynamic>? payload]) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.openUrl(method, Uri.parse('$_baseUrl$path')).timeout(_timeout);
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/json')
        ..set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (payload != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(payload));
      }
      final response = await request.close().timeout(_timeout);
      final body = await utf8.decoder.bind(response).join().timeout(_timeout);
      dynamic decoded;
      if (body.trim().isNotEmpty) {
        try { decoded = jsonDecode(body); } on FormatException { decoded = null; }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic>
            ? AuthApi.responseMessage(decoded, body.trim())
            : body.trim().isEmpty ? 'Saved route request failed. Please try again.' : body.trim();
        throw AuthException(message, statusCode: response.statusCode);
      }
      return decoded;
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException('The request timed out. Please try again.');
    } on SocketException {
      throw const AuthException('Unable to reach the server. Check your connection.');
    } on HttpException {
      throw const AuthException('A network error occurred. Please try again.');
    } finally {
      client.close(force: true);
    }
  }
}

class YetToConquerScreen extends StatefulWidget {
  const YetToConquerScreen({super.key});

  @override
  State<YetToConquerScreen> createState() => _YetToConquerScreenState();
}

class _YetToConquerScreenState extends State<YetToConquerScreen> {
  late final AuthController _auth;
  geo.Position? _devicePosition;
  bool _loading = true;
  String? _error;
  List<YetToConquerPlace> _places = [];
  bool _showConquered = false;

  @override
  void initState() {
    super.initState();
    _auth = Get.find<AuthController>();
    _load();
    _loadDevicePosition();
  }

  Future<void> _loadDevicePosition() async {
    try {
      final permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied || permission == geo.LocationPermission.deniedForever) return;
      final position = await geo.Geolocator.getLastKnownPosition() ?? await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(accuracy: geo.LocationAccuracy.low, timeLimit: Duration(seconds: 8)),
      );
      if (mounted) setState(() => _devicePosition = position);
    } catch (_) {
      // Without location, the preview focuses the first saved place.
    }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final places = await YetToConquerApi.list(_auth);
      if (mounted) setState(() { _places = places; _loading = false; });
    } catch (error) {
      if (mounted) setState(() { _error = error is AuthException ? error.message : 'Could not load saved routes.'; _loading = false; });
    }
  }

  List<YetToConquerPlace> get _visible => _places.where((p) => (p.status == 'conquered') == _showConquered).toList();

  YetToConquerPlace? get _nearestVisible {
    final places = _visible;
    if (places.isEmpty) return null;
    final current = _devicePosition;
    if (current == null) return places.first;
    return places.reduce((a, b) {
      final distanceA = geo.Geolocator.distanceBetween(current.latitude, current.longitude, a.latitude, a.longitude);
      final distanceB = geo.Geolocator.distanceBetween(current.latitude, current.longitude, b.latitude, b.longitude);
      return distanceA <= distanceB ? a : b;
    });
  }

  Future<void> _changeStatus(YetToConquerPlace place) async {
    final next = place.status == 'conquered' ? 'planned' : 'conquered';
    try {
      await YetToConquerApi.updateStatus(_auth, place, next);
      await _load();
    } catch (error) { _message(error is AuthException ? error.message : 'Could not update route.'); }
  }

  Future<void> _delete(YetToConquerPlace place) async {
    try {
      await YetToConquerApi.delete(_auth, place.id);
      if (mounted) setState(() => _places.removeWhere((p) => p.id == place.id));
    } catch (error) { _message(error is AuthException ? error.message : 'Could not delete route.'); }
  }

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _showDetails(YetToConquerPlace place) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: const Color(0xFF1B222D),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: AppColors.outline)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CircleAvatar(backgroundColor: Color(0x2239D353), child: Icon(Icons.flag_outlined, color: AppColors.lime)),
            const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(place.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const Text('Bucket List', style: TextStyle(color: AppColors.lime, fontSize: 12)),
            ])),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 12),
          Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF141922), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.outline)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Route & Notes', style: TextStyle(color: Color(0xFF9BA8B9), fontSize: 12)),
            const SizedBox(height: 6),
            Text(place.routeNotes.isEmpty ? 'No route notes added.' : place.routeNotes, style: const TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            const Text('Address', style: TextStyle(color: Color(0xFF9BA8B9), fontSize: 12)),
            const SizedBox(height: 4),
            Text(place.address.isEmpty ? 'Address unavailable' : place.address, style: const TextStyle(fontWeight: FontWeight.w500)),
            const Divider(color: AppColors.outline),
            const Text('Coordinates', style: TextStyle(color: Color(0xFF9BA8B9), fontSize: 12)),
            const SizedBox(height: 4),
            Text('${place.latitude.toStringAsFixed(5)},  ${place.longitude.toStringAsFixed(5)}', style: const TextStyle(color: AppColors.lime, fontWeight: FontWeight.w700)),
          ])),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, size: 17),
              label: const Text('Close'),
            )),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.alt_route, size: 17),
              label: const Text('Coming soon'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: Colors.black),
            )),
          ]),
          const SizedBox(height: 10),
          Text('Status: ${place.status}', style: const TextStyle(color: AppColors.muted)),
        ]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Yet To Conquer')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
        child: _SavedRoutesMapPreview(
          key: ValueKey('${_showConquered}_${_nearestVisible?.id}_${_visible.length}'),
          places: _visible,
          focus: _nearestVisible,
          onPlaceTap: _showDetails,
        ),
      ),
      Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 14), child: SegmentedButton<bool>(
        segments: const [ButtonSegment(value: false, label: Text('Yet to Conquer')), ButtonSegment(value: true, label: Text('Conquered'))],
        selected: {_showConquered},
        onSelectionChanged: (value) => setState(() => _showConquered = value.first),
      )),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: AppColors.lime))
        : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), FilledButton(onPressed: _load, child: const Text('Retry'))]))
        : _visible.isEmpty ? Center(child: Text(_showConquered ? 'No conquered routes yet.' : 'No saved routes yet.', style: const TextStyle(color: AppColors.muted)))
        : RefreshIndicator(color: AppColors.lime, onRefresh: _load, child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          itemCount: _visible.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final place = _visible[index];
            return Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.outline)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Icon(Icons.route, color: AppColors.lime), const SizedBox(width: 9), Expanded(child: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))), Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0x3339D353), borderRadius: BorderRadius.circular(14)), child: const Text('Bucket List', style: TextStyle(color: AppColors.lime, fontSize: 11, fontWeight: FontWeight.w700)))]),
              const SizedBox(height: 7),
              Text(place.address.isEmpty ? '${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}' : place.address, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              if (place.routeNotes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(place.routeNotes, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12))),
              const Divider(color: AppColors.outline, height: 20),
              Row(children: [
                Expanded(child: OutlinedButton.icon(onPressed: () => _showDetails(place), icon: const Icon(Icons.visibility_outlined, size: 17), label: const Text('View Details'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton.icon(onPressed: () => _changeStatus(place), icon: Icon(place.status == 'conquered' ? Icons.undo : Icons.check_circle_outline, size: 17), label: Text(place.status == 'conquered' ? 'Planned' : 'Conquered'), style: FilledButton.styleFrom(backgroundColor: const Color(0xFF153C35), foregroundColor: const Color(0xFF22D6A0)))),
                IconButton(onPressed: () => _delete(place), tooltip: 'Delete', icon: const Icon(Icons.delete_outline, color: AppColors.muted)),
              ]),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.alt_route, size: 17),
                  label: const Text('Plan Trip · Coming soon'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ]));
          },
        )),
      ),
    ]),
  );
}

class _SavedRoutesMapPreview extends StatefulWidget {
  const _SavedRoutesMapPreview({
    super.key,
    required this.places,
    required this.focus,
    required this.onPlaceTap,
  });

  final List<YetToConquerPlace> places;
  final YetToConquerPlace? focus;
  final ValueChanged<YetToConquerPlace> onPlaceTap;

  @override
  State<_SavedRoutesMapPreview> createState() => _SavedRoutesMapPreviewState();
}

class _SavedRoutesMapPreviewState extends State<_SavedRoutesMapPreview> {
  static const _mapToken = String.fromEnvironment('ACCESS_TOKEN');
  PointAnnotationManager? _markers;
  bool _styleLoaded = false;

  Future<void> _onMapCreated(MapboxMap map) async {
    final focus = widget.focus;
    if (focus != null) {
      await map.setCamera(CameraOptions(
        center: Point(coordinates: Position(focus.longitude, focus.latitude)),
        zoom: 8.4,
        pitch: 0,
      ));
    }
    final manager = await map.annotations.createPointAnnotationManager();
    _markers = manager;
    await manager.setIconAllowOverlap(true);
    manager.tapEvents(onTap: (annotation) {
      final id = annotation.customData?['routeId']?.toString();
      for (final place in widget.places) {
        if (place.id == id) {
          widget.onPlaceTap(place);
          break;
        }
      }
    });
    if (_styleLoaded) await _renderMarkers();
  }

  Future<void> _renderMarkers() async {
    final manager = _markers;
    if (manager == null) return;
    await manager.deleteAll();
    for (final place in widget.places) {
      final conquered = place.status.toLowerCase() == 'conquered';
      await manager.create(PointAnnotationOptions(
        geometry: Point(coordinates: Position(place.longitude, place.latitude)),
        image: await crownPinImage(conquered: conquered),
        iconAnchor: IconAnchor.BOTTOM,
        iconSize: 0.9,
        customData: {'routeId': place.id},
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final focus = widget.focus;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 194,
        decoration: BoxDecoration(
          color: const Color(0xFF080C12),
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(fit: StackFit.expand, children: [
          if (focus == null)
            const Center(child: Text('Your saved places will appear here', style: TextStyle(color: AppColors.muted, fontSize: 12)))
          else if (_mapToken.isEmpty)
            Center(child: Text(focus.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))
          else
            MapWidget(
              key: ValueKey('preview-map-${focus.id}'),
              styleUri: MapboxStyles.STANDARD,
              onMapCreated: _onMapCreated,
              onStyleLoadedListener: (_) {
                _styleLoaded = true;
                _renderMarkers();
              },
            ),
          if (focus != null) ...[
            Positioned(
              top: 9,
              left: 9,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 190),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xEE171C25), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
                child: Text('Closest · ${focus.name}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
            Positioned(
              top: 9,
              right: 9,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xEE171C25), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
                child: Text('${widget.places.length} ${widget.places.length == 1 ? 'spot' : 'spots'}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ),
            Positioned(
              left: 9,
              bottom: 9,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xEE171C25), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.location_on, size: 14, color: widget.focus!.status.toLowerCase() == 'conquered' ? const Color(0xFFE7B633) : const Color(0xFFB8C2D0)),
                  const SizedBox(width: 5),
                  const Text('Zoomed to nearest saved place', style: TextStyle(color: Colors.white70, fontSize: 10)),
                ]),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

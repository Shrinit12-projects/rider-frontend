import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth.dart';
import '../bookmarks/bookmark_screens.dart';
import 'crown_pin_images.dart';
import '../profile/yet_to_conquer_screen.dart';

enum _BaseMap { night, satellite, terrain }
enum _TravelMode { car, motorcycle, bicycle, walking }

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.sharedText});

  final String? sharedText;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const _token = String.fromEnvironment('ACCESS_TOKEN');
  static const _shareChannel = MethodChannel('com.wanderer/location_share');
  MapboxMap? _map;
  PolylineAnnotationManager? _routes;
  PointAnnotationManager? _destinationMarkers;
  PointAnnotationManager? _bookmarkMarkers;
  PointAnnotationManager? _savedRouteMarkers;
  Future<void>? _annotationManagersReady;
  List<Bookmark> _savedBookmarks = [];
  List<YetToConquerPlace> _savedRoutes = [];
  final Map<String, Uint8List> _bookmarkIconCache = {};
  _Place? _destination;
  geo.Position? _origin;
  StreamSubscription<geo.Position>? _navigationSubscription;
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<_Place> _places = [];
  final Map<String, _Place> _selectedPlaceCache = {};
  List<_Route> _routeChoices = [];
  bool _searching = false;
  bool _routing = false;
  bool _showResults = false;
  int _selectedRoute = 0;
  _BaseMap _baseMap = _BaseMap.night;
  bool _is3d = true;
  bool _locating = false;
  bool _navigating = false;
  _TravelMode _travelMode = _TravelMode.car;
  int _nextStepIndex = 0;
  double? _remainingDistance;

  @override
  void initState() {
    super.initState();
    final sharedText = widget.sharedText;
    if (sharedText != null && sharedText.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openSharedLocation(sharedText));
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _navigationSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String get _styleUri => switch (_baseMap) {
    _BaseMap.night => MapboxStyles.STANDARD,
    _BaseMap.satellite => MapboxStyles.STANDARD_SATELLITE,
    _BaseMap.terrain => MapboxStyles.OUTDOORS,
  };

  @override
  Widget build(BuildContext context) {
    final hasToken = const String.fromEnvironment('ACCESS_TOKEN').isNotEmpty;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: hasToken
          ? Stack(
              children: [
                MapWidget(
                  key: ValueKey(_baseMap),
                  styleUri: _styleUri,
                  onMapCreated: _onMapCreated,
                  onStyleLoadedListener: (_) => _configureStyle(),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 8,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF171C25).withValues(alpha: 0.94),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: IconButton(
                      tooltip: 'Back',
                      onPressed: Get.back,
                      icon: const Icon(Icons.arrow_back),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 64,
                  right: 16,
                  child: Container(
                      height: 48,
                      padding: const EdgeInsets.only(left: 14, right: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF171C25).withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white10),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black38,
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search, color: AppColors.lime, size: 19),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onTap: () => setState(() => _showResults = true),
                              onChanged: _onSearchChanged,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _searchPlaces(_searchController.text),
                              style: TextStyle(color: Colors.white, fontSize: 13),
                              cursorColor: AppColors.lime,
                              decoration: InputDecoration(
                                hintText: 'Search places or addresses...',
                                hintStyle: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 13,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_searching || _routing)
                            const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.lime,
                              ),
                            )
                          else if (_searchController.text.isNotEmpty)
                            IconButton(
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(width: 30, height: 34),
                              onPressed: () {
                                _searchController.clear();
                                setState(() { _places = []; _showResults = false; });
                              },
                              icon: const Icon(Icons.close, size: 18, color: Colors.white70),
                            ),
                        ],
                      ),
                  ),
                ),
                if (!_showResults && !_navigating)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 62,
                    left: 8,
                    child: _MyLocationsButton(onPressed: _openMyLocations),
                  ),
                if (!_showResults && !_navigating)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 108,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF171C25).withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MapLegendItem(color: Color(0xFFE7B633), label: 'Conquered'),
                          SizedBox(height: 5),
                          _MapLegendItem(color: Color(0xFFB8C2D0), label: 'Yet to conquer'),
                        ],
                      ),
                    ),
                  ),
                if (_showResults && _searchController.text.trim().length >= 2)
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + 62,
                    left: 64,
                    right: 16,
                    child: _PlaceResults(
                      places: _places,
                      loading: _searching,
                      onSelected: _selectPlace,
                    ),
                  ),
                if (_routeChoices.isNotEmpty && !_navigating)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 28,
                    child: _RouteChoices(
                      routes: _routeChoices,
                      selected: _selectedRoute,
                      onSelected: _selectRoute,
                      onClose: _clearRoutes,
                      mode: _travelMode,
                      onModeChanged: _changeTravelMode,
                      onStart: _startNavigation,
                      loading: _routing,
                    ),
                  ),
                if (!_showResults && !_navigating) Positioned(
                  top: MediaQuery.paddingOf(context).top + 68,
                  right: 16,
                  child: Column(
                    children: [
                      _MapControl(
                        icon: Icons.layers_outlined,
                        tooltip: 'Map layers',
                        onPressed: _showMapLayers,
                      ),
                      const SizedBox(height: 10),
                      _MapControl(
                        icon: _is3d
                            ? Icons.view_in_ar
                            : Icons.view_in_ar_outlined,
                        tooltip: _is3d ? 'Turn 3D off' : 'Turn 3D on',
                        onPressed: _toggle3d,
                        selected: _is3d,
                      ),
                      const SizedBox(height: 10),
                      _MapControl(
                        icon: Icons.my_location,
                        tooltip: 'Go to my location',
                        onPressed: _goToMyLocation,
                        busy: _locating,
                      ),
                    ],
                  ),
                ),
                if (_destination != null && _routeChoices.isEmpty && !_navigating && !_showResults)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 28,
                    child: _DestinationPreview(
                      place: _destination!,
                      loading: _routing,
                      onDirections: _requestRoutes,
                      onShare: _shareDestination,
                      onSave: _openBookmarkForm,
                      onYetToConquer: _openYetToConquerForm,
                      onClose: _dismissDestination,
                    ),
                  ),
                if (_navigating) _NavigationBanner(
                  instruction: _nextInstruction,
                  remainingDistance: _remainingDistance,
                  onStop: _stopNavigation,
                  top: MediaQuery.paddingOf(context).top + 68,
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: SafeArea(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.background.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Text(
                          '© Mapbox',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : const _MissingMapTokenMessage(),
    );
  }

  void _onMapCreated(MapboxMap map) {
    _map = map;
    map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
    map.addInteraction(TapInteraction.onMap(_onMapTapped));
    _annotationManagersReady = () async {
      await Future.wait<void>([
        map.annotations.createPolylineAnnotationManager().then((manager) {
          _routes = manager;
        }),
        map.annotations.createPointAnnotationManager().then((manager) {
          _destinationMarkers = manager;
        }),
        map.annotations.createPointAnnotationManager().then((manager) {
          _bookmarkMarkers = manager;
          manager.tapEvents(onTap: (annotation) {
            final id = annotation.customData?['bookmarkId']?.toString();
            Bookmark? bookmark;
            for (final item in _savedBookmarks) {
              if (item.id == id) {
                bookmark = item;
                break;
              }
            }
            if (bookmark != null) {
              _selectPlace(_Place(
                name: bookmark.bookmarkName,
                longitude: bookmark.longitude,
                latitude: bookmark.latitude,
                source: 'My Locations',
              ));
            }
          });
        }),
        map.annotations.createPointAnnotationManager().then((manager) {
          _savedRouteMarkers = manager;
          manager.tapEvents(onTap: (annotation) {
            final id = annotation.customData?['routeId']?.toString();
            for (final route in _savedRoutes) {
              if (route.id == id) {
                _selectPlace(_Place(
                  name: route.name,
                  longitude: route.longitude,
                  latitude: route.latitude,
                  source: 'Yet To Conquer',
                ));
                break;
              }
            }
          });
        }),
      ]);
    }();
    _annotationManagersReady!.then((_) {
      _loadBookmarksAndDisplay();
      _loadSavedRoutesAndDisplay();
      final destination = _destination;
      if (destination != null) _setDestinationMarker(destination);
      if (_routeChoices.isNotEmpty) _drawRoute(_selectedRoute);
    });
    _initializeMap(map);
  }

  Future<void> _onMapTapped(MapContentGestureContext context) async {
    if (_navigating || _routing) return;
    final point = context.point.coordinates;
    var name = 'Dropped pin';
    try {
      final address = await _shareChannel.invokeMethod<String>('reverseGeocode', {
        'latitude': point.lat.toDouble(),
        'longitude': point.lng.toDouble(),
      });
      if (address != null && address.trim().isNotEmpty) name = address.trim();
    } on PlatformException {
      // Keep a useful pin label if the device geocoder is unavailable.
    }
    final place = _Place(
      name: name,
      longitude: point.lng.toDouble(),
      latitude: point.lat.toDouble(),
      source: 'Selected on map',
    );
    await _selectPlace(place);
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    if (query.trim().length < 2) {
      setState(() { _places = []; _showResults = false; });
      return;
    }
    setState(() => _showResults = true);
    _searchDebounce = Timer(const Duration(milliseconds: 650), () => _searchPlaces(query));
  }

  Future<void> _searchPlaces(String query) async {
    if (query.trim().length < 2) return;
    setState(() => _searching = true);
    try {
      // Use Android's forward geocoder for the same address provider used by
      // reverse geocoding. Keep Mapbox Search as a fallback for POIs or queries
      // Android cannot resolve; Mapbox still renders and routes to the result.
      final results = <_Place>[];
      final normalizedQuery = _normalizePlaceText(query);
      final exactSelected = _selectedPlaceCache[normalizedQuery];
      if (exactSelected != null) results.add(exactSelected);

      final deviceResults = await _deviceAddressResults(query);
      _addUniquePlaces(results, deviceResults);

      // Search Box can recognize POI and business names that Android's
      // address geocoder does not, so include its results even when Android
      // returned a partial or less relevant address match.
      if (_token.isNotEmpty) {
        try {
          final uri = Uri.https('api.mapbox.com', '/search/searchbox/v1/forward', {
            'q': query.trim(),
            'access_token': _token,
            'limit': '6',
            'proximity': await _proximityQuery(),
            'language': 'en',
          });
          final response = await _getJson(uri);
          final features = response['features'] as List? ?? [];
          _addUniquePlaces(
            results,
            features.map((item) => _Place.fromJson(item as Map<String, dynamic>)),
          );
        } catch (_) {
          // Keep Android and previously selected matches if Mapbox is offline.
        }
      }
      if (!mounted || query.trim() != _searchController.text.trim()) return;
      setState(() => _places = results);
    } catch (_) {
      if (mounted) _showMessage('Could not search places. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _addUniquePlaces(List<_Place> target, Iterable<_Place> candidates) {
    for (final candidate in candidates) {
      final duplicate = target.any((existing) =>
          _normalizePlaceText(existing.name) == _normalizePlaceText(candidate.name) ||
          geo.Geolocator.distanceBetween(
                existing.latitude,
                existing.longitude,
                candidate.latitude,
                candidate.longitude,
              ) < 25);
      if (!duplicate) target.add(candidate);
    }
  }

  String _normalizePlaceText(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();

  Future<List<_Place>> _deviceAddressResults(String query) async {
    try {
      final values = await _shareChannel.invokeMethod<List<dynamic>>(
        'searchAddress',
        {'query': query.trim()},
      );
      return (values ?? const []).map((item) {
        final result = item as Map<Object?, Object?>;
        return _Place(
          name: (result['name'] ?? query).toString(),
          longitude: (result['longitude'] as num).toDouble(),
          latitude: (result['latitude'] as num).toDouble(),
          source: 'Device address search',
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _openSharedLocation(String sharedText) async {
    final sharedUri = _extractUrl(sharedText);
    final targetUri = sharedUri == null ? null : await _resolveSharedUrl(sharedUri);
    // The resolved Maps URL has the authoritative pin coordinates. Shared
    // text can also contain a preview/viewport coordinate, so only use it as
    // a fallback when the URL itself has no destination coordinates.
    final coordinates = (targetUri == null
            ? null
            : _coordinatesFromText(targetUri.toString())) ??
        _coordinatesFromText(sharedText);
    if (coordinates != null) {
      // Keep the sender's place/address text when the link includes it. When
      // the link contains only coordinates, resolve those coordinates to an
      // address so the search field shows a useful location name.
      final sharedLabel = _sharedPlaceLabel(sharedText, targetUri);
      final label = sharedLabel ?? await _addressForCoordinates(coordinates) ?? 'Shared location';
      await _selectPlace(_Place(
        name: label,
        longitude: coordinates.$1,
        latitude: coordinates.$2,
      ));
      return;
    }

    final query = _sharedPlaceLabel(sharedText, targetUri);
    if (query == null || query.isEmpty) {
      _showMessage('Could not read a place from that shared location.');
      return;
    }
    _searchController.text = query;
    setState(() { _showResults = true; _searching = true; });
    try {
      final uri = Uri.https('api.mapbox.com', '/search/searchbox/v1/forward', {
        'q': query,
        'access_token': _token,
        'limit': '1',
        'proximity': await _proximityQuery(),
        'language': 'en',
      });
      final response = await _getJson(uri);
      final features = response['features'] as List? ?? [];
      if (features.isEmpty) throw StateError('No matching location');
      await _selectPlace(_Place.fromJson(features.first as Map<String, dynamic>));
    } catch (_) {
      _showMessage('Could not find the shared place. Search for it by name or address.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<String?> _addressForCoordinates((double, double) coordinates) async {
    try {
      final address = await _shareChannel.invokeMethod<String>('reverseGeocode', {
        'latitude': coordinates.$2,
        'longitude': coordinates.$1,
      });
      return address?.trim().isNotEmpty == true ? address!.trim() : null;
    } on PlatformException {
      return null;
    }
  }

  Uri? _extractUrl(String text) {
    final match = RegExp(r'(?:https?|wanderer)://[^\s<>]+').firstMatch(text);
    if (match == null) return null;
    return Uri.tryParse(match.group(0)!.replaceFirst(RegExp(r'[),.]+$'), ''));
  }

  Future<Uri?> _resolveSharedUrl(Uri uri) async {
    if (!uri.host.contains('goo.gl') && !uri.host.contains('maps.app')) {
      return uri;
    }
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 10));
      final response = await request.close().timeout(const Duration(seconds: 10));
      if (response.redirects.isNotEmpty) {
        return response.redirects.last.location;
      }
      return uri;
    } catch (_) {
      return uri;
    } finally {
      client.close(force: true);
    }
  }

  (double, double)? _coordinatesFromText(String text) {
    final deepLink = RegExp(r'wanderer://[^\s<>]+').firstMatch(text);
    if (deepLink != null) {
      final uri = Uri.tryParse(deepLink.group(0)!);
      final latitude = double.tryParse(uri?.queryParameters['lat'] ?? '');
      final longitude = double.tryParse(uri?.queryParameters['lng'] ?? '');
      if (latitude != null && longitude != null && latitude.abs() <= 90 && longitude.abs() <= 180) {
        return (longitude, latitude);
      }
    }
    final patterns = [
      // Google Maps place pin: !3d is latitude and !4d is longitude.
      RegExp(r'!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)'),
      // Explicit destination/query values are preferable to the map center.
      RegExp(r'[?&](?:q|query|destination|daddr)=(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)'),
      // @lat,lng is commonly the viewport center, so keep it after pin/query.
      RegExp(r'@(-?\d+(?:\.\d+)?),\s*(-?\d+(?:\.\d+)?)'),
      RegExp(r'(?<![\d.])(-?\d{1,3}\.\d{3,})\s*,\s*(-?\d{1,2}\.\d{3,})(?![\d.])'),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match == null) continue;
      final first = double.tryParse(match.group(1)!);
      final second = double.tryParse(match.group(2)!);
      if (first == null || second == null) continue;
      if (first.abs() <= 90 && second.abs() <= 180) {
        return (second, first);
      }
    }
    return null;
  }

  String? _sharedPlaceLabel(String text, Uri? uri) {
    if (uri != null) {
      final deepLinkName = uri.queryParameters['name'];
      if (deepLinkName != null && deepLinkName.trim().isNotEmpty) {
        return deepLinkName.trim();
      }
      for (final key in ['query', 'q', 'destination', 'daddr']) {
        final value = uri.queryParameters[key];
        if (value != null && value.trim().isNotEmpty && _coordinatesFromText(value) == null) {
          return value.replaceAll('+', ' ').trim();
        }
      }
      final placeMatch = RegExp(r'/place/([^/]+)').firstMatch(uri.path);
      if (placeMatch != null) {
        return Uri.decodeComponent(placeMatch.group(1)!).replaceAll('+', ' ');
      }
    }
    final withoutUrl = text.replaceAll(RegExp(r'https?://\S+'), '').trim();
    return withoutUrl.isEmpty ? null : withoutUrl;
  }

  Future<String> _proximityQuery() async {
    try {
      final p = await geo.Geolocator.getLastKnownPosition();
      if (p != null) return '${p.longitude},${p.latitude}';
    } catch (_) {}
    return 'ip';
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      final response = await request.close().timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Mapbox request failed (${response.statusCode})');
      }
      return jsonDecode(await response.transform(utf8.decoder).join()) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _selectPlace(_Place place) async {
    setState(() {
      _showResults = false;
      _searchController.text = place.name;
      _routeChoices = [];
    });
    await _routes?.deleteAll();
    _destination = place;
    final normalizedName = _normalizePlaceText(place.name);
    if (normalizedName.isNotEmpty) _selectedPlaceCache[normalizedName] = place;
    await _setDestinationMarker(place);
    await _map?.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(place.longitude, place.latitude)),
        zoom: 17.2,
        pitch: _is3d ? 48 : 0,
      ),
      MapAnimationOptions(duration: 900),
    );
    if (mounted) setState(() {});
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _dismissDestination() async {
    await _routes?.deleteAll();
    await _destinationMarkers?.deleteAll();
    _destination = null;
    if (mounted) setState(() { _routeChoices = []; _selectedRoute = 0; });
  }

  Future<void> _shareDestination() async {
    final place = _destination;
    if (place == null) return;
    final link = Uri(
      scheme: 'wanderer',
      host: 'location',
      queryParameters: {
        'lat': place.latitude.toStringAsFixed(7),
        'lng': place.longitude.toStringAsFixed(7),
        'name': place.name,
      },
    ).toString();
    try {
      await _shareChannel.invokeMethod<void>('shareLocation', {
        'text': '${place.name}\n$link',
      });
    } on PlatformException {
      _showMessage('Could not open the share menu.');
    }
  }

  Future<void> _openBookmarkForm() async {
    final place = _destination;
    if (place == null) return;
    final saved = await Get.to<bool>(() => BookmarkCreateScreen(
      latitude: place.latitude,
      longitude: place.longitude,
      initialName: '',
      initialAddress: place.name,
    ), transition: Transition.rightToLeft);
    if (saved == true && mounted) {
      await _loadBookmarksAndDisplay();
      _showMessage('Bookmark saved.');
    }
  }

  Future<void> _openYetToConquerForm() async {
    final place = _destination;
    if (place == null) return;
    final name = TextEditingController();
    final notes = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (dialogContext) {
        final media = MediaQuery.of(dialogContext);
        final maxDialogHeight = (media.size.height - media.viewInsets.bottom - 48)
            .clamp(240.0, media.size.height)
            .toDouble();
        return Dialog(
          backgroundColor: const Color(0xFF1B222D),
          insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0xFF2B3543)),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 370, maxHeight: maxDialogHeight),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: AppColors.lime.withValues(alpha: 0.14), shape: BoxShape.circle),
                    child: const Icon(Icons.flag_outlined, color: AppColors.lime, size: 21),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Add to Yet To Conquer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    SizedBox(height: 3),
                    Text('Save this place to your bucket list', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ])),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(dialogContext, false),
                    icon: const Icon(Icons.close, color: AppColors.muted),
                  ),
                ]),
                const SizedBox(height: 20),
                TextFormField(
                  controller: name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: _yetToConquerInputDecoration('Name', Icons.place_outlined),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Enter a name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notes,
                  minLines: 3,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: _yetToConquerInputDecoration('Route notes', Icons.notes_outlined),
                ),
                const SizedBox(height: 13),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: const Color(0xFF141922), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.my_location, size: 15, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
                    const Text('From map', style: TextStyle(color: AppColors.lime, fontSize: 11, fontWeight: FontWeight.w700)),
                  ]),
                ),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    style: TextButton.styleFrom(foregroundColor: AppColors.muted, minimumSize: const ui.Size(double.infinity, 46)),
                    child: const Text('Cancel'),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton.icon(
                    onPressed: () {
                      if (formKey.currentState?.validate() ?? false) Navigator.pop(dialogContext, true);
                    },
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: const Text('Save place'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.lime,
                      foregroundColor: Colors.black,
                      minimumSize: const ui.Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  )),
                ]),
              ]),
                ),
              ),
            ),
          ),
        );
      },
    );
    if (save == true && mounted) {
      try {
        await YetToConquerApi.create(
          Get.find<AuthController>(),
          name: name.text.trim(),
          address: place.name,
          latitude: place.latitude,
          longitude: place.longitude,
          routeNotes: notes.text.trim(),
        );
        await _loadSavedRoutesAndDisplay();
        _showMessage('Route saved to Yet To Conquer.');
      } catch (error) {
        _showMessage(error is AuthException ? error.message : 'Could not save this route.');
      }
    }
    name.dispose();
    notes.dispose();
  }

  InputDecoration _yetToConquerInputDecoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
    prefixIcon: Icon(icon, size: 18, color: AppColors.muted),
    filled: true,
    fillColor: const Color(0xFF161B23),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF303A48))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.lime, width: 1.5)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFFF5364))),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFFF5364), width: 1.5)),
  );

  Future<void> _openMyLocations() async {
    final bookmark = await Get.to<Bookmark>(
      () => const BookmarkListScreen(),
      transition: Transition.rightToLeft,
    );
    await _loadBookmarksAndDisplay();
    if (bookmark == null) return;
    await _selectPlace(_Place(
      name: bookmark.bookmarkName,
      longitude: bookmark.longitude,
      latitude: bookmark.latitude,
      source: 'My Locations',
    ));
  }

  String get _routeProfile => switch (_travelMode) {
    _TravelMode.car => 'driving-traffic',
    _TravelMode.motorcycle => 'driving-traffic',
    _TravelMode.bicycle => 'cycling',
    _TravelMode.walking => 'walking',
  };

  Future<void> _requestRoutes() async {
    final destination = _destination;
    if (destination == null) return;
    if (mounted) setState(() => _routing = true);
    try {
      final origin = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(accuracy: geo.LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      _origin = origin;
      final annotations = _routeProfile == 'driving-traffic' ? 'congestion,closure' : 'distance,duration';
      final uri = Uri.https('api.mapbox.com', '/directions/v5/mapbox/$_routeProfile/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}', {
        'alternatives': _routeProfile == 'walking' ? 'false' : 'true',
        'overview': 'full', 'geometries': 'geojson', 'steps': 'true',
        'annotations': annotations, 'access_token': _token,
      });
      final response = await _getJson(uri);
      final routes = (response['routes'] as List? ?? []).map((r) => _Route.fromJson(r as Map<String, dynamic>)).toList();
      if (routes.isEmpty) throw StateError('No routes returned');
      _routeChoices = routes;
      _selectedRoute = 0;
      await _drawRoute(0);
      if (mounted) setState(() {});
    } catch (_) {
      _showMessage('Could not get directions. Check location access and try again.');
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  Future<void> _changeTravelMode(_TravelMode mode) async {
    if (mode == _travelMode) return;
    setState(() => _travelMode = mode);
    await _requestRoutes();
  }

  Future<void> _startNavigation() async {
    if (_routeChoices.isEmpty) return;
    await _navigationSubscription?.cancel();
    final route = _routeChoices[_selectedRoute];
    setState(() { _navigating = true; _nextStepIndex = 0; _remainingDistance = route.distance; });
    _navigationSubscription = geo.Geolocator.getPositionStream(
      locationSettings: const geo.LocationSettings(
        accuracy: geo.LocationAccuracy.bestForNavigation,
        distanceFilter: 10,
      ),
    ).listen((position) {
      final destination = _destination;
      if (destination == null || !mounted) return;
      final remaining = geo.Geolocator.distanceBetween(
        position.latitude, position.longitude,
        destination.latitude, destination.longitude,
      );
      var stepIndex = _nextStepIndex;
      while (stepIndex < route.steps.length - 1) {
        final step = route.steps[stepIndex];
        final distanceToManeuver = geo.Geolocator.distanceBetween(
          position.latitude, position.longitude, step.latitude, step.longitude,
        );
        if (distanceToManeuver > 35) break;
        stepIndex++;
      }
      setState(() { _remainingDistance = remaining; _nextStepIndex = stepIndex; });
      _map?.setCamera(CameraOptions(
        center: Point(coordinates: Position(position.longitude, position.latitude)),
        zoom: 17,
        bearing: position.heading.isFinite ? position.heading : 0,
        pitch: 50,
      ));
    });
  }

  Future<void> _stopNavigation() async {
    await _navigationSubscription?.cancel();
    if (mounted) setState(() { _navigating = false; _remainingDistance = null; });
  }

  String get _nextInstruction {
    if (_routeChoices.isEmpty) return 'Follow the highlighted route';
    final steps = _routeChoices[_selectedRoute].steps;
    if (steps.isEmpty || _nextStepIndex >= steps.length) return 'Continue to your destination';
    return steps[_nextStepIndex].instruction;
  }

  Future<void> _setDestinationMarker(_Place place) async {
    await _annotationManagersReady;
    final manager = _destinationMarkers;
    if (manager == null) return;
    await manager.deleteAll();
    await manager.create(PointAnnotationOptions(
      geometry: Point(coordinates: Position(place.longitude, place.latitude)),
      image: await _destinationPinImage(),
      iconAnchor: IconAnchor.BOTTOM,
      iconSize: 1.15,
    ));
  }

  Future<void> _loadBookmarksAndDisplay() async {
    try {
      _savedBookmarks = await BookmarkApi.list(Get.find<AuthController>());
      await _renderBookmarkMarkers();
    } catch (error) {
      if (mounted) {
        _showMessage(error is AuthException
            ? error.message
            : 'Could not load My Locations.');
      }
    }
  }

  Future<void> _renderBookmarkMarkers() async {
    await _annotationManagersReady;
    final manager = _bookmarkMarkers;
    if (manager == null) return;
    await manager.deleteAll();
    await manager.setIconAllowOverlap(true);
    for (final bookmark in _savedBookmarks) {
      await manager.create(PointAnnotationOptions(
        geometry: Point(coordinates: Position(bookmark.longitude, bookmark.latitude)),
        image: await _bookmarkIcon(bookmark.label),
        iconAnchor: IconAnchor.BOTTOM,
        iconSize: 1.2,
        customData: {'bookmarkId': bookmark.id},
      ));
    }
  }

  Future<void> _loadSavedRoutesAndDisplay() async {
    try {
      final auth = Get.find<AuthController>();
      final results = await Future.wait([
        YetToConquerApi.list(auth, status: 'planned'),
        YetToConquerApi.list(auth, status: 'conquered'),
      ]);
      _savedRoutes = [...results[0], ...results[1]];
      await _renderSavedRouteMarkers();
    } catch (_) {
      // Saved-route pins are optional map decoration; keep the map usable if
      // this request fails or the rider is signed out.
    }
  }

  Future<void> _renderSavedRouteMarkers() async {
    await _annotationManagersReady;
    final manager = _savedRouteMarkers;
    if (manager == null) return;
    await manager.deleteAll();
    await manager.setIconAllowOverlap(true);
    for (final route in _savedRoutes) {
      final conquered = route.status.toLowerCase() == 'conquered';
      await manager.create(PointAnnotationOptions(
        geometry: Point(coordinates: Position(route.longitude, route.latitude)),
        image: await crownPinImage(conquered: conquered),
        iconAnchor: IconAnchor.BOTTOM,
        iconSize: 1.35,
        customData: {'routeId': route.id},
      ));
    }
  }

  Future<Uint8List> _bookmarkIcon(String label) async {
    final cached = _bookmarkIconCache[label];
    if (cached != null) return cached;
    final icon = switch (label) {
      'home' => Icons.home_rounded,
      'pg' => Icons.bed_rounded,
      'rent_room' => Icons.key_rounded,
      'work' => Icons.work_rounded,
      _ => Icons.place_rounded,
    };
    final background = switch (label) {
      'home' => const Color(0xFF174A38),
      'pg' => const Color(0xFF4B3425),
      'rent_room' => const Color(0xFF173D56),
      'work' => const Color(0xFF4A4022),
      _ => const Color(0xFF23453F),
    };
    const size = 64.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final marker = Path()
      ..moveTo(32, 61)
      ..cubicTo(25, 51, 8, 37, 8, 26)
      ..cubicTo(8, 12, 19, 3, 32, 3)
      ..cubicTo(45, 3, 56, 12, 56, 26)
      ..cubicTo(56, 37, 39, 51, 32, 61)
      ..close();
    canvas.drawShadow(marker, Colors.black, 4, true);
    canvas.drawPath(marker, Paint()..color = background);
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 32,
          color: AppColors.lime,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(32 - painter.width / 2, 26 - painter.height / 2));
    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = data!.buffer.asUint8List();
    _bookmarkIconCache[label] = bytes;
    return bytes;
  }

  Future<Uint8List> _destinationPinImage() async {
    const size = 64.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final pin = Path()
      ..moveTo(32, 60)
      ..cubicTo(27, 51, 10, 35, 10, 24)
      ..cubicTo(10, 11, 20, 3, 32, 3)
      ..cubicTo(44, 3, 54, 11, 54, 24)
      ..cubicTo(54, 35, 37, 51, 32, 60)
      ..close();
    canvas.drawShadow(pin, Colors.black, 5, true);
    canvas.drawPath(pin, Paint()..color = const Color(0xFFFF453A));
    canvas.drawCircle(const Offset(32, 24), 9, Paint()..color = Colors.white);
    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<void> _selectRoute(int index) async {
    setState(() => _selectedRoute = index);
    await _drawRoute(index);
  }

  Future<void> _drawRoute(int index) async {
    await _annotationManagersReady;
    final manager = _routes;
    final map = _map;
    if (manager == null || map == null || index >= _routeChoices.length) return;
    final route = _routeChoices[index];
    await manager.deleteAll();
    await manager.create(PolylineAnnotationOptions(
      geometry: LineString(coordinates: route.coordinates),
      lineColor: AppColors.lime.toARGB32(), lineWidth: 6,
    ));
    final camera = await map.cameraForCoordinates(
      route.coordinates.map((p) => Point(coordinates: p)).toList(),
      MbxEdgeInsets(top: 150, left: 45, bottom: 210, right: 45),
      null, null,
    );
    await map.flyTo(camera, MapAnimationOptions(duration: 900));
  }

  Future<void> _clearRoutes() async {
    await _routes?.deleteAll();
    final destination = _destination;
    if (destination != null) await _setDestinationMarker(destination);
    if (mounted) setState(() { _routeChoices = []; _selectedRoute = 0; });
  }

  Future<void> _initializeMap(MapboxMap map) async {
    await map.setCamera(CameraOptions(zoom: 2, pitch: _is3d ? 55 : 0));
    await _goToMyLocation(showFailureMessage: false);
  }

  Future<bool> _requestLocationPermission() async {
    if (!await geo.Geolocator.isLocationServiceEnabled()) return false;
    var permission = await geo.Geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied) {
      permission = await geo.Geolocator.requestPermission();
    }
    return permission == geo.LocationPermission.whileInUse ||
        permission == geo.LocationPermission.always;
  }

  Future<void> _goToMyLocation({bool showFailureMessage = true}) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      if (!await _requestLocationPermission()) {
        if (showFailureMessage) {
          _showMessage(
            'Allow location access and turn on GPS to find your location.',
          );
        }
        return;
      }

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final map = _map;
      if (map == null) return;

      await map.location.updateSettings(
        LocationComponentSettings(
          enabled: true,
          puckBearingEnabled: true,
          puckBearing: PuckBearing.HEADING,
          pulsingEnabled: true,
          showAccuracyRing: true,
        ),
      );
      await map.flyTo(
        CameraOptions(
          center: Point(
            coordinates: Position(position.longitude, position.latitude),
          ),
          zoom: 16.5,
          pitch: _is3d ? 55 : 0,
        ),
        MapAnimationOptions(duration: 850),
      );
    } catch (_) {
      if (showFailureMessage) {
        _showMessage('Could not get your location. Check GPS and try again.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _configureStyle() async {
    final map = _map;
    if (map == null) return;
    if (_baseMap == _BaseMap.night || _baseMap == _BaseMap.satellite) {
      try {
        await map.setStyleImportConfigProperty(
          'basemap',
          'lightPreset',
          'night',
        );
        await map.setStyleImportConfigProperty(
          'basemap',
          'show3dObjects',
          _is3d,
        );
      } catch (_) {
        // Classic styles don't expose Standard's import configuration.
      }
    }
  }

  Future<void> _setBaseMap(_BaseMap value) async {
    if (value == _baseMap) return;
    setState(() => _baseMap = value);
    await _map?.setStyleURI(switch (value) {
      _BaseMap.night => MapboxStyles.STANDARD,
      _BaseMap.satellite => MapboxStyles.STANDARD_SATELLITE,
      _BaseMap.terrain => MapboxStyles.OUTDOORS,
    });
  }

  Future<void> _toggle3d() async {
    setState(() => _is3d = !_is3d);
    await _configureStyle();
    final camera = await _map?.getCameraState();
    if (camera != null) {
      await _map?.setCamera(
        CameraOptions(
          center: camera.center,
          zoom: camera.zoom,
          bearing: camera.bearing,
          pitch: _is3d ? 55 : 0,
        ),
      );
    }
  }

  Future<void> _showMapLayers() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Map layers',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              for (final entry in const [
                (_BaseMap.night, 'Dark', Icons.dark_mode_outlined),
                (_BaseMap.satellite, 'Satellite', Icons.satellite_alt_outlined),
                (_BaseMap.terrain, 'Terrain', Icons.terrain_outlined),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(entry.$3, color: AppColors.lime),
                  title: Text(entry.$2),
                  trailing: _baseMap == entry.$1
                      ? const Icon(Icons.check_circle, color: AppColors.lime)
                      : null,
                  onTap: () {
                    Navigator.of(context).pop();
                    _setBaseMap(entry.$1);
                  },
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('3D buildings and view'),
                activeThumbColor: AppColors.lime,
                value: _is3d,
                onChanged: (_) => _toggle3d(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    Get.snackbar(
      'Location',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppColors.surface,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }
}

class _MapLegendItem extends StatelessWidget {
  const _MapLegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.location_on, size: 15, color: color),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600)),
  ]);
}

class _MapControl extends StatelessWidget {
  const _MapControl({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.selected = false,
    this.busy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool selected;
  final bool busy;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: const CircleBorder(),
    elevation: 4,
    child: IconButton(
      tooltip: tooltip,
      onPressed: busy ? null : onPressed,
      icon: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, color: selected ? AppColors.lime : Colors.white),
    ),
  );
}

class _Place {
  const _Place({
    required this.name,
    required this.longitude,
    required this.latitude,
    this.source = 'Mapbox Search',
  });

  final String name;
  final double longitude;
  final double latitude;
  final String source;

  factory _Place.fromJson(Map<String, dynamic> json) {
    final properties = json['properties'] as Map<String, dynamic>;
    final coordinates = properties['coordinates'] as Map<String, dynamic>?;
    final geometry = json['geometry'] as Map<String, dynamic>?;
    final position = geometry?['coordinates'] as List?;
    return _Place(
      name: (properties['full_address'] ?? properties['name_preferred'] ?? properties['name'] ?? properties['place_formatted'] ?? 'Place').toString(),
      source: 'Mapbox Search',
      longitude: coordinates != null
          ? (coordinates['longitude'] as num).toDouble()
          : (position![0] as num).toDouble(),
      latitude: coordinates != null
          ? (coordinates['latitude'] as num).toDouble()
          : (position![1] as num).toDouble(),
    );
  }
}

class _Route {
  const _Route({
    required this.distance,
    required this.duration,
    required this.coordinates,
    required this.steps,
    required this.alerts,
  });

  final double distance;
  final double duration;
  final List<Position> coordinates;
  final List<_RouteStep> steps;
  final List<String> alerts;

  factory _Route.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>;
    final coordinates = (geometry['coordinates'] as List)
        .map((point) => Position((point[0] as num).toDouble(), (point[1] as num).toDouble()))
        .toList();
    final legs = json['legs'] as List? ?? [];
    final steps = <_RouteStep>[];
    final alerts = <String>{};
    var heavyTraffic = false;
    for (final legValue in legs) {
      final leg = legValue as Map<String, dynamic>;
      for (final stepValue in (leg['steps'] as List? ?? [])) {
        final maneuver = (stepValue as Map<String, dynamic>)['maneuver'] as Map<String, dynamic>? ?? {};
        final location = maneuver['location'] as List? ?? const [];
        if (location.length >= 2) {
          steps.add(_RouteStep(
            instruction: (maneuver['instruction'] ?? 'Continue along the route').toString(),
            longitude: (location[0] as num).toDouble(),
            latitude: (location[1] as num).toDouble(),
          ));
        }
      }
      for (final incidentValue in (leg['incidents'] as List? ?? [])) {
        final incident = incidentValue as Map<String, dynamic>;
        final type = (incident['type'] ?? '').toString();
        final description = (incident['description'] ?? '').toString();
        if (description.isNotEmpty) {
          alerts.add(description);
        } else if (type.isNotEmpty) {
          alerts.add(type.replaceAll('_', ' '));
        }
      }
      if ((leg['closures'] as List? ?? []).isNotEmpty) {
        alerts.add('Road closure reported on this route');
      }
      final congestion = ((leg['annotation'] as Map<String, dynamic>?)?['congestion'] as List? ?? []);
      if (congestion.any((value) => value == 'heavy' || value == 'severe')) {
        heavyTraffic = true;
      }
    }
    if (heavyTraffic) alerts.add('Heavy traffic reported along this route');
    return _Route(
      distance: (json['distance'] as num).toDouble(),
      duration: (json['duration'] as num).toDouble(),
      coordinates: coordinates,
      steps: steps,
      alerts: alerts.toList(),
    );
  }

  String get distanceLabel => distance >= 1000
      ? '${(distance / 1000).toStringAsFixed(1)} km'
      : '${distance.round()} m';
  String get durationLabel {
    final minutes = (duration / 60).round();
    return minutes >= 60 ? '${minutes ~/ 60} hr ${minutes % 60} min' : '$minutes min';
  }
}

class _RouteStep {
  const _RouteStep({required this.instruction, required this.longitude, required this.latitude});
  final String instruction;
  final double longitude;
  final double latitude;
}

class _PlaceResults extends StatelessWidget {
  const _PlaceResults({required this.places, required this.loading, required this.onSelected});
  final List<_Place> places;
  final bool loading;
  final ValueChanged<_Place> onSelected;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF171C25),
    borderRadius: BorderRadius.circular(16),
    elevation: 8,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 300),
      child: loading && places.isEmpty
          ? const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: AppColors.lime)))
          : places.isEmpty
              ? const Padding(padding: EdgeInsets.all(16), child: Text('No places found', style: TextStyle(color: Colors.white70)))
              : ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: places.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white12),
                  itemBuilder: (context, index) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined, color: AppColors.lime),
                    title: Text(places[index].name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13)),
                    subtitle: Text(places[index].source, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    onTap: () => onSelected(places[index]),
                  ),
                ),
    ),
  );
}

class _DestinationPreview extends StatelessWidget {
  const _DestinationPreview({
    required this.place,
    required this.loading,
    required this.onDirections,
    required this.onShare,
    required this.onSave,
    required this.onYetToConquer,
    required this.onClose,
  });

  final _Place place;
  final bool loading;
  final VoidCallback onDirections;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onYetToConquer;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF171C25),
    borderRadius: BorderRadius.circular(22),
    elevation: 12,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: Color(0xFFFF453A), size: 22),
              const SizedBox(width: 8),
              const Expanded(child: Text('Destination', style: TextStyle(color: Colors.white60, fontSize: 12))),
              IconButton(onPressed: onClose, icon: const Icon(Icons.close, color: Colors.white70, size: 20)),
            ],
          ),
          Text(place.name, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17)),
          const SizedBox(height: 5),
          Text('${place.latitude.toStringAsFixed(5)}, ${place.longitude.toStringAsFixed(5)}',
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: loading ? null : onDirections,
                  icon: loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.directions),
                  label: const Text('Directions'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: Colors.black),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(onPressed: onShare, tooltip: 'Share location', icon: const Icon(Icons.share_outlined)),
              const SizedBox(width: 4),
              IconButton.filledTonal(onPressed: onSave, tooltip: 'Save place', icon: const Icon(Icons.bookmark_border)),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onYetToConquer,
              icon: const Icon(Icons.flag_outlined, size: 17),
              label: const Text('Add to Yet to Conquer'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFFC857),
                side: const BorderSide(color: Colors.white12),
                backgroundColor: const Color(0xFF202733),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _MyLocationsButton extends StatelessWidget {
  const _MyLocationsButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF171C25).withValues(alpha: 0.96),
    borderRadius: BorderRadius.circular(18),
    elevation: 5,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(18),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.bookmark_border, size: 16, color: AppColors.lime),
          SizedBox(width: 6),
          Text('My Locations', style: TextStyle(color: AppColors.lime, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      ),
    ),
  );
}

class _RouteChoices extends StatelessWidget {
  const _RouteChoices({
    required this.routes,
    required this.selected,
    required this.onSelected,
    required this.onClose,
    required this.mode,
    required this.onModeChanged,
    required this.onStart,
    required this.loading,
  });
  final List<_Route> routes;
  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback onClose;
  final _TravelMode mode;
  final ValueChanged<_TravelMode> onModeChanged;
  final VoidCallback onStart;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF171C25),
    borderRadius: BorderRadius.circular(18),
    elevation: 8,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            const Expanded(child: Text('Choose a route', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
            IconButton(onPressed: onClose, icon: const Icon(Icons.close, color: Colors.white70, size: 20)),
          ]),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                (_TravelMode.car, Icons.directions_car, 'Car'),
                (_TravelMode.motorcycle, Icons.two_wheeler, 'Motorbike'),
                (_TravelMode.bicycle, Icons.directions_bike, 'Bicycle'),
                (_TravelMode.walking, Icons.directions_walk, 'Walk'),
              ].map((entry) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  avatar: Icon(entry.$2, size: 16, color: mode == entry.$1 ? Colors.black : Colors.white70),
                  label: Text(entry.$3),
                  selected: mode == entry.$1,
                  selectedColor: AppColors.lime,
                  backgroundColor: const Color(0xFF252D3A),
                  labelStyle: TextStyle(color: mode == entry.$1 ? Colors.black : Colors.white, fontSize: 12),
                  onSelected: (_) => onModeChanged(entry.$1),
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 6),
          if (loading)
            const LinearProgressIndicator(color: AppColors.lime, minHeight: 2),
          for (var i = 0; i < routes.length; i++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(i == selected ? Icons.radio_button_checked : Icons.radio_button_off, color: i == selected ? AppColors.lime : Colors.white54),
              title: Text('${routes[i].durationLabel}  ·  ${routes[i].distanceLabel}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              subtitle: Text(i == 0 ? 'Recommended' : 'Alternative ${i + 1}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
              onTap: () => onSelected(i),
            ),
          if (routes[selected].alerts.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 4, bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFF35291D), borderRadius: BorderRadius.circular(10)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFFFC857), size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(routes[selected].alerts.take(2).join(' · '), style: const TextStyle(color: Colors.white, fontSize: 12))),
              ]),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: loading ? null : onStart,
              icon: const Icon(Icons.navigation_rounded),
              label: const Text('Start navigation'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: Colors.black),
            ),
          ),
        ],
      ),
    ),
  );
}

class _NavigationBanner extends StatelessWidget {
  const _NavigationBanner({required this.instruction, required this.remainingDistance, required this.onStop, required this.top});
  final String instruction;
  final double? remainingDistance;
  final VoidCallback onStop;
  final double top;

  @override
  Widget build(BuildContext context) => Positioned(
    top: top,
    left: 16,
    right: 16,
    child: Material(
      color: const Color(0xFF171C25),
      borderRadius: BorderRadius.circular(16),
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(children: [
          const Icon(Icons.navigation_rounded, color: AppColors.lime, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(instruction, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${remainingDistance == null ? '—' : _formatDistance(remainingDistance!)} remaining', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ])),
          IconButton(onPressed: onStop, icon: const Icon(Icons.close, color: Colors.white70)),
        ]),
      ),
    ),
  );
}

String _formatDistance(double distance) => distance >= 1000
    ? '${(distance / 1000).toStringAsFixed(1)} km'
    : '${distance.round()} m';

class _MissingMapTokenMessage extends StatelessWidget {
  const _MissingMapTokenMessage();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.map_outlined, size: 42, color: AppColors.lime),
          const SizedBox(height: 14),
          Text(
            'Map token not configured',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'The token is in .env, but this app was launched without it. Run scripts/run_with_mapbox.ps1 to pass it to Flutter, then restart the app.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

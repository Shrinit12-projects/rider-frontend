import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth.dart';

class Bookmark {
  const Bookmark({
    required this.id,
    required this.label,
    required this.bookmarkName,
    required this.fullAddress,
    required this.latitude,
    required this.longitude,
    this.customLabel,
  });

  final String id;
  final String label;
  final String? customLabel;
  final String bookmarkName;
  final String fullAddress;
  final double latitude;
  final double longitude;

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
    id: (json['id'] ?? '').toString(),
    label: (json['label'] ?? 'other').toString(),
    customLabel: json['custom_label']?.toString(),
    bookmarkName: (json['bookmark_name'] ?? '').toString(),
    fullAddress: (json['full_address'] ?? '').toString(),
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'label': label,
    if (label == 'other' && customLabel != null) 'custom_label': customLabel,
    'bookmark_name': bookmarkName,
    'full_address': fullAddress,
    'latitude': latitude,
    'longitude': longitude,
  };
}

class BookmarkApi {
  static const _baseUrl = 'https://wanderer.reistta.com';
  static const _timeout = Duration(seconds: 20);

  static Future<List<Bookmark>> list(AuthController auth) async {
    final value = await _authorized(auth, (token) => _request('GET', '/bookmarks', token));
    if (value is! List) throw const AuthException('The server returned an invalid bookmark list.');
    return value.whereType<Map<String, dynamic>>().map(Bookmark.fromJson).toList();
  }

  static Future<Bookmark> get(AuthController auth, String id) async =>
      Bookmark.fromJson(await _mapResponse(
        await _authorized(auth, (token) => _request('GET', '/bookmarks/$id', token)),
      ));

  static Future<Bookmark> create(AuthController auth, Map<String, dynamic> data) async =>
      Bookmark.fromJson(await _mapResponse(
        await _authorized(auth, (token) => _request('POST', '/bookmarks', token, data)),
      ));

  static Future<Bookmark> update(AuthController auth, String id, Map<String, dynamic> data) async =>
      Bookmark.fromJson(await _mapResponse(
        await _authorized(auth, (token) => _request('PUT', '/bookmarks/$id', token, data)),
      ));

  static Future<void> delete(AuthController auth, String id) async {
    await _authorized(auth, (token) => _request('DELETE', '/bookmarks/$id', token));
  }

  static Future<dynamic> _authorized(
    AuthController auth,
    Future<dynamic> Function(String token) action,
  ) async {
    var token = auth.savedAccessToken;
    if (token == null || token.isEmpty) {
      throw const AuthException('Please sign in again to manage saved locations.');
    }
    try {
      return await action(token);
    } on AuthException catch (error) {
      if (error.statusCode != HttpStatus.unauthorized) rethrow;
      token = await auth.refreshAccessToken();
      return action(token);
    }
  }

  static Future<Map<String, dynamic>> _mapResponse(dynamic value) async {
    if (value is Map<String, dynamic>) return value;
    throw const AuthException('The server returned invalid bookmark details.');
  }

  static Future<dynamic> _request(
    String method,
    String path,
    String token, [
    Map<String, dynamic>? payload,
  ]) async {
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
        try {
          decoded = jsonDecode(body);
        } on FormatException {
          decoded = null;
        }
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic>
            ? AuthApi.responseMessage(decoded, body.trim())
            : body.trim().isEmpty ? 'Bookmark request failed. Please try again.' : body.trim();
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

class BookmarkCreateScreen extends StatefulWidget {
  const BookmarkCreateScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.initialName,
    required this.initialAddress,
    this.existing,
  });

  final double latitude;
  final double longitude;
  final String initialName;
  final String initialAddress;
  final Bookmark? existing;

  @override
  State<BookmarkCreateScreen> createState() => _BookmarkCreateScreenState();
}

class _BookmarkCreateScreenState extends State<BookmarkCreateScreen> {
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _customLabel;
  late String _label;
  bool _saving = false;

  static const _labels = <(String, String, IconData)>[
    ('home', 'Home', Icons.home_outlined),
    ('pg', 'PG', Icons.bed_outlined),
    ('rent_room', 'Rent Room', Icons.key_outlined),
    ('work', 'Work', Icons.work_outline),
    ('other', 'Other', Icons.sell_outlined),
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _name = TextEditingController(text: item?.bookmarkName ?? widget.initialName);
    _address = TextEditingController(text: item?.fullAddress ?? widget.initialAddress);
    _customLabel = TextEditingController(text: item?.customLabel ?? '');
    _label = item?.label ?? 'home';
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _customLabel.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _address.text.trim().isEmpty ||
        (_label == 'other' && _customLabel.text.trim().isEmpty)) {
      _message('Enter a bookmark name, address, and custom label if needed.');
      return;
    }
    setState(() => _saving = true);
    try {
      final auth = Get.find<AuthController>();
      final item = widget.existing;
      final data = <String, dynamic>{
        'label': _label,
        if (_label == 'other') 'custom_label': _customLabel.text.trim(),
        'bookmark_name': _name.text.trim(),
        'full_address': _address.text.trim(),
        'latitude': item?.latitude ?? widget.latitude,
        'longitude': item?.longitude ?? widget.longitude,
      };
      if (item == null) {
        await BookmarkApi.create(auth, data);
      } else {
        await BookmarkApi.update(auth, item.id, data);
      }
      if (mounted) Get.back(result: true);
    } catch (error) {
      _message(error is AuthException ? error.message : 'Could not save this location.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
            child: Row(children: [
              IconButton(onPressed: Get.back, icon: const Icon(Icons.arrow_back)),
              Expanded(child: Text(widget.existing == null ? 'Create Bookmark' : 'Edit Bookmark', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
              const SizedBox(width: 48),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              children: [
                _LocationCard(
                  name: widget.existing?.bookmarkName ?? widget.initialName,
                  latitude: widget.existing?.latitude ?? widget.latitude,
                  longitude: widget.existing?.longitude ?? widget.longitude,
                ),
                const SizedBox(height: 22),
                const _FieldLabel('Choose Label'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final option in _labels)
                    ChoiceChip(
                      avatar: Icon(option.$3, size: 16, color: _label == option.$1 ? AppColors.lime : Colors.white70),
                      label: Text(option.$2),
                      selected: _label == option.$1,
                      onSelected: (_) => setState(() => _label = option.$1),
                      selectedColor: const Color(0x3321E58A),
                      backgroundColor: const Color(0xFF1C232D),
                      side: BorderSide(color: _label == option.$1 ? AppColors.lime : Colors.white10),
                      labelStyle: TextStyle(color: _label == option.$1 ? AppColors.lime : Colors.white70, fontSize: 12),
                    ),
                ]),
                if (_label == 'other') ...[
                  const SizedBox(height: 12),
                  _input(_customLabel, 'Custom label', maxLines: 1),
                ],
                const SizedBox(height: 20),
                const _FieldLabel('Bookmark Name'),
                const SizedBox(height: 8),
                _input(_name, 'Name this location', maxLines: 1),
                const SizedBox(height: 16),
                const _FieldLabel('Full Address'),
                const SizedBox(height: 8),
                _input(_address, 'Enter full address', maxLines: 3),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(children: [
              SizedBox(width: double.infinity, height: 48, child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.bookmark_add_outlined),
                label: Text(widget.existing == null ? 'Save Bookmark' : 'Update Bookmark'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.lime, foregroundColor: Colors.black),
              )),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, height: 42, child: OutlinedButton(onPressed: Get.back, child: const Text('Cancel'))),
            ]),
          ),
        ],
      ),
    ),
  );

  Widget _input(TextEditingController controller, String hint, {required int maxLines}) => TextField(
    controller: controller,
    maxLines: maxLines,
    style: const TextStyle(color: Colors.white, fontSize: 13),
    decoration: InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFF1C232D),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
    ),
  );
}

class BookmarkListScreen extends StatefulWidget {
  const BookmarkListScreen({super.key});

  @override
  State<BookmarkListScreen> createState() => _BookmarkListScreenState();
}

class _BookmarkListScreenState extends State<BookmarkListScreen> {
  final _search = TextEditingController();
  List<Bookmark> _items = [];
  String _filter = 'all';
  bool _loading = true;

  static const _filters = <(String, String)>[
    ('all', 'All'), ('home', 'Home'), ('pg', 'PG'),
    ('rent_room', 'Rent Room'), ('work', 'Work'), ('other', 'Other'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _items = await BookmarkApi.list(Get.find<AuthController>());
    } catch (error) {
      _message(error is AuthException ? error.message : 'Could not load saved locations.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Bookmark> get _visibleItems {
    final query = _search.text.trim().toLowerCase();
    return _items.where((item) {
      final matchesFilter = _filter == 'all' || item.label == _filter;
      final matchesQuery = query.isEmpty || '${item.bookmarkName} ${item.fullAddress} ${item.customLabel ?? ''}'.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  Future<void> _select(Bookmark item) async {
    try {
      final detailed = await BookmarkApi.get(Get.find<AuthController>(), item.id);
      if (mounted) Get.back(result: detailed);
    } catch (_) {
      if (mounted) Get.back(result: item);
    }
  }

  Future<void> _edit(Bookmark item) async {
    final result = await Get.to<bool>(() => BookmarkCreateScreen(
      latitude: item.latitude,
      longitude: item.longitude,
      initialName: item.bookmarkName,
      initialAddress: item.fullAddress,
      existing: item,
    ), transition: Transition.rightToLeft);
    if (result == true) _load();
  }

  Future<void> _delete(Bookmark item) async {
    final confirm = await Get.dialog<bool>(AlertDialog(
      backgroundColor: const Color(0xFF1C232D),
      title: const Text('Delete saved location?'),
      content: Text('Remove ${item.bookmarkName} from My Locations?'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
        TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
      ],
    ));
    if (confirm != true) return;
    try {
      await BookmarkApi.delete(Get.find<AuthController>(), item.id);
      if (mounted) setState(() => _items.removeWhere((value) => value.id == item.id));
    } catch (error) {
      _message(error is AuthException ? error.message : 'Could not delete saved location.');
    }
  }

  void _message(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(onPressed: Get.back, icon: const Icon(Icons.arrow_back)),
        title: const Text('My Locations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search address, tag, or nickname...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: PopupMenuButton<String>(
                tooltip: 'Filter by label',
                onSelected: (value) => setState(() => _filter = value),
                itemBuilder: (context) => [
                  for (final option in _filters)
                    PopupMenuItem(value: option.$1, child: Text(option.$2)),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.filter_list, size: 18),
                    const SizedBox(width: 3),
                    Text(_filters.firstWhere((item) => item.$1 == _filter).$2, style: const TextStyle(fontSize: 11)),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ]),
                ),
              ),
              filled: true,
              fillColor: const Color(0xFF1C232D),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.lime))
              : items.isEmpty
                  ? Center(child: Text(_items.isEmpty ? 'No saved locations yet' : 'No matching locations', style: const TextStyle(color: Colors.white60)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Material(
                          color: const Color(0xFF1C232D),
                          borderRadius: BorderRadius.circular(20),
                          child: ListTile(
                            onTap: () => _select(item),
                            leading: CircleAvatar(backgroundColor: const Color(0x3321E58A), child: Icon(_iconFor(item.label), color: AppColors.lime, size: 19)),
                            title: Text(item.bookmarkName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            subtitle: Text(item.fullAddress, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                onPressed: () => _edit(item),
                                tooltip: 'Edit',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(width: 32, height: 36),
                                icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.white70),
                              ),
                              IconButton(
                                onPressed: () => _delete(item),
                                tooltip: 'Delete',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(width: 32, height: 36),
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}

IconData _iconFor(String label) => switch (label) {
  'home' => Icons.home_outlined,
  'pg' => Icons.bed_outlined,
  'rent_room' => Icons.key_outlined,
  'work' => Icons.work_outline,
  _ => Icons.place_outlined,
};

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.name, required this.latitude, required this.longitude});
  final String name;
  final double latitude;
  final double longitude;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF1C232D), borderRadius: BorderRadius.circular(18)),
    child: Row(children: [
      const CircleAvatar(backgroundColor: Color(0x3321E58A), child: Icon(Icons.home_outlined, color: AppColors.lime)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text('${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ])),
      const SizedBox(width: 8),
      const Text('Map Pin', style: TextStyle(color: AppColors.lime, fontSize: 10, fontWeight: FontWeight.w700)),
    ]),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700));
}

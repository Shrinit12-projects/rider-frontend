import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';

final Map<bool, Uint8List> _cache = {};

Future<Uint8List> crownPinImage({required bool conquered}) async {
  final cached = _cache[conquered];
  if (cached != null) return cached;

  final asset = conquered
      ? 'assets/map_related_icons/gold_crown_pointer.svg'
      : 'assets/map_related_icons/silver_crown_pointer.svg';
  final pictureInfo = await vg.loadPicture(SvgAssetLoader(asset), null);
  final image = await pictureInfo.picture.toImage(130, 160);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  pictureInfo.picture.dispose();
  final bytes = png!.buffer.asUint8List();
  _cache[conquered] = bytes;
  return bytes;
}

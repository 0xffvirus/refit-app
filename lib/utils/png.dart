import 'dart:typed_data';
import 'dart:ui' as ui;

/// The picture drawn again, so that where and when it was taken stay on the
/// phone. With [width] it is made that wide.
Future<Uint8List> asPng(Uint8List bytes, {int? width}) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
  final image = (await codec.getNextFrame()).image;
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  codec.dispose();
  return png!.buffer.asUint8List();
}

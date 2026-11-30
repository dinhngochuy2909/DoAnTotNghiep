import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../log.dart';

/// Chọn ảnh từ máy tính / thiết bị trên Web và nén tối ưu (kích thước tối đa 800px, JPEG 82%)
Future<String?> pickAndProcessImage() async {
  final completer = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*';

  input.onChange.listen((_) {
    final file = input.files?.item(0);
    if (file == null) {
      completer.complete(null);
      return;
    }
    final reader = web.FileReader();
    reader.onLoadEnd.listen((_) {
      final result = reader.result;
      if (result == null || !result.isA<JSString>()) {
        completer.complete(null);
        return;
      }
      _compress((result as JSString).toDart, completer);
    });
    reader.readAsDataURL(file);
  });
  input.click();

  return completer.future;
}

/// Thu nhỏ ảnh bằng canvas để lưu nhanh và nhẹ; lỗi thì dùng ảnh gốc.
void _compress(String dataUrl, Completer<String?> completer) {
  const maxDim = 800;
  final image = web.HTMLImageElement();
  image.onLoad.listen((_) {
    try {
      var width = image.naturalWidth == 0 ? maxDim : image.naturalWidth;
      var height = image.naturalHeight == 0 ? 600 : image.naturalHeight;
      if (width > maxDim || height > maxDim) {
        if (width > height) {
          height = (height * maxDim / width).round();
          width = maxDim;
        } else {
          width = (width * maxDim / height).round();
          height = maxDim;
        }
      }
      final canvas = web.HTMLCanvasElement()
        ..width = width
        ..height = height;
      (canvas.getContext('2d')! as web.CanvasRenderingContext2D).drawImage(image, 0, 0, width, height);
      completer.complete(canvas.toDataURL('image/jpeg', 0.82.toJS));
    } catch (e) {
      logError('imagePicker.compress', e);
      completer.complete(dataUrl);
    }
  });
  image.onError.listen((_) => completer.complete(dataUrl));
  image.src = dataUrl;
}

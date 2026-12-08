import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// Đặt một lớp HTML trong suốt ngay dưới [child]. Trên web, khung nhúng (bản đồ) nhận chuột trước mọi thứ
/// Flutter vẽ đè lên nó, nên nút nổi nằm trên bản đồ sẽ bấm không ăn nếu thiếu lớp này.
class PointerShield extends StatelessWidget {
  final Widget child;

  const PointerShield({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: HtmlElementView.fromTagName(
            tagName: 'div',
            isVisible: false,
            onElementCreated: (element) {
              final layer = element as web.HTMLElement;
              layer.style
                ..width = '100%'
                ..height = '100%';
              // Đang nhấn giữ (kéo nút) thì mọi chuyển động vẫn về trang, kể cả khi con trỏ lướt qua bản đồ.
              layer.addEventListener(
                'pointerdown',
                ((web.PointerEvent event) => layer.setPointerCapture(event.pointerId)).toJS,
              );
            },
          ),
        ),
        child,
      ],
    );
  }
}

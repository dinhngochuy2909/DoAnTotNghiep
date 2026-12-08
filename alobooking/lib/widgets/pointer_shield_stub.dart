import 'package:flutter/widgets.dart';

/// Ngoài web không có khung nhúng nên không cần chắn gì.
class PointerShield extends StatelessWidget {
  final Widget child;

  const PointerShield({super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

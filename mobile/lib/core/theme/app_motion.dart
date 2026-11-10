import 'package:flutter/material.dart';

abstract final class AppMotion {
  static const press = Duration(milliseconds: 180);
  static const enter = Duration(milliseconds: 280);
  static const question = Duration(milliseconds: 400);
  static const page = Duration(milliseconds: 280);
  static const shake = Duration(milliseconds: 420);
  static const celebrate = Duration(milliseconds: 1600);
  static const curve = Curves.easeOutCubic;

  static Duration of(BuildContext context, Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return duration;
  }
}

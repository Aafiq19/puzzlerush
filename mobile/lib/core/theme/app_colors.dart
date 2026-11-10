import 'package:flutter/material.dart';

/// Rush Paper colour tokens.
abstract final class AppColors {
  /// Cool lavender-tinted paper so indigo cards and gold medals read clearly.
  static const canvas = Color(0xFFF4F1FA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1C1A22);
  static const muted = Color(0xFF6B6575);
  static const primary = Color(0xFF5B4BFF);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primarySoft = Color(0xFFEEECFF);
  static const secondary = Color(0xFF7B5CFF);
  static const secondarySoft = Color(0xFFF3E8FF);
  static const success = Color(0xFF0F9F6E);
  static const successSoft = Color(0xFFE7F8F2);
  static const onSuccess = Color(0xFFFFFFFF);
  static const error = Color(0xFFD94838);
  static const errorSoft = Color(0xFFFFE8E4);
  static const onError = Color(0xFFFFFFFF);
  static const warning = Color(0xFFD97706);
  static const warningSoft = Color(0xFFFFF3DC);
  static const reward = Color(0xFFF5A524);
  static const rewardSoft = Color(0xFFFFF6E4);
  static const info = Color(0xFF2F6BFF);
  static const infoSoft = Color(0xFFE7EEFF);
  static const border = Color(0xFFE3DFF0);
  static const disabledFill = Color(0xFFEDEAF5);
  static const disabledInk = Color(0xFF9A958C);
  static const gold = Color(0xFFE2B422);
  static const silver = Color(0xFF8E97AB);
  static const bronze = Color(0xFFC47A4A);

  static const numberA = Color(0xFF2F6BFF);
  static const numberB = Color(0xFF6B4CFF);
  static const operator = Color(0xFFC45C26);
  static const numberC = Color(0xFF0F8F7A);

  /// Back-compat aliases used by older screens during the redesign.
  static const rush = primary;
  static const pattern = secondary;
  static const lifeLost = error;
  static const onCanvas = ink;
}

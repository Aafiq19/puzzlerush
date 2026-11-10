import 'package:flutter/material.dart';

import 'app_colors.dart';

class RushTokens extends ThemeExtension<RushTokens> {
  const RushTokens({
    required this.numberA,
    required this.numberB,
    required this.operator,
    required this.numberC,
    required this.reward,
    required this.warning,
    required this.success,
    required this.info,
    required this.primarySoft,
    required this.secondarySoft,
    required this.successSoft,
    required this.errorSoft,
    required this.rewardSoft,
    required this.infoSoft,
    required this.warningSoft,
    required this.cardShadow,
  });

  final Color numberA;
  final Color numberB;
  final Color operator;
  final Color numberC;
  final Color reward;
  final Color warning;
  final Color success;
  final Color info;
  final Color primarySoft;
  final Color secondarySoft;
  final Color successSoft;
  final Color errorSoft;
  final Color rewardSoft;
  final Color infoSoft;
  final Color warningSoft;
  final List<BoxShadow> cardShadow;

  static final paper = RushTokens(
    numberA: AppColors.numberA,
    numberB: AppColors.numberB,
    operator: AppColors.operator,
    numberC: AppColors.numberC,
    reward: AppColors.reward,
    warning: AppColors.warning,
    success: AppColors.success,
    info: AppColors.info,
    primarySoft: AppColors.primarySoft,
    secondarySoft: AppColors.secondarySoft,
    successSoft: AppColors.successSoft,
    errorSoft: AppColors.errorSoft,
    rewardSoft: AppColors.rewardSoft,
    infoSoft: AppColors.infoSoft,
    warningSoft: AppColors.warningSoft,
    cardShadow: [
      BoxShadow(
        color: AppColors.ink.withAlpha(0x14),
        offset: const Offset(0, 8),
        blurRadius: 24,
      ),
    ],
  );

  static RushTokens of(BuildContext context) {
    return Theme.of(context).extension<RushTokens>() ?? paper;
  }

  @override
  RushTokens copyWith({
    Color? numberA,
    Color? numberB,
    Color? operator,
    Color? numberC,
    Color? reward,
    Color? warning,
    Color? success,
    Color? info,
    Color? primarySoft,
    Color? secondarySoft,
    Color? successSoft,
    Color? errorSoft,
    Color? rewardSoft,
    Color? infoSoft,
    Color? warningSoft,
    List<BoxShadow>? cardShadow,
  }) {
    return RushTokens(
      numberA: numberA ?? this.numberA,
      numberB: numberB ?? this.numberB,
      operator: operator ?? this.operator,
      numberC: numberC ?? this.numberC,
      reward: reward ?? this.reward,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      info: info ?? this.info,
      primarySoft: primarySoft ?? this.primarySoft,
      secondarySoft: secondarySoft ?? this.secondarySoft,
      successSoft: successSoft ?? this.successSoft,
      errorSoft: errorSoft ?? this.errorSoft,
      rewardSoft: rewardSoft ?? this.rewardSoft,
      infoSoft: infoSoft ?? this.infoSoft,
      warningSoft: warningSoft ?? this.warningSoft,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  RushTokens lerp(ThemeExtension<RushTokens>? other, double t) {
    if (other is! RushTokens) {
      return this;
    }
    return RushTokens(
      numberA: Color.lerp(numberA, other.numberA, t) ?? numberA,
      numberB: Color.lerp(numberB, other.numberB, t) ?? numberB,
      operator: Color.lerp(operator, other.operator, t) ?? operator,
      numberC: Color.lerp(numberC, other.numberC, t) ?? numberC,
      reward: Color.lerp(reward, other.reward, t) ?? reward,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      success: Color.lerp(success, other.success, t) ?? success,
      info: Color.lerp(info, other.info, t) ?? info,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      secondarySoft:
          Color.lerp(secondarySoft, other.secondarySoft, t) ?? secondarySoft,
      successSoft: Color.lerp(successSoft, other.successSoft, t) ?? successSoft,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t) ?? errorSoft,
      rewardSoft: Color.lerp(rewardSoft, other.rewardSoft, t) ?? rewardSoft,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t) ?? infoSoft,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t) ?? warningSoft,
      cardShadow:
          BoxShadow.lerpList(cardShadow, other.cardShadow, t) ?? cardShadow,
    );
  }
}

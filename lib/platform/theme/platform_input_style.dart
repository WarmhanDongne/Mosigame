import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

/// 게임 공용 입력칸의 모양을 재사용하면서 플랫폼 팔레트를 주입합니다.
InputDecoration platformInputDecoration(
  BuildContext context, {
  String? hintText,
  Widget? suffix,
  String? errorText,
  bool dense = false,
}) {
  final theme = MosiColorTheme.of(context);
  final source = mosiInputDecoration(
    hintText: hintText,
    suffix: suffix,
    errorText: errorText,
    dense: dense,
  );
  InputBorder? themed(InputBorder? value) => value?.copyWith(
    borderSide: value.borderSide.copyWith(
      color: theme.resolve(value.borderSide.color),
    ),
  );
  return source.copyWith(
    fillColor: theme.resolve(source.fillColor!),
    hintStyle: source.hintStyle?.copyWith(
      color: theme.resolve(source.hintStyle!.color!),
    ),
    errorStyle: source.errorStyle?.copyWith(
      color: theme.resolve(source.errorStyle!.color!),
    ),
    border: themed(source.border),
    enabledBorder: themed(source.enabledBorder),
    focusedBorder: themed(source.focusedBorder),
    errorBorder: themed(source.errorBorder),
    focusedErrorBorder: themed(source.focusedErrorBorder),
    disabledBorder: themed(source.disabledBorder),
  );
}

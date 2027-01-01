import 'package:flutter/material.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 로그인·회원가입 입력칸의 모양입니다(디자인 캔버스 '로그인').
///
/// [scale]은 시안 대비 화면 비율이고, [invalid]면 테두리를 빨갛게 그립니다.
InputDecoration platformInputDecoration(
  BuildContext context, {
  String? hintText,
  Widget? suffix,
  double scale = 1,
  bool invalid = false,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18 * scale),
    borderSide: BorderSide(color: color, width: width),
  );
  final line = invalid ? LobbyProtoStyle.fresh : LobbyProtoStyle.primaryA(.26);
  return InputDecoration(
    hintText: hintText,
    hintStyle: platformFieldTextStyle(
      context,
      scale: scale,
      color: LobbyProtoStyle.inkA(.56),
    ),
    filled: true,
    fillColor: LobbyProtoStyle.surface,
    isDense: true,
    constraints: BoxConstraints(minHeight: 56 * scale),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 18 * scale,
      vertical: 16 * scale,
    ),
    suffixIcon: suffix,
    counterText: '',
    border: border(line, 1.5),
    enabledBorder: border(line, 1.5),
    disabledBorder: border(LobbyProtoStyle.primaryA(.14), 1.5),
    focusedBorder: border(
      invalid ? LobbyProtoStyle.fresh : LobbyProtoStyle.primary,
      2,
    ),
  );
}

/// 입력칸에 적는 글자입니다.
TextStyle platformFieldTextStyle(
  BuildContext context, {
  double scale = 1,
  Color? color,
}) => LobbyProtoStyle.text(
  17 * scale,
  color: color,
  locale: Localizations.maybeLocaleOf(context),
);

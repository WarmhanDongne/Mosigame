import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_even_lines.dart';

/// 한글 단어가 줄 끝에서 끊기지 않는 [Text]입니다. 화면의 글은 모두 이 위젯으로
/// 씁니다.
///
/// Flutter는 한글을 글자 사이 어디서나 나눠 "있 / 어요"처럼 끊습니다. 여기서는
/// 띄어쓴 곳에서만 줄을 바꾸고, 짧은 마지막 단어가 혼자 내려가지 않게 앞 단어와
/// 묶습니다. 여러 줄이면 줄 길이도 비슷하게 맞춥니다([MosiEvenLines]).
/// 중국어처럼 띄어쓰지 않는 글은 이음표 없이 줄 길이만 맞춥니다
/// (docs/design/KOREAN_LINE_BREAK.md).
class MosiText extends Text {
  const MosiText(
    super.data, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.locale,
    super.softWrap,
    super.overflow,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
    super.textWidthBasis,
    super.textHeightBehavior,
  });

  const MosiText.rich(
    super.textSpan, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.locale,
    super.softWrap,
    super.overflow,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
    super.textWidthBasis,
    super.textHeightBehavior,
  }) : super.rich();

  @override
  Widget build(BuildContext context) {
    if (maxLines == 1 || softWrap == false) return super.build(context);
    final inherited = DefaultTextStyle.of(context);
    if (!inherited.softWrap || (maxLines ?? inherited.maxLines) == 1) {
      return super.build(context);
    }
    return MosiEvenLines(
      textAlign: textAlign ?? inherited.textAlign ?? TextAlign.start,
      child: _wrapped(context, inherited),
    );
  }

  Widget _wrapped(BuildContext context, DefaultTextStyle inherited) {
    final data = this.data;
    final span = textSpan;
    final spacing =
        (style?.inherit ?? true ? inherited.style.merge(style) : style)
            ?.letterSpacing ??
        0;
    if (data != null) {
      final joined = mosiWrapWords(data);
      if (identical(joined, data)) return super.build(context);
      final label = semanticsLabel ?? data;
      // 안쪽에 Text를 하나 더 만들지 않아, 글을 찾는 쪽에는 원래 글만 보입니다.
      return (spacing == 0
              ? _copy(data: joined, label: label)
              : _copy(
                  span: TextSpan(children: _spaced(joined)),
                  label: label,
                ))
          .build(context);
    }
    if (span == null) return super.build(context);
    return _copy(
      span: _joinSpan(span, spacing),
      label: semanticsLabel,
    ).build(context);
  }

  Text _copy({String? data, InlineSpan? span, String? label}) => data != null
      ? Text(
          data,
          style: style,
          strutStyle: strutStyle,
          textAlign: textAlign,
          textDirection: textDirection,
          locale: locale,
          softWrap: softWrap,
          overflow: overflow,
          textScaler: textScaler,
          maxLines: maxLines,
          semanticsLabel: label,
          textWidthBasis: textWidthBasis,
          textHeightBehavior: textHeightBehavior,
        )
      : Text.rich(
          span!,
          style: style,
          strutStyle: strutStyle,
          textAlign: textAlign,
          textDirection: textDirection,
          locale: locale,
          softWrap: softWrap,
          overflow: overflow,
          textScaler: textScaler,
          maxLines: maxLines,
          semanticsLabel: label,
          textWidthBasis: textWidthBasis,
          textHeightBehavior: textHeightBehavior,
        );
}

/// 한 줄로 두는 글입니다. 칸보다 길면 줄임표로 자르지 않고 작게 그립니다.
///
/// 닉네임이나 짧은 제목처럼 끝까지 보여야 하는 글에 씁니다.
class MosiFitText extends StatelessWidget {
  const MosiFitText(
    this.data, {
    super.key,
    this.style,
    this.alignment = Alignment.center,
  });

  final String data;
  final TextStyle? style;

  /// 작아진 글을 칸의 어느 쪽에 붙일지입니다.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: MosiText(data, maxLines: 1, softWrap: false, style: style),
  );
}

const String _joiner = '\u2060';
const TextStyle _noSpacing = TextStyle(letterSpacing: 0);

/// 자간은 보이지 않는 이음표에도 붙어 글이 넓어지거나 좁아집니다. 이음표만 자간을
/// 0으로 두어 원래 폭을 지킵니다.
List<InlineSpan> _spaced(String joined) {
  final spans = <InlineSpan>[];
  for (final (index, part) in joined.split(_joiner).indexed) {
    if (index > 0) {
      spans.add(const TextSpan(text: _joiner, style: _noSpacing));
    }
    spans.add(TextSpan(text: part));
  }
  return spans;
}

InlineSpan _joinSpan(InlineSpan span, double spacing) {
  if (span is! TextSpan) return span;
  final text = span.text;
  final own = span.style?.letterSpacing ?? spacing;
  final joined = text == null ? null : mosiKeepWords(text);
  final changed = joined != null && !identical(joined, text);
  final split = changed && own != 0;
  return TextSpan(
    text: split ? null : joined,
    style: span.style,
    recognizer: span.recognizer,
    mouseCursor: span.mouseCursor,
    onEnter: span.onEnter,
    onExit: span.onExit,
    semanticsLabel: span.semanticsLabel ?? (changed && !split ? text : null),
    locale: span.locale,
    spellOut: span.spellOut,
    children: <InlineSpan>[
      if (split) ..._spaced(joined),
      for (final child in span.children ?? const <InlineSpan>[])
        _joinSpan(child, own),
    ],
  );
}

final LinkedHashMap<String, String> _cache = LinkedHashMap<String, String>();
const int _cacheLimit = 400;

/// [mosiKeepWords]에 더해, 짧은 마지막 단어가 혼자 다음 줄로 내려가지 않게 앞
/// 단어와 묶습니다. 바뀐 것이 없으면 받은 글을 그대로 돌려줍니다.
String mosiWrapWords(String value) {
  final cached = _cache[value];
  if (cached != null) return cached;
  final kept = mosiKeepWords(value);
  final result = identical(kept, value)
      ? value
      : kept.split('\n').map(_bindLastWord).join('\n');
  if (_cache.length >= _cacheLimit) _cache.remove(_cache.keys.first);
  return _cache[value] = result;
}

/// 한글 단어 안 글자 사이에 보이지 않는 이음표(U+2060)를 넣어 띄어쓴 곳에서만
/// 줄이 바뀌게 합니다.
///
/// 띄어쓰지 않은 글은 한 단어이므로 그대로 둡니다. 칸보다 긴 단어는 원래처럼 글자
/// 사이에서 나뉩니다.
String mosiKeepWords(String value) {
  if (!value.contains(' ') && !value.contains('\n')) return value;
  if (!value.runes.any(_isHangul)) return value;
  final buffer = StringBuffer();
  int? before;
  for (final rune in value.runes) {
    if (before != null &&
        (_isHangul(before) || _isHangul(rune)) &&
        !_isOpen(before) &&
        !_isSpace(rune) &&
        !_isJoin(before) &&
        !_isJoin(rune)) {
      buffer.write(_joiner);
    }
    buffer.writeCharCode(rune);
    before = rune;
  }
  return buffer.toString();
}

/// 이 글자 수보다 짧은 마지막 단어만 묶습니다. 이음표는 세지 않습니다.
const int _shortLastWord = 5;
const int _boundWords = 12;

String _bindLastWord(String line) {
  final last = line.lastIndexOf(' ');
  if (last <= 0) return line;
  final before = line.lastIndexOf(' ', last - 1);
  // 두 단어뿐이면 묶을 것이 없습니다.
  if (before < 0) return line;
  int length(int start, int end) =>
      line.substring(start, end).replaceAll(_joiner, '').length;
  final tail = length(last + 1, line.length);
  if (tail == 0 || tail > _shortLastWord) return line;
  if (tail + length(before + 1, last) > _boundWords) return line;
  return line.replaceRange(last, last + 1, '\u00a0');
}

bool _isHangul(int rune) =>
    (rune >= 0xac00 && rune <= 0xd7a3) ||
    (rune >= 0x1100 && rune <= 0x11ff) ||
    (rune >= 0x3130 && rune <= 0x318f);

bool _isSpace(int rune) =>
    rune == 0x20 ||
    rune == 0x0a ||
    rune == 0x0d ||
    rune == 0x09 ||
    rune == 0xa0;

/// 뒤에서 줄을 바꿔도 자연스러운 글자입니다(수집·이용, 켜기/끄기).
bool _isOpen(int rune) =>
    _isSpace(rune) ||
    rune == 0xb7 ||
    rune == 0x2f ||
    rune == 0x2d ||
    rune == 0x2013 ||
    rune == 0x2014 ||
    rune == 0x2192;

/// 이미 이어진 글자이거나 앞 글자에 붙는 표시(이모지 변형 등)입니다.
bool _isJoin(int rune) =>
    rune == 0x2060 || rune == 0x200d || (rune >= 0xfe00 && rune <= 0xfe0f);

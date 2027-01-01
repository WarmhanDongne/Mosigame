import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 화면 폭이 부족할 때 공백 단위로 문장을 균형 있게 나눕니다.
///
/// Flutter의 기본 한글 줄바꿈은 글자 사이에서도 줄을 나눌 수 있어 마지막 한두
/// 글자만 다음 줄에 남을 수 있습니다. 이 위젯은 한 줄에 들어가지 않는 짧은 안내
/// 문구에만 명시적인 줄바꿈을 넣어, 가능한 한 단어를 함께 유지합니다. 주어진
/// 줄 수 안에서 균형 잡힌 배치가 불가능하면 글자 크기도 조금 줄입니다. 그래도 넘치면
/// 글이 잘리지 않을 때까지 더 줄입니다.
class MosiBalancedText extends StatelessWidget {
  const MosiBalancedText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines = 2,
    this.overflow = TextOverflow.clip,
    this.semanticsLabel,
    this.availableWidth,
  }) : assert(maxLines > 0);

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int maxLines;
  final TextOverflow overflow;
  final String? semanticsLabel;

  /// 부모가 이미 계산한 실제 글자 폭입니다.
  ///
  /// [IntrinsicHeight] 안에서는 [LayoutBuilder]가 intrinsic 크기를 제공할 수
  /// 없으므로, 그 구조에서만 이 값을 넘겨 같은 줄바꿈 계산을 사용합니다.
  final double? availableWidth;

  @override
  Widget build(BuildContext context) {
    final knownWidth = availableWidth;
    if (knownWidth != null) return _buildForWidth(context, knownWidth);
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildForWidth(context, constraints.maxWidth),
    );
  }

  Widget _buildForWidth(BuildContext context, double width) {
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    final fitted = width.isFinite && width > 0
        ? _shrinkToFit(
            _fitForWidth(
              data,
              maxWidth: width,
              maxLines: maxLines,
              style: effectiveStyle,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              locale: Localizations.maybeLocaleOf(context),
            ),
            maxWidth: width,
            maxLines: maxLines,
            style: effectiveStyle,
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            locale: Localizations.maybeLocaleOf(context),
          )
        : _BalancedFit(data, 1, wrap: true);
    final effectiveFontSize = effectiveStyle.fontSize;
    final fittedStyle = fitted.scale < 1 && effectiveFontSize != null
        ? (style ?? const TextStyle()).copyWith(
            fontSize: effectiveFontSize * fitted.scale,
          )
        : style;
    // 줄을 이미 나눈 글은 그대로 그리고, 나누지 못한 글만 단어 단위로 나눕니다.
    return fitted.wrap
        ? MosiText(
            fitted.text,
            style: fittedStyle,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            semanticsLabel: semanticsLabel ?? data,
          )
        : Text(
            fitted.text,
            style: fittedStyle,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            semanticsLabel: semanticsLabel ?? data,
          );
  }
}

// 문장이 정해진 줄 수에 들어오지 않을 때만 최대 15%까지 줄입니다.
const _minimumFontScalePercent = 85;
const _fontScaleStepPercent = 1;

// 긴 닉네임처럼 나눌 수 없는 글이 잘리지 않게 줄이는 마지막 한도입니다.
const _smallestFontScalePercent = 40;

/// [fit]이 여전히 칸을 넘치면 잘리지 않는 크기까지 더 줄입니다.
_BalancedFit _shrinkToFit(
  _BalancedFit fit, {
  required double maxWidth,
  required int maxLines,
  required TextStyle style,
  required TextDirection textDirection,
  required TextScaler textScaler,
  required Locale? locale,
}) {
  final fontSize = style.fontSize;
  if (fontSize == null || fontSize <= 0) return fit;
  final text = mosiWrapWords(fit.text);
  bool fits(double scale) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(fontSize: fontSize * scale),
      ),
      textDirection: textDirection,
      textScaler: textScaler,
      locale: locale,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);
    final fits =
        !painter.didExceedMaxLines && painter.minIntrinsicWidth <= maxWidth - 1;
    painter.dispose();
    return fits;
  }

  var percent = (fit.scale * 100).round();
  while (percent > _smallestFontScalePercent && !fits(percent / 100)) {
    percent -= _fontScaleStepPercent;
  }
  return _BalancedFit(fit.text, percent / 100, wrap: fit.wrap);
}

_BalancedFit _fitForWidth(
  String text, {
  required double maxWidth,
  required int maxLines,
  required TextStyle style,
  required TextDirection textDirection,
  required TextScaler textScaler,
  required Locale? locale,
}) {
  if (maxLines == 1 || text.contains('\n')) return _BalancedFit(text, 1);
  if (_balanceUnits(text, locale).values.length < 2) {
    return _BalancedFit(text, 1);
  }
  final fontSize = style.fontSize;
  if (fontSize == null || fontSize <= 0) {
    return _BalancedFit(
      _balanceForWidth(
            text,
            maxWidth: maxWidth,
            maxLines: maxLines,
            style: style,
            textDirection: textDirection,
            textScaler: textScaler,
            locale: locale,
          ) ??
          text,
      1,
    );
  }

  for (
    var percent = 100;
    percent >= _minimumFontScalePercent;
    percent -= _fontScaleStepPercent
  ) {
    final scale = percent / 100;
    final balanced = _balanceForWidth(
      text,
      maxWidth: maxWidth,
      maxLines: maxLines,
      style: style.copyWith(fontSize: fontSize * scale),
      textDirection: textDirection,
      textScaler: textScaler,
      locale: locale,
    );
    if (balanced != null) return _BalancedFit(balanced, scale);
  }

  return _BalancedFit(text, _minimumFontScalePercent / 100, wrap: true);
}

String? _balanceForWidth(
  String text, {
  required double maxWidth,
  required int maxLines,
  required TextStyle style,
  required TextDirection textDirection,
  required TextScaler textScaler,
  required Locale? locale,
}) {
  if (maxLines == 1 || text.contains('\n')) return text;
  final units = _balanceUnits(text, locale);
  final values = units.values;
  if (values.length < 2) return text;

  String join(int start, [int? end]) =>
      values.sublist(start, end).join(units.separator);

  double measure(String value) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      locale: locale,
      maxLines: 1,
    )..layout();
    return painter.width;
  }

  if (measure(text) <= maxWidth) return text;

  _BalancedCandidate? best;
  final largestLineCount = math.min(maxLines, values.length);
  for (var lineCount = 2; lineCount <= largestLineCount; lineCount++) {
    void visit(
      int start,
      int remaining,
      List<String> lines,
      List<int> unitCounts,
    ) {
      if (remaining == 1) {
        final last = join(start);
        final candidateLines = [...lines, last];
        final candidateUnitCounts = [...unitCounts, values.length - start];
        final widths = candidateLines.map(measure).toList(growable: false);
        if (widths.any((lineWidth) => lineWidth > maxWidth + .5)) return;
        // 네 단위 이상인 문장은 한 단어(중국어는 한 글자)만 별도 줄에
        // 남기지 않습니다.
        if (values.length >= 4 &&
            candidateUnitCounts.any((count) => count == 1)) {
          return;
        }
        if (units.separator.isEmpty &&
            candidateLines.any(_hasInvalidCjkLineBoundary)) {
          return;
        }
        final visibleLengths = candidateLines
            .map(_visibleCharacterCount)
            .toList(growable: false);
        if (visibleLengths.any((length) => length <= 2)) return;
        final averageWords = values.length / candidateLines.length;
        final wordImbalance = candidateUnitCounts.fold<double>(
          0,
          (score, count) => score + math.pow(count - averageWords, 2),
        );
        final average = widths.reduce((a, b) => a + b) / widths.length;
        final raggedness = widths.fold<double>(
          0,
          (score, lineWidth) => score + math.pow(lineWidth - average, 2),
        );
        final candidate = _BalancedCandidate(
          candidateLines,
          wordImbalance: wordImbalance,
          raggedness: raggedness,
        );
        if (best == null || candidate.isBetterThan(best!)) best = candidate;
        return;
      }
      final lastCut = values.length - remaining + 1;
      for (var cut = start + 1; cut <= lastCut; cut++) {
        final line = join(start, cut);
        if (measure(line) > maxWidth + .5) break;
        visit(
          cut,
          remaining - 1,
          [...lines, line],
          [...unitCounts, cut - start],
        );
      }
    }

    visit(0, lineCount, const [], const []);
    if (best != null) return best!.lines.join('\n');
  }
  return null;
}

_BalanceUnits _balanceUnits(String text, Locale? locale) {
  final spaced = text.trim().split(RegExp(r'\s+'));
  if (spaced.length >= 2) return _BalanceUnits(spaced, ' ');
  if (locale?.languageCode == 'zh') {
    return _BalanceUnits(text.trim().characters.toList(), '');
  }
  return _BalanceUnits([text], ' ');
}

bool _hasInvalidCjkLineBoundary(String line) {
  const closing = '，。！？、：；）】》”’';
  const opening = '（【《“‘';
  return closing.contains(line.characters.first) ||
      opening.contains(line.characters.last);
}

int _visibleCharacterCount(String text) =>
    text.replaceAll(RegExp(r'[\s\p{P}\p{S}]', unicode: true), '').runes.length;

class _BalancedCandidate {
  const _BalancedCandidate(
    this.lines, {
    required this.wordImbalance,
    required this.raggedness,
  });

  final List<String> lines;
  final double wordImbalance;
  final double raggedness;

  bool isBetterThan(_BalancedCandidate other) {
    if (wordImbalance != other.wordImbalance) {
      return wordImbalance < other.wordImbalance;
    }
    return raggedness < other.raggedness;
  }
}

class _BalanceUnits {
  const _BalanceUnits(this.values, this.separator);

  final List<String> values;
  final String separator;
}

class _BalancedFit {
  const _BalancedFit(this.text, this.scale, {this.wrap = false});

  final String text;
  final double scale;

  /// 줄을 정하지 못해 그리면서 나눠야 하는 글인지입니다.
  final bool wrap;
}

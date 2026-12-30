/// 한글 낱말이 받침으로 끝나는지입니다. 한글이 아니면 받침이 없는 것으로 봅니다.
bool hasFinalConsonant(String word) {
  if (word.isEmpty) return false;
  final code = word.runes.last - 0xAC00;
  return code >= 0 && code < 11172 && code % 28 != 0;
}

/// 낱말 뒤에 알맞은 조사를 붙입니다. 예: `josa('지우', '은', '는')` → 지우는
String josa(String word, String withFinal, String withoutFinal) =>
    '$word${hasFinalConsonant(word) ? withFinal : withoutFinal}';

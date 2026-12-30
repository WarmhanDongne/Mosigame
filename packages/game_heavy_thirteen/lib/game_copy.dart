import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/localization/korean_josa.dart';

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

/// 무거운 13에서만 쓰는 문구입니다.
abstract final class HeavyCopy {
  static String get title => _t('무거운 13', 'Heavy Thirteen', '沉重十三', '沉重十三');

  static String porter(Porter porter) => switch (porter) {
    Porter.crab => _t('게', 'Crab', '螃蟹', '螃蟹'),
    Porter.turtle => _t('거북', 'Turtle', '乌龟', '烏龜'),
    Porter.whale => _t('고래', 'Whale', '鲸鱼', '鯨魚'),
  };

  static String chip(HeavyChip chip) => switch (chip) {
    HeavyChip.red => _t('빨강', 'Red', '红', '紅'),
    HeavyChip.green => _t('초록', 'Green', '绿', '綠'),
    HeavyChip.blue => _t('파랑', 'Blue', '蓝', '藍'),
    HeavyChip.rainbow => _t('무지개', 'Rainbow', '彩虹', '彩虹'),
  };

  // ---------------------------------------------------------------- 태블릿
  static String hello(Porter porter) {
    final color = chip(HeavyChip.values[porter.index]);
    final name = HeavyCopy.porter(porter);
    return _t(
      '$color 짐꾼, $name',
      '$name, the $color porter',
      '$color色搬运工$name',
      '$color色搬運工$name',
    );
  }

  static String round(int round) =>
      _t('$round라운드', 'Round $round', '第$round轮', '第$round輪');
  static String get opened => _t('선택 공개', 'Reveal!', '公开选择', '公開選擇');
  static String get heavyFirst =>
      _t('무거운 돌 먼저', 'Heaviest first', '重石头先放', '重石頭先放');
  static String turnOf(String name) =>
      _t('$name 차례', "$name's turn", '轮到$name', '輪到$name');
  static String passedBy(String name) =>
      _t('$name, 패스', '$name passes', '$name跳过', '$name跳過');
  static String get pass => _t('패스', 'Pass', '跳过', '跳過');
  static String sunk(Porter porter) {
    final name = HeavyCopy.porter(porter);
    return _t('$name 침몰!', '$name sinks!', '$name沉没！', '$name沉沒！');
  }

  static String penaltyFor(String name, int count) => _t(
    '$name, 벌점 $count',
    '$name takes $count',
    '$name，罚$count分',
    '$name，罰$count分',
  );
  static String get victory => _t('승리!', 'Victory!', '胜利！', '勝利！');
  static String get gameOver => _t('게임 끝', 'Game over', '游戏结束', '遊戲結束');
  static String get skip => _t('건너뛰기', 'Skip', '跳过', '跳過');

  // ---------------------------------------------------------------- 휴대폰
  static String iAm(String name) =>
      _t('나는 ${josa(name, '이에요', '예요')}', "I'm $name", '我是$name', '我是$name');
  static String get sinksAt13 => _t(
    '합이 13이 되면 가라앉아요',
    'A load of 13 sinks the porter',
    '总和到13就会沉没',
    '總和到13就會沉沒',
  );
  static String roundOf(int round) => _t(
    '$round / ${HeavyRules.rounds} 라운드',
    'Round $round / ${HeavyRules.rounds}',
    '第$round / ${HeavyRules.rounds}轮',
    '第$round / ${HeavyRules.rounds}輪',
  );
  static String get myPenalty => _t('내 벌점', 'My penalty', '我的罚分', '我的罰分');
  static String stones(int count) =>
      _t('돌 $count개', '$count stones', '$count块', '$count塊');
  static String sum(int sum) => _t('합 $sum', 'total $sum', '总和$sum', '總和$sum');
  static String get pickTitle => _t(
    '돌 하나, 칩 하나를 골라요',
    'Pick one stone and one chip',
    '选一块石头和一个筹码',
    '選一塊石頭和一個籌碼',
  );
  static String get rainbowHint => _t(
    '무지개는 가장 먼저, 아무 데나 놓아요',
    'Rainbow goes first, on any porter',
    '彩虹最先放，放哪都行',
    '彩虹最先放，放哪都行',
  );
  static String get heavyHint =>
      _t('무거운 돌일수록 먼저 놓아요', 'Heavier stones go first', '石头越重越先放', '石頭越重越先放');

  /// 지금 놓으면 어떻게 되는지입니다. [stones]는 이미 쌓인 돌 수입니다.
  static String after(int sum, int stones) => sum >= HeavyRules.limit
      ? _t(
          '놓으면 합 $sum, 가라앉아요! 벌점 $stones',
          'Total $sum sinks it! Penalty $stones',
          '放下后$sum，会沉没！罚$stones分',
          '放下後$sum，會沉沒！罰$stones分',
        )
      : _t(
          '놓으면 합 $sum, 버텨요',
          'Total $sum, still afloat',
          '放下后$sum，撑得住',
          '放下後$sum，撐得住',
        );
  static String now(String text) =>
      _t('지금 $text', 'Now: $text', '现在$text', '現在$text');
  static String on(Porter porter, String text) {
    final name = HeavyCopy.porter(porter);
    return _t('$name에 $text', '$name: $text', '$name：$text', '$name：$text');
  }

  static String get choose =>
      _t('돌과 칩을 골라 주세요', 'Pick a stone and a chip', '请选择石头和筹码', '請選擇石頭和籌碼');
  static String submit(HeavyPick pick) {
    final color = chip(pick.chip);
    return _t(
      '$color 칩과 돌 ${pick.stone} 내기',
      'Play stone ${pick.stone} with $color',
      '出$color筹码和石头${pick.stone}',
      '出$color籌碼和石頭${pick.stone}',
    );
  }

  static String get picked => _t('골랐어요', 'Locked in', '选好了', '選好了');
  static String waiting(int done, int all) => _t(
    '다른 사람을 기다려요 $done / $all',
    'Waiting for others $done / $all',
    '等待其他人 $done / $all',
    '等待其他人 $done / $all',
  );
  static String get allOpen => _t('모두 공개!', 'All revealed!', '全部公开！', '全部公開！');
  static String myOrder(int order) =>
      _t('나는 $order번째예요', "I'm number $order", '我是第$order个', '我是第$order個');
  static String get orderHint => _t(
    '무지개 칩이 먼저, 그다음 무거운 돌부터예요',
    'Rainbow chips first, then heavy stones',
    '彩虹筹码先放，然后从重石头开始',
    '彩虹籌碼先放，然後從重石頭開始',
  );
  static String get watchTablet =>
      _t('태블릿을 봐 주세요', 'Look at the tablet', '请看平板', '請看平板');
  static String get myTurn => _t('내 차례예요', "It's my turn", '轮到我了', '輪到我了');
  static String get mustPlace =>
      _t('이제 놓아야 해요', 'Now I must place it', '现在必须放了', '現在必須放了');
  static String get whichPorter =>
      _t('어느 짐꾼에게 놓을까요?', 'Which porter carries it?', '放到谁身上？', '放到誰身上？');
  static String get place => _t('놓기', 'Place', '放下', '放下');
  static String get placeLater =>
      _t('모두 놓은 뒤에 놓아요', 'Place after everyone', '等大家放完再放', '等大家放完再放');
  static String get iPassed => _t('패스했어요', 'I passed', '我跳过了', '我跳過了');
  static String get iPlaced => _t('돌을 놓았어요', 'Stone placed', '石头放好了', '石頭放好了');
  static String get placedThisRound =>
      _t('나는 이번 라운드에 놓았어요', "I'm done this round", '我这轮放完了', '我這輪放完了');
  static String get placeAtTheEnd =>
      _t('나는 맨 뒤에 다시 놓아요', "I'll place at the end", '我最后再放', '我最後再放');
  static String get waitMyTurn =>
      _t('내 차례를 기다려요', 'Waiting for my turn', '等待轮到我', '等待輪到我');
  static String get iSank => _t('가라앉았어요!', 'It sank!', '沉没了！', '沉沒了！');
  static String sankBy(String name) =>
      _t('$name, 가라앉혔어요', '$name sank it', '$name弄沉了', '$name弄沉了');
  static String takes(int count) => _t(
    '있던 돌 $count개가 벌점이 돼요',
    'Its $count stones become penalties',
    '原有的$count块石头变成罚分',
    '原有的$count塊石頭變成罰分',
  );
  static String get iWon => _t('이겼어요!', 'I won!', '我赢了！', '我贏了！');
  static String rankOf(int rank) =>
      _t('$rank등이에요', 'Finished #$rank', '第$rank名', '第$rank名');
  static String get fewest =>
      _t('벌점이 가장 적어요', 'Fewest penalties', '罚分最少', '罰分最少');
  static String penalty(int count) =>
      _t('벌점 $count', '$count pts', '罚$count分', '罰$count分');
  static String get used => _t('이미 썼어요', 'used', '已用', '已用');
  static String get left => _t('나갔어요', 'Left', '已离开', '已離開');
}

import 'package:game_kit/localization/korean_josa.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/view.dart';

/// 윷놀이·전략 윷놀이 화면 문구입니다. 네 언어를 함께 둡니다.
abstract final class HanokCopy {
  // 태블릿 자리
  static String get shaking => yutText('흔드는 중', 'Shaking', '摇动中', '搖動中');
  static String get fallWarning => yutText('낙 주의!', 'Let go!', '快停手！', '快停手！');
  static String rank(int value) => yutText(
    '$value등',
    switch (value) {
      1 => '1st',
      2 => '2nd',
      3 => '3rd',
      _ => '${value}th',
    },
    '第$value名',
    '第$value名',
  );
  static String get left => yutText('나갔어요', 'Left', '已离开', '已離開');

  // 태블릿 큰 글자
  static String get fall => yutText('낙!', 'Out!', '落！', '落！');
  static String get fallNote =>
      yutText('차례가 넘어가요', 'Turn passes', '轮到下一位', '輪到下一位');
  static String get captured => yutText('잡았다!', 'Caught!', '吃掉了！', '吃掉了！');
  static String get again => yutText('한 번 더!', 'One more!', '再来一次！', '再來一次！');
  static String ranked(String name, int rank) => yutText(
    '$name님 $rank등!',
    '$name ${HanokCopy.rank(rank)}!',
    '$name 第$rank名！',
    '$name 第$rank名！',
  );
  static String turnOf(String name) =>
      yutText('$name 차례', "$name's turn", '$name的回合', '$name的回合');
  static String get skip => yutText('건너뛰기', 'Skip', '跳过', '跳過');

  static String get paused => yutText(
    '참가자 기기 연결을 확인하고 있어요. 잠시 기다려 주세요.',
    'Waiting for player devices to reconnect.',
    '正在确认玩家设备连接，请稍候。',
    '正在確認玩家裝置連線，請稍候。',
  );

  // 결과
  static String get gameOver =>
      yutText('경기가 끝났어요', 'Game over', '游戏结束', '遊戲結束');
  static String get victory => yutText('승리!', 'Victory!', '胜利！', '勝利！');
  static String get playAgain => yutText('다시 하기', 'Play again', '再来一局', '再來一局');
  static String get toLobby =>
      yutText('로비로 나가기', 'Back to lobby', '返回大厅', '返回大廳');

  // 휴대폰
  static String get myTurn => yutText('내 차례예요', 'Your turn', '轮到你了', '輪到你了');
  static String get throwAgain =>
      yutText('한 번 더 던져요!', 'Throw again!', '再掷一次！', '再擲一次！');
  static String get throwGuide => yutText(
    '흔들다가 멈추면 던져져요. 3초 넘게 흔들면 낙이에요',
    'Shake, then stop to throw. Past 3 seconds it is out',
    '摇动后停下就会掷出。超过3秒算落',
    '搖動後停下就會擲出。超過3秒算落',
  );
  static String get shakeOrPress =>
      yutText('흔들거나, 눌러서 던지기', 'Shake, or hold to throw', '摇动或长按来掷', '搖動或長按來擲');
  static String get releaseToThrow =>
      yutText('손을 떼면 던져져요', 'Let go to throw', '松手就会掷出', '鬆手就會擲出');
  static String get nowShaking => yutText('흔드는 중', 'Shaking', '摇动中', '搖動中');
  static String get stopInTime =>
      yutText('3초 안에 멈춰 주세요', 'Stop within 3 seconds', '请在3秒内停下', '請在3秒內停下');
  static String get throwNow =>
      yutText('지금 던지세요!', 'Throw now!', '现在掷出！', '現在擲出！');
  static String get fallSoon =>
      yutText('계속 흔들면 낙이에요', 'Keep shaking and it is out', '继续摇就算落', '繼續搖就算落');
  static String get noShake => yutText(
    '흔들기를 쓸 수 없어요. 버튼을 눌러 주세요',
    'Shaking is unavailable. Use the button',
    '无法检测摇动，请使用按钮',
    '無法偵測搖動，請使用按鈕',
  );
  static String get throwButton => yutText('던지기', 'Throw', '掷出', '擲出');
  static String get watchTablet =>
      yutText('태블릿을\n봐 주세요!', 'Watch\nthe tablet!', '请看\n平板！', '請看\n平板！');
  static String get outPieces => yutText('나온 말', 'Home', '到家', '到家');
  static String iAm(String name) => yutText(
    '나는 ${josa(name, '이에요', '예요')}',
    "I'm $name",
    '我是$name',
    '我是$name',
  );

  static String withMate(String name) =>
      yutText('$name님과 한 팀이에요', 'Teamed up with $name', '和$name一队', '和$name一隊');
  static String get ourTeam => yutText('우리 팀', 'Our team', '我们队', '我們隊');
  static String get theirTeam => yutText('상대 팀', 'Their team', '对方', '對方');
  static String steps(int count) => count < 0
      ? yutText('한 칸 뒤로', 'One step back', '后退一格', '後退一格')
      : yutText(
          '$count칸 앞으로',
          '$count steps forward',
          '前进$count格',
          '前進$count格',
        );

  static String get frontSide => yutText('앞면', 'Front', '正面', '正面');
  static String get backSide => yutText('뒷면', 'Back', '反面', '反面');
  static String chosen(int count, int total) => yutText(
    '골랐어요 · $total명 중 $count명',
    'Chosen · $count of $total',
    '已选择 · $total人中$count人',
    '已選擇 · $total人中$count人',
  );

  static String get whichPiece =>
      yutText('어느 말로 갈까요?', 'Which piece?', '走哪枚棋子？', '走哪枚棋子？');
  static String get useWhich => yutText(
    '쓸 윷과 움직일 말을 골라요',
    'Pick a throw and a piece',
    '选择结果和棋子',
    '選擇結果和棋子',
  );
  static String get newPiece => yutText('새 말', 'New piece', '新棋子', '新棋子');
  static String get boardPiece =>
      yutText('판 위의 말', 'On the board', '棋盘上的棋子', '棋盤上的棋子');
  static String get movePiece => yutText('옮기기', 'Move', '移动', '移動');
  static String carried(int count) => yutText(
    '업은 말 $count개',
    '$count stacked pieces',
    '叠起的$count枚棋子',
    '疊起的$count枚棋子',
  );
  static String get goHome => yutText('나가기', 'Home', '到家', '到家');
  static String get capture => yutText('잡기', 'Catch', '吃子', '吃子');
  static String get stack => yutText('업기', 'Stack', '叠子', '疊子');
  static String fate(YutFate fate) => switch (fate) {
    YutFate.heaven => yutText(
      '천국이에요!\n하늘로 올라가요',
      'Heaven!\nStraight home',
      '是天堂！\n直接到家',
      '是天堂！\n直接到家',
    ),
    YutFate.hell => yutText(
      '지옥이에요!\n처음으로 돌아가요',
      'Hell!\nBack to the start',
      '是地狱！\n回到起点',
      '是地獄！\n回到起點',
    ),
  };
  static String get noPiece => yutText(
    '이 윷으로 움직일 말이 없어요',
    'No piece can use this throw',
    '没有棋子可用此结果',
    '沒有棋子可用此結果',
  );

  static String throwing(String name) => yutText(
    '$name님이\n윷을 던져요',
    '$name\nis throwing',
    '$name\n正在掷柶',
    '$name\n正在擲柶',
  );
  static String moving(String name) => yutText(
    '$name님이\n말을 고르고 있어요',
    '$name\nis picking a piece',
    '$name\n正在选棋子',
    '$name\n正在選棋子',
  );
  static String finishedAt(int rank) => yutText(
    '$rank등으로 들어왔어요!',
    'You came in ${HanokCopy.rank(rank)}!',
    '你获得第$rank名！',
    '你獲得第$rank名！',
  );
  static String get watchOthers => yutText(
    '남은 경기를 함께 지켜봐요',
    'Watch the rest of the game',
    '一起看完剩下的比赛',
    '一起看完剩下的比賽',
  );
  static String get weWon =>
      yutText('우리 팀이\n이겼어요!', 'Our team\nwon!', '我们队\n赢了！', '我們隊\n贏了！');
  static String get weLost => yutText(
    '아쉬워요!\n다음엔 꼭 이겨요',
    'So close!\nNext time',
    '真可惜！\n下次一定赢',
    '真可惜！\n下次一定贏',
  );
  static String get waitTablet => yutText(
    '태블릿에서 다시 시작할 수 있어요',
    'Start again on the tablet',
    '可在平板上重新开始',
    '可在平板上重新開始',
  );
}

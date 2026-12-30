import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/localization/korean_josa.dart';
import 'package:game_mafia/shared/models/game_state.dart';

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

/// 마피아에서만 쓰는 문구입니다.
abstract final class MafiaCopy {
  static String get title => _t('마피아', 'Mafia', '黑手党', '黑手黨');

  static String role(MafiaRole role) => switch (role) {
    MafiaRole.mafia => _t('마피아', 'Mafia', '黑手党', '黑手黨'),
    MafiaRole.police => _t('경찰', 'Police', '警察', '警察'),
    MafiaRole.doctor => _t('의사', 'Doctor', '医生', '醫生'),
    MafiaRole.citizen => _t('시민', 'Citizen', '市民', '市民'),
  };

  static String _nth(int n) =>
      const ['첫', '두', '세', '네', '다섯', '여섯', '일곱'].elementAtOrNull(n - 1) ??
      '$n';

  // ---------------------------------------------------------------- 태블릿
  static String get checkRole => _t(
    '휴대폰에서 내 역할을 확인하세요',
    'Check your role on your phone',
    '请在手机上查看你的身份',
    '請在手機上查看你的身分',
  );
  static String night(int round) =>
      _t('${_nth(round)} 번째 밤', 'Night $round', '第$round夜', '第$round夜');
  static String get morning => _t('아침이 밝았어요', 'Morning has come', '天亮了', '天亮了');
  static String get allSafe =>
      _t('모두 무사해요', 'Everyone is safe', '大家都平安', '大家都平安');
  static String out(String name) =>
      _t('$name, 탈락', '$name is out', '$name出局', '$name出局');
  static String get meeting => _t('회의 시간', 'Discussion', '讨论时间', '討論時間');
  static String get voting => _t('투표 시간', 'Time to vote', '投票时间', '投票時間');
  static String get counting => _t('투표 결과', 'Vote results', '投票结果', '投票結果');
  static String get tie =>
      _t('동점이라 아무도 나가지 않아요', "It's a tie. Nobody leaves", '平票，无人出局', '平票，無人出局');
  static String get noVotes => _t(
    '표가 없어 아무도 나가지 않아요',
    'No votes. Nobody leaves',
    '无人投票，无人出局',
    '無人投票，無人出局',
  );
  static String mostVotes(String name) =>
      _t('$name, 최다 득표', '$name has the most votes', '$name得票最多', '$name得票最多');
  static String wasRole(String name, MafiaRole role) {
    final title = MafiaCopy.role(role);
    return role.isMafia
        ? _t('$name, 마피아였어요!', '$name was Mafia!', '$name是黑手党！', '$name是黑手黨！')
        : _t(
            '$name, ${josa(title, '이었어요', '였어요')}',
            '$name was a $title',
            '$name是$title',
            '$name是$title',
          );
  }

  static String get revealing =>
      _t('신분을 공개해요', 'Roles revealed', '公开身份', '公開身分');
  static String votes(int count) =>
      _t('$count표', '$count', '$count票', '$count票');
  static String get done => _t('완료', 'Done', '完成', '完成');
  static String sideWins({required bool mafia}) => mafia
      ? _t('마피아 승리!', 'Mafia wins!', '黑手党胜利！', '黑手黨勝利！')
      : _t('시민 승리!', 'Citizens win!', '市民胜利！', '市民勝利！');
  static String get gameOver => _t('게임 끝', 'Game over', '游戏结束', '遊戲結束');
  static String get cannotContinue => _t(
    '남은 사람으로는 이어 갈 수 없어요',
    'Not enough players to continue',
    '剩余人数无法继续',
    '剩餘人數無法繼續',
  );

  // ---------------------------------------------------------------- 신분
  static String act(MafiaRole role, {bool withMates = false}) => switch (role) {
    MafiaRole.mafia =>
      withMates
          ? _t(
              '밤마다 의견을 모아 한 사람을 노려요',
              'Agree on one target every night',
              '每晚商量好一个目标',
              '每晚商量好一個目標',
            )
          : _t(
              '밤마다 한 사람을 탈락시켜요',
              'Take out one person every night',
              '每晚淘汰一人',
              '每晚淘汰一人',
            ),
    MafiaRole.police => _t(
      '밤마다 한 사람의 정체를 알아내요',
      'Uncover one person every night',
      '每晚查验一人身份',
      '每晚查驗一人身分',
    ),
    MafiaRole.doctor => _t(
      '밤마다 한 사람을 지켜 줘요',
      'Protect one person every night',
      '每晚保护一人',
      '每晚保護一人',
    ),
    MafiaRole.citizen => _t(
      '이야기를 듣고 마피아를 찾아요',
      'Listen and find the Mafia',
      '听大家说话找出黑手党',
      '聽大家說話找出黑手黨',
    ),
  };
  static String goal(MafiaRole role) => role.isMafia
      ? _t(
          '시민과 수가 같아지면 이겨요',
          'Win when you equal the citizens',
          '人数与市民相同即获胜',
          '人數與市民相同即獲勝',
        )
      : _t(
          '마피아를 모두 찾으면 이겨요',
          'Win by finding every Mafia',
          '找出所有黑手党即获胜',
          '找出所有黑手黨即獲勝',
        );
  static String mates(List<String> names) {
    final all = names.join(', ');
    return _t('같은 편은 $all', 'On your side: $all', '同伴是$all', '同伴是$all');
  }

  static String get confirm => _t('확인했어요', 'Got it', '知道了', '知道了');
  static String waitingFor(int ready, int all) => _t(
    '다른 사람을 기다려요 $ready / $all',
    'Waiting $ready / $all',
    '等待其他人 $ready / $all',
    '等待其他人 $ready / $all',
  );
  static String get team => _t('수사 1팀', 'Unit 1', '侦查一队', '偵查一隊');
  static String get showRole => _t('내 신분 보기', 'My role', '查看身份', '查看身分');
  static String get tapToClose =>
      _t('화면을 누르면 닫혀요', 'Tap to close', '点击屏幕关闭', '點擊螢幕關閉');

  // ---------------------------------------------------------------- 밤
  static String ask(MafiaRole role) => switch (role) {
    MafiaRole.police => _t('누구를 조사할까요?', 'Who to investigate?', '调查谁？', '調查誰？'),
    MafiaRole.doctor => _t('누구를 지켜 줄까요?', 'Who to protect?', '保护谁？', '保護誰？'),
    _ => _t('누구를 노릴까요?', 'Who is the target?', '目标是谁？', '目標是誰？'),
  };
  static String get me => _t('나', 'Me', '我', '我');

  /// 정한 뒤의 제목입니다. [name]은 고른 사람이고 나이면 '나'입니다.
  static String aimed(MafiaRole role, String name) => switch (role) {
    MafiaRole.police => _t('조사하고 있어요', 'Investigating…', '正在调查', '正在調查'),
    MafiaRole.doctor => _t(
      '${josa(name, '을', '를')} 지켜요',
      'Protecting $name',
      '保护$name',
      '保護$name',
    ),
    _ => _t(
      '${josa(name, '을', '를')} 노려요',
      'Targeting $name',
      '目标是$name',
      '目標是$name',
    ),
  };
  static String found(String name, {required bool mafia}) => mafia
      ? _t(
          '${josa(name, '은', '는')} 마피아예요!',
          '$name is Mafia!',
          '$name是黑手党！',
          '$name是黑手黨！',
        )
      : _t(
          '${josa(name, '은', '는')} 마피아가 아니에요',
          '$name is not Mafia',
          '$name不是黑手党',
          '$name不是黑手黨',
        );
  static String get clean => _t('이상 없음', 'Clear', '无异常', '無異常');
  static String get chooseOne =>
      _t('한 사람을 골라 주세요', 'Pick one person', '请选择一人', '請選擇一人');
  static String get decided => _t('정했어요', 'Decided', '决定了', '決定了');
  static String get waitMate =>
      _t('동료의 의견을 기다려요', 'Waiting for your partner', '等待同伴的意见', '等待同伴的意見');
  static String confirmTarget(MafiaRole role, String name, {bool duo = false}) {
    final object = josa(name, '을', '를');
    return switch (role) {
      MafiaRole.police => _t(
        '$name 조사하기',
        'Investigate $name',
        '调查$name',
        '調查$name',
      ),
      MafiaRole.doctor => _t(
        '$object 지키기',
        'Protect $name',
        '保护$name',
        '保護$name',
      ),
      _ =>
        duo
            ? _t(
                '$object 함께 노리기',
                'Target $name together',
                '一起瞄准$name',
                '一起瞄準$name',
              )
            : _t('$object 노리기', 'Target $name', '瞄准$name', '瞄準$name'),
    };
  }

  static String get agreed => _t(
    '의견이 같아요. 함께 노릴 수 있어요',
    'You agree. Ready to strike',
    '意见一致，可以行动了',
    '意見一致，可以行動了',
  );
  static String mustAgree(List<String> names) {
    final all = names.join(', ');
    return _t(
      '${josa(all, '과', '와')} 같은 사람을 골라야 해요',
      'Pick the same person as $all',
      '必须和$all选同一个人',
      '必須和$all選同一個人',
    );
  }

  // ---------------------------------------------------------------- 덮개
  static String get nightFell =>
      _t('밤이 되었어요', 'Night has fallen', '天黑了', '天黑了');
  static String get coverScreen => _t(
    '옆 사람이 못 보게 화면을 가려 주세요',
    'Hide your screen from others',
    '请遮住屏幕别让旁边的人看到',
    '請遮住螢幕別讓旁邊的人看到',
  );
  static String get choosing =>
      _t('모두 고르는 중이에요', 'Everyone is choosing', '大家正在选择', '大家正在選擇');
  static String get waitMorning =>
      _t('아침이 올 때까지 기다려요', 'Wait until morning', '等待天亮', '等待天亮');
  static String get nightNow => _t('밤이에요', "It's night", '现在是夜晚', '現在是夜晚');
  static String get justWatch =>
      _t('이제 편하게 지켜봐요', 'Sit back and watch', '放松观看吧', '放鬆觀看吧');

  // ---------------------------------------------------------------- 퀴즈
  static String get quiz => _t('잡학 퀴즈', 'Trivia', '冷知识', '冷知識');
  static String get quizScore => _t('맞힌 문제', 'Correct', '答对', '答對');
  static String best(int count) =>
      _t('최고 $count', 'Best $count', '最高 $count', '最高 $count');

  // ---------------------------------------------------------------- 아침
  static String get newspaper => _t('모시 일보', 'Mosi Daily', '莫西日报', '莫西日報');
  static String day(int round) => _t(
    '${const ['첫', '둘', '셋', '넷', '다섯', '여섯', '일곱'].elementAtOrNull(round - 1) ?? round}째 날 아침',
    'Morning of day $round',
    '第$round天早晨',
    '第$round天早晨',
  );
  static String get extra => _t('호외', 'EXTRA', '号外', '號外');
  static String get paperComing =>
      _t('신문이 도착하고 있어요', 'The newspaper is on its way', '报纸正在送来', '報紙正在送來');
  static String get morningCard => _t('아침', 'Morning', '早晨', '早晨');
  static String get outStamp => _t('탈락', 'OUT', '出局', '出局');
  static String get iDied =>
      _t('밤사이 탈락했어요', 'I was taken out', '我昨晚出局了', '我昨晚出局了');
  static String get secretForever =>
      _t('역할은 끝까지 비밀이에요', 'Your role stays secret', '身份保密到最后', '身分保密到最後');
  static String get killedAtNight => _t(
    '밤사이 마피아에게 당했어요',
    'Taken by the Mafia overnight',
    '昨晚被黑手党淘汰',
    '昨晚被黑手黨淘汰',
  );
  static String get noAgreement => _t(
    '마피아가 한 사람을 정하지 못했어요',
    'The Mafia could not agree',
    '黑手党没能选定目标',
    '黑手黨沒能選定目標',
  );
  static String get iSaved =>
      _t('내가 지켜 냈어요!', 'I saved them!', '我保护成功了！', '我保護成功了！');
  static String get doctorSaved =>
      _t('의사가 한 사람을 살렸어요', 'The doctor saved someone', '医生救了一个人', '醫生救了一個人');

  // ---------------------------------------------------------------- 낮
  static String get whoIsIt =>
      _t('누가 마피아일까요?', 'Who is the Mafia?', '谁是黑手党？', '誰是黑手黨？');
  static String get memoHint => _t(
    '카드를 누르면 의심, 믿음 표시를 남겨요',
    'Tap a card to mark doubt or trust',
    '点击卡片标记怀疑或信任',
    '點擊卡片標記懷疑或信任',
  );
  static String get deadHint => _t(
    '탈락한 사람은 말하지 않아요',
    'Those who are out stay silent',
    '出局的人不能说话',
    '出局的人不能說話',
  );
  static String voteNow(int ready, int need) => ready == 0
      ? _t('바로 투표하기', 'Vote now', '立即投票', '立即投票')
      : _t(
          '바로 투표하기 $ready / $need',
          'Vote now $ready / $need',
          '立即投票 $ready / $need',
          '立即投票 $ready / $need',
        );
  static String get voteAsked =>
      _t('투표를 기다려요', 'Waiting to vote', '等待投票', '等待投票');
  static String get whoLooksMafia =>
      _t('누가 마피아 같아요?', 'Who looks like Mafia?', '你觉得谁是黑手党？', '你覺得誰是黑手黨？');
  static String get mostVotesLeave => _t(
    '가장 많은 표를 받은 사람이 나가요',
    'The most voted person leaves',
    '得票最多的人出局',
    '得票最多的人出局',
  );
  static String voteFor(String name) =>
      _t('$name에게 투표', 'Vote for $name', '投给$name', '投給$name');
  static String get abstain => _t('기권하기', 'Abstain', '弃权', '棄權');
  static String get voted => _t('투표했어요', 'Voted', '已投票', '已投票');
  static String get votingNow =>
      _t('투표하고 있어요', 'Voting in progress', '正在投票', '正在投票');
  static String get openVotes =>
      _t('투표를 공개해요', 'Revealing votes', '公开投票', '公開投票');
  static String get watchTablet =>
      _t('태블릿을 봐 주세요', 'Look at the tablet', '请看平板', '請看平板');
  static String get openRole =>
      _t('정체를 밝혀요', 'Revealing the role', '揭晓身份', '揭曉身分');
  static String get nobodyLeaves =>
      _t('아무도 나가지 않아요', 'Nobody leaves', '无人出局', '無人出局');
  static String get sameVotes =>
      _t('표가 똑같이 나왔어요', 'The votes were tied', '票数相同', '票數相同');
  static String get noVotesShort =>
      _t('아무도 표를 받지 않았어요', 'Nobody received a vote', '没有人得票', '沒有人得票');
  static String get iLeave => _t('내가 나가요', 'I have to leave', '我出局了', '我出局了');
  static String isRole(String name, MafiaRole role) {
    final title = MafiaCopy.role(role);
    return _t(
      '${josa(name, '은', '는')} $title',
      '$name: $title',
      '$name是$title',
      '$name是$title',
    );
  }

  static String get caught =>
      _t('마피아를 찾았어요!', 'We found the Mafia!', '找到黑手党了！', '找到黑手黨了！');
  static String get notMafia =>
      _t('마피아가 아니었어요', 'Not the Mafia', '不是黑手党', '不是黑手黨');

  // ---------------------------------------------------------------- 끝
  static String get opening => _t('신분 공개', 'Roles', '公开身份', '公開身分');
  static String get iWon => _t('이겼어요!', 'I won!', '我赢了！', '我贏了！');
  static String get iLost => _t('졌어요', 'I lost', '我输了', '我輸了');
  static String side({required bool mafia}) => mafia
      ? _t('마피아 팀', 'Mafia', '黑手党阵营', '黑手黨陣營')
      : _t('시민 팀', 'Citizens', '市民阵营', '市民陣營');
  static String result({required bool won}) =>
      won ? _t('승리', 'WIN', '胜利', '勝利') : _t('패배', 'LOSE', '失败', '失敗');
}

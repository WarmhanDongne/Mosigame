import 'dart:ui';

/// 게임 패키지가 앱의 표시 언어를 공유하기 위한 작은 locale bridge입니다.
///
/// 게임 패키지는 앱 루트의 생성된 ARB 클래스를 의존할 수 없으므로 앱 셸이 현재
/// locale을 설정하고, 각 게임의 copy 클래스가 [select]로 문구를 고릅니다.
abstract final class GameLocale {
  static Locale current = const Locale('ko');

  static bool get isKorean => current.languageCode == 'ko';
  static bool get isEnglish => current.languageCode == 'en';

  static bool get isTraditionalChinese {
    if (current.languageCode != 'zh') return false;
    final script = current.scriptCode?.toLowerCase();
    final country = current.countryCode?.toUpperCase();
    return script == 'hant' ||
        country == 'TW' ||
        country == 'HK' ||
        country == 'MO';
  }

  static String select({
    required String ko,
    required String en,
    required String zhHans,
    required String zhHant,
  }) => selectFor(current, ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

  static String selectFor(
    Locale locale, {
    required String ko,
    required String en,
    required String zhHans,
    required String zhHant,
  }) {
    if (locale.languageCode == 'ko') return ko;
    if (locale.languageCode == 'en') return en;
    if (locale.languageCode == 'zh') {
      final script = locale.scriptCode?.toLowerCase();
      final country = locale.countryCode?.toUpperCase();
      final traditional =
          script == 'hant' ||
          country == 'TW' ||
          country == 'HK' ||
          country == 'MO';
      return traditional ? zhHant : zhHans;
    }
    return en;
  }

  /// 짧은 공용 UI 문구를 현재 locale로 바꿉니다.
  ///
  /// 서버 오류 코드나 게임 상태 값은 이 메서드에 넣지 않고, 화면에 그리는
  /// 마지막 단계에서만 사용합니다. 등록되지 않은 값은 원문을 유지합니다.
  static String localize(String korean) {
    final values = _commonUiCopy[korean];
    if (values == null || isKorean) return korean;
    if (isEnglish) return values.$1;
    return isTraditionalChinese ? values.$3 : values.$2;
  }
}

extension GameLocaleString on String {
  String get localized => GameLocale.localize(this);
}

const _commonUiCopy = <String, (String, String, String)>{
  '뒤로': ('Back', '返回', '返回'),
  '뒤로가기': ('Back', '返回', '返回'),
  '돌아가기': ('Go back', '返回', '返回'),
  '닫기': ('Close', '关闭', '關閉'),
  '확인': ('Confirm', '确认', '確認'),
  '취소': ('Cancel', '取消', '取消'),
  '적용': ('Apply', '应用', '套用'),
  '다음': ('Next', '下一步', '下一步'),
  '이전': ('Previous', '上一步', '上一步'),
  '알겠어요': ('Got it', '知道了', '知道了'),
  '다시 시도': ('Try again', '重试', '重試'),
  '계속하기': ('Continue', '继续', '繼續'),
  '나가기': ('Leave', '离开', '離開'),
  '홈으로': ('Go home', '返回首页', '返回首頁'),
  '다시 연결하는 중': ('Reconnecting', '正在重新连接', '正在重新連線'),
  '자동으로 다시 연결하는 중': ('Reconnecting automatically', '正在自动重连', '正在自動重新連線'),
  '인터넷 연결을 기다리는 중': ('Waiting for internet', '等待网络连接', '等待網路連線'),
  '네트워크 연결 재시도': ('Retry network connection', '重试网络连接', '重試網路連線'),
  '더 놀래요': ('Keep playing', '继续玩', '繼續玩'),
  '나중에': ('Later', '稍后', '稍後'),
  '나': ('Me', '我', '我'),
  '참여자': ('Players', '参与者', '參與者'),
  '아직 참가자가 없습니다.': ('No players yet.', '暂无参与者。', '暫無參與者。'),
  '아직 참여자가 없습니다.': ('No players yet.', '暂无参与者。', '暫無參與者。'),
  '연결 끊김': ('Disconnected', '连接断开', '連線中斷'),
  '그룹 참여하기': ('Join room', '加入房间', '加入房間'),
  '입장하기': ('Enter', '进入', '進入'),
  '입장하는 중…': ('Entering…', '正在进入…', '正在進入…'),
  '수정': ('Done', '完成', '完成'),
  '캐릭터 선택': ('Choose a character', '选择角色', '選擇角色'),
  '랜덤 선택': ('Random', '随机选择', '隨機選擇'),
  '방 코드 입력': ('Enter room code', '输入房间码', '輸入房間碼'),
  '어느 방에 들어갈까요?': ('Which room will you join?', '要加入哪个房间？', '要加入哪個房間？'),
  '태블릿 화면에 보이는 다섯 글자예요': (
    'Enter the five characters shown on the tablet',
    '输入平板上显示的五个字符',
    '輸入平板上顯示的五個字元',
  ),
  '태블릿에 뜬 QR을 네모 안에 비춰 주세요': (
    'Place the tablet QR code inside the frame',
    '将平板上的二维码对准方框',
    '將平板上的 QR Code 對準方框',
  ),
  '또는 방 코드 입력': ('Or enter a room code', '或输入房间码', '或輸入房間碼'),
  'QR 옆 ROOM 아래 글자': (
    'Characters below ROOM next to the QR code',
    '二维码旁 ROOM 下方的字符',
    'QR Code 旁 ROOM 下方的字元',
  ),
  'QR로 찍기': ('Scan QR', '扫描二维码', '掃描 QR Code'),
  '칸을 누르면 키보드가 올라와요': (
    'Tap the boxes to open the keyboard',
    '点击方框打开键盘',
    '點擊方框開啟鍵盤',
  ),
  '입력 완료': ('Done', '输入完成', '輸入完成'),
  '그룹 나가기': ('Leave room', '离开房间', '離開房間'),
  '그룹 나가고 홈으로': ('Leave room and go home', '离开房间并返回首页', '離開房間並返回首頁'),
  '게임과 그룹 나가기': ('Leave game and room', '离开游戏和房间', '離開遊戲和房間'),
  '태블릿 연결 끊김': ('Tablet disconnected', '平板连接断开', '平板連線中斷'),
  '태블릿에 다시 연결하는 중': ('Reconnecting to the tablet', '正在重新连接平板', '正在重新連線平板'),
  '진행 중인 게임': ('Active game', '进行中的游戏', '進行中的遊戲'),
  '참여 중인 그룹': ('Joined room', '已加入的房间', '已加入的房間'),
  '게임 진행 중': ('Game in progress', '游戏进行中', '遊戲進行中'),
  '그룹 참여 중': ('Room joined', '已加入房间', '已加入房間'),
  '진행 중인 게임이 있어요': ('You have an active game', '你有进行中的游戏', '你有進行中的遊戲'),
  '참여 중인 그룹이 있어요': ('You are still in a room', '你仍在一个房间中', '你仍在一個房間中'),
  '그룹으로 돌아가시겠어요?': ('Return to the room?', '要返回房间吗？', '要返回房間嗎？'),
  '게임 다시 참여': ('Rejoin game', '重新加入游戏', '重新加入遊戲'),
  '그룹 다시 참여': ('Rejoin room', '重新加入房间', '重新加入房間'),
  '이렇게 플레이해요': ('How to play', '玩法说明', '玩法說明'),
  '태블릿을 테이블 가운데에': ('Place the tablet in the middle', '将平板放在桌子中央', '將平板放在桌子中央'),
  '태블릿은 가로로 놓아 주세요.': ('Place the tablet horizontally.', '请横放平板。', '請橫放平板。'),
  '휴대폰으로 참여 코드 입력': (
    'Enter the join code on each phone',
    '用手机输入加入码',
    '用手機輸入加入碼',
  ),
  '휴대폰은 각자 손에 들고 있어요.': (
    'Each player keeps their phone.',
    '每位玩家拿着自己的手机。',
    '每位玩家拿著自己的手機。',
  ),
  '태블릿을 둘러싸고 앉기': ('Sit around the tablet', '围坐在平板周围', '圍坐在平板周圍'),
  '자리는 화면에서 끌어 바꿀 수 있어요.': (
    'Drag players on screen to change seats.',
    '可在屏幕上拖动玩家调整座位。',
    '可在畫面上拖曳玩家調整座位。',
  ),
  '함께 보는 화면 + 나만 보는 화면': (
    'Shared screen + private screen',
    '共享画面 + 私人画面',
    '共享畫面 + 私人畫面',
  ),
  '휴대폰 화면은 옆 사람에게 보이지 않게!': (
    'Keep your phone hidden from nearby players!',
    '不要让旁边的人看到手机画面！',
    '不要讓旁邊的人看到手機畫面！',
  ),
  '게임 파일을 다운로드하지 못했습니다.': (
    'Could not download the game files.',
    '无法下载游戏文件。',
    '無法下載遊戲檔案。',
  ),
  '기존 방을 종료하지 못했어요. 다시 시도해 주세요.': (
    'Could not close the previous room. Try again.',
    '无法关闭之前的房间，请重试。',
    '無法關閉先前的房間，請重試。',
  ),
  '이전 게임을 확인하지 못했어요.': (
    'Could not check the previous game.',
    '无法确认之前的游戏。',
    '無法確認先前的遊戲。',
  ),
  '게임 목록을 불러오지 못했습니다.': (
    'Could not load the game list.',
    '无法加载游戏列表。',
    '無法載入遊戲列表。',
  ),
  '선택한 게임 정보를 찾을 수 없습니다.': (
    'Could not find the selected game.',
    '找不到所选游戏。',
    '找不到所選遊戲。',
  ),
  '선택한 게임 정보를 불러오지 못했습니다.': (
    'Could not load the selected game details.',
    '无法加载所选游戏信息。',
    '無法載入所選遊戲資訊。',
  ),
  '게임 정보를 확인할 수 없습니다.': (
    'Could not verify the game information.',
    '无法确认游戏信息。',
    '無法確認遊戲資訊。',
  ),
  '방 정보를 확인할 수 없습니다.': (
    'Could not verify the room information.',
    '无法确认房间信息。',
    '無法確認房間資訊。',
  ),
  '방 연결을 확인하지 못했습니다. 다시 시도해주세요.': (
    'Could not verify the room connection. Try again.',
    '无法确认房间连接，请重试。',
    '無法確認房間連線，請重試。',
  ),
  '방 연결을 확인하지 못했어요. 다시 연결해주세요.': (
    'Could not verify the room connection. Reconnect and try again.',
    '无法确认房间连接，请重新连接后重试。',
    '無法確認房間連線，請重新連線後重試。',
  ),
  '기존 방 연결을 확인하지 못했습니다. 다시 시도하거나 기존 방을 종료해주세요.': (
    'Could not verify the previous room connection. Try again or close the previous room.',
    '无法确认之前房间的连接。请重试或关闭之前的房间。',
    '無法確認先前房間的連線。請重試或關閉先前的房間。',
  ),
  '연결 복구 결과를 확인하지 못했습니다. 다시 시도해주세요.': (
    'Could not confirm the reconnection result. Try again.',
    '无法确认重新连接结果，请重试。',
    '無法確認重新連線結果，請重試。',
  ),
  '플레이어를 내보내지 못했습니다.': ('Could not remove the player.', '无法移除该玩家。', '無法移除該玩家。'),
  '계정이 변경되었습니다. 다시 조회해주세요.': (
    'Your account changed. Please refresh and try again.',
    '账号已更改，请刷新后重试。',
    '帳號已變更，請重新整理後重試。',
  ),
  '그룹 구성이 변경되었습니다.': (
    'The room members changed. Please refresh and try again.',
    '房间成员已更改，请刷新后重试。',
    '房間成員已變更，請重新整理後重試。',
  ),
  '인증 정보가 없습니다.': ('Could not verify your sign-in.', '无法验证登录信息。', '無法驗證登入資訊。'),
  '로그인 상태가 변경되었습니다.': (
    'Your sign-in changed. Please try again.',
    '登录状态已更改，请重试。',
    '登入狀態已變更，請重試。',
  ),
  '사용자 인증에 실패했습니다.': ('Could not sign you in.', '无法完成登录验证。', '無法完成登入驗證。'),
  '서버 요청을 처리하지 못했습니다.': (
    'Could not complete the server request.',
    '无法完成服务器请求。',
    '無法完成伺服器請求。',
  ),
  '방을 만들려면 로그인이 필요합니다.': (
    'Sign in to create a room.',
    '请先登录以创建房间。',
    '請先登入以建立房間。',
  ),
  '생성된 방 코드를 확인할 수 없습니다.': (
    'Could not verify the room code that was created.',
    '无法确认创建的房间码。',
    '無法確認建立的房間碼。',
  ),
  '방을 생성하지 못했습니다.': ('Could not create the room.', '无法创建房间。', '無法建立房間。'),
  '이전 방은 종료되었습니다. 새 방을 만들어주세요.': (
    'The previous room has closed. Please create a new room.',
    '之前的房间已关闭，请创建新房间。',
    '先前的房間已關閉，請建立新房間。',
  ),
  '이 방에는 다시 참가할 수 없습니다.': (
    'You cannot rejoin this room.',
    '无法重新加入此房间。',
    '無法重新加入此房間。',
  ),
  '복구할 방 정보가 없습니다.': (
    'There is no room information to restore.',
    '没有可恢复的房间信息。',
    '沒有可復原的房間資訊。',
  ),
  '복구할 플레이어 정보가 없습니다.': (
    'There is no player information to restore.',
    '没有可恢复的玩家信息。',
    '沒有可復原的玩家資訊。',
  ),
  '이전 방 복구 요청입니다.': (
    'This is a previous room recovery request.',
    '这是之前房间的恢复请求。',
    '這是先前房間的復原請求。',
  ),
  '현재 방 접속을 확인하지 못했습니다.': (
    'Could not verify the current room connection.',
    '无法确认当前房间连接。',
    '無法確認目前房間連線。',
  ),
  '이미 종료된 방입니다.': ('This room has already closed.', '该房间已结束。', '該房間已結束。'),
  '퇴장 결과를 먼저 확인해주세요.': (
    'Please confirm the leave result first.',
    '请先确认退出结果。',
    '請先確認離開結果。',
  ),
  '퇴장 결과를 확인하고 있습니다. 다시 확인해주세요.': (
    'Your leave result is still being checked. Please try again.',
    '正在确认退出结果，请稍后重试。',
    '正在確認離開結果，請稍後重試。',
  ),
  '로컬 환경에서는 테스트 이메일 계정 또는 게스트 로그인을 사용해주세요.': (
    'Use a test email account or guest sign-in in the local environment.',
    '本地环境请使用测试邮箱账号或游客登录。',
    '本機環境請使用測試電子郵件帳號或訪客登入。',
  ),
  'Apple 인증 토큰을 가져오지 못했습니다.': (
    'Could not retrieve the Apple sign-in token.',
    '无法获取 Apple 登录令牌。',
    '無法取得 Apple 登入權杖。',
  ),
  '진행 중인 게임을 열려면 앱을 업데이트해 주세요.': (
    'Update the app to open the active game.',
    '请更新应用以打开进行中的游戏。',
    '請更新 App 以開啟進行中的遊戲。',
  ),
  '게임이 끝났어요': ('The game is over', '游戏结束了', '遊戲結束了'),
  '태블릿에서 게임을\n고르는 중이에요': (
    'Choosing a game\non the tablet',
    '正在平板上\n选择游戏',
    '正在平板上\n選擇遊戲',
  ),
  '태블릿에서 다음 게임을 고르는 중입니다': (
    'Choosing the next game on the tablet',
    '正在平板上选择下一款游戏',
    '正在平板上選擇下一款遊戲',
  ),
  '고르면 이 화면이 바로 바뀌어요': (
    'This screen updates as soon as a game is chosen',
    '选择后此画面会立即更新',
    '選擇後此畫面會立即更新',
  ),
  '그룹이 보유 중인 게임': ('Games owned by the room', '房间拥有的游戏', '房間擁有的遊戲'),
  '게임 규칙 열기': ('Open game rules', '打开游戏规则', '開啟遊戲規則'),
  '게임 설정 열기': ('Open game settings', '打开游戏设置', '開啟遊戲設定'),
  '게임 규칙': ('Game rules', '游戏规则', '遊戲規則'),
  '다 읽었어요': ('Done', '已读完', '已讀完'),
  '설정': ('Settings', '设置', '設定'),
  '게임 재시작': ('Restart game', '重新开始游戏', '重新開始遊戲'),
  '게임 종료': ('End game', '结束游戏', '結束遊戲'),
  '게임을 종료하지 못했습니다.': ('Could not end the game.', '无法结束游戏。', '無法結束遊戲。'),
  '게임을 열 수 없습니다.': ('Could not open the game.', '无法打开游戏。', '無法開啟遊戲。'),
  '인원 부족으로 게임을 종료합니다': (
    'The game is ending because there are too few players',
    '人数不足，游戏即将结束',
    '人數不足，遊戲即將結束',
  ),
  '인원 부족으로 로비로 이동합니다': (
    'Returning to the lobby because there are too few players',
    '人数不足，正在返回大厅',
    '人數不足，正在返回大廳',
  ),
  '계속 진행 동의를 얻지 못해 게임을 종료합니다': (
    'The game is ending because consent to continue was not received',
    '未获得继续游戏的同意，游戏即将结束',
    '未獲得繼續遊戲的同意，遊戲即將結束',
  ),
  '게임이 종료되었습니다.': ('The game has ended.', '游戏已结束。', '遊戲已結束。'),
  '게임에 참여하려면 사용자 인증이 필요합니다.': (
    'Sign-in is required to join the game.',
    '加入游戏需要用户认证。',
    '加入遊戲需要使用者驗證。',
  ),
  '게임에서 퇴장하지 못했습니다.': ('Could not leave the game.', '无法退出游戏。', '無法退出遊戲。'),
  '게임 준비를 기다리는 중...': (
    'Waiting for the game to be ready...',
    '正在等待游戏准备...',
    '正在等待遊戲準備...',
  ),
  '참가자가 변경되어 자리 배치를 다시 진행해주세요.': (
    'The player list changed. Please arrange the seats again.',
    '参与者已变更，请重新安排座位。',
    '參與者已變更，請重新安排座位。',
  ),
  '다시하기': ('Play again', '再玩一次', '再玩一次'),
  '로비로': ('Back to lobby', '返回大厅', '返回大廳'),
  '승리': ('Victory', '胜利', '勝利'),
  '패배': ('Defeat', '失败', '失敗'),
  '플레이어': ('Player', '玩家', '玩家'),
  '후보': ('Candidate', '候选人', '候選人'),
  '관전 중': ('Spectating', '观战中', '觀戰中'),
  '연결 확인 중…': ('Checking connection…', '正在检查连接…', '正在檢查連線…'),
  '선택 완료': ('Confirm selection', '确认选择', '確認選擇'),
  '연결됨': ('Connected', '已连接', '已連線'),
  '강퇴': ('Remove', '移除', '移除'),
  '전체': ('Master', '全部', '全部'),
  '효과': ('Effects', '音效', '音效'),
  '배경': ('Music', '背景音乐', '背景音樂'),
  '소리 다시 켜기': ('Turn sound on', '开启声音', '開啟聲音'),
  '모두 음소거': ('Mute all', '全部静音', '全部靜音'),
  '카드 확인': ('View cards', '查看卡牌', '查看卡牌'),
  '카드를 눌러 펼쳐 보세요': ('Tap the cards to open', '点击卡牌展开', '點擊卡牌展開'),
  '이 방에 대한 권한이 없습니다. 방 상태를 다시 확인해주세요.': (
    'You do not have access to this room. Check the room status.',
    '你没有此房间的访问权限。请检查房间状态。',
    '你沒有此房間的存取權限。請檢查房間狀態。',
  ),
  '방을 찾을 수 없습니다.': ('Room not found.', '找不到房间。', '找不到房間。'),
  '방 인원이 가득 찼습니다.': ('The room is full.', '房间已满。', '房間已滿。'),
  '요청을 처리하지 못했습니다. 잠시 후 다시 시도해주세요.': (
    'The request could not be completed. Try again shortly.',
    '无法处理请求。请稍后重试。',
    '無法處理要求。請稍後重試。',
  ),
  '인터넷 연결 끊김': ('No internet connection', '网络连接断开', '網路連線中斷'),
  '인터넷 연결이 끊겼어요': ('Internet connection lost', '网络连接已断开', '網路連線已中斷'),
  '와이파이나 모바일 데이터를 확인해 주세요.': (
    'Check Wi-Fi or mobile data.',
    '请检查 Wi-Fi 或移动数据。',
    '請檢查 Wi-Fi 或行動數據。',
  ),
  '다시 연결하기': ('Reconnect', '重新连接', '重新連線'),
  '30초 더 기다리기': ('Wait 30 more seconds', '再等待 30 秒', '再等待 30 秒'),
  '제외하고 계속하기': ('Remove and continue', '移除后继续', '移除後繼續'),
  '종료 확인': ('Confirm end', '确认结束', '確認結束'),
  '계속 기다리기': ('Keep waiting', '继续等待', '繼續等待'),
  '대기실': ('Lobby', '大厅', '大廳'),
  '대기실로': ('Back to lobby', '返回大厅', '返回大廳'),
  '섞기': ('Shuffle', '随机排列', '隨機排列'),
  '이전 자리': ('Last seats', '上次座位', '上次座位'),
  '면 자리': ('Side seats', '边侧座位', '邊側座位'),
  '모서리 자리': ('Corner seats', '角落座位', '角落座位'),
  '가로배치': ('Horizontal', '横向排列', '橫向排列'),
  '세로배치': ('Vertical', '纵向排列', '縱向排列'),
  '설정 완료': ('Finish setup', '完成设置', '完成設定'),
  '곧 나올 게임': ('Coming soon', '即将推出', '即將推出'),
  '새 게임 소식은 상점에서 확인해 주세요. 알림 신청은 준비 중이에요.': (
    'Check the store for new game announcements. Notifications are coming soon.',
    '请在商店查看新游戏消息，通知功能即将推出。',
    '請在商店查看新遊戲消息，通知功能即將推出。',
  ),
  '입고\n예정': ('COMING\nSOON', '即将\n上架', '即將\n上架'),
  '경찰': ('Detective', '警察', '警察'),
  '의사': ('Doctor', '医生', '醫生'),
  '구매·복원 기능은 준비 중이에요': (
    'Purchase and restore are coming soon',
    '购买与恢复功能即将推出',
    '購買與恢復功能即將推出',
  ),
  '사라': ('Sarah', '莎拉', '莎拉'),
  '민준': ('Minjun', '敏俊', '敏俊'),
  '지우': ('Jiwoo', '智友', '智友'),
  '도윤': ('Doyun', '道允', '道允'),
  '진행 중': ('In progress', '进行中', '進行中'),
  '로그인 상태 확인': ('Checking sign-in', '检查登录状态', '檢查登入狀態'),
  '이메일 링크 처리': ('Processing email link', '处理邮箱链接', '處理電子郵件連結'),
  '회원가입 상태 확인': ('Checking sign-up status', '检查注册状态', '檢查註冊狀態'),
  '계정 상태 복구': ('Restoring account status', '恢复账号状态', '恢復帳號狀態'),
  '로그아웃': ('Log out', '退出登录', '登出'),
  '이메일 인증': ('Verify email', '验证邮箱', '驗證電子郵件'),
  '비밀번호': ('Password', '密码', '密碼'),
  '프로필': ('Profile', '个人资料', '個人資料'),
  '이메일': ('Email', '邮箱', '電子郵件'),
  '도메인 목록': ('Domain list', '域名列表', '網域列表'),
  '직접 입력': ('Enter manually', '手动输入', '手動輸入'),
  '중단하기': ('Stop', '暂停', '暫停'),
  '약관 동의': ('Terms', '同意条款', '同意條款'),
  '계정 만들기': ('Create account', '创建账号', '建立帳號'),
  '전체 동의': ('Agree to all', '全部同意', '全部同意'),
  '필수': ('Required', '必选', '必選'),
  '선택': ('Optional', '可选', '選填'),
  '또는': ('or', '或', '或'),
  '규칙': ('Rules', '规则', '規則'),
  '내 자리': ('My seat', '我的座位', '我的座位'),
  '돌아오기를 기다리는 중': ('Waiting for return', '等待返回', '等待返回'),
  '게임에 다시 접속하는 중': ('Reconnecting to the game', '正在重新连接游戏', '正在重新連線遊戲'),
  '잠시만 기다려 주세요': ('Please wait a moment', '请稍候', '請稍候'),
  '업데이트를 받는 중': ('Downloading update', '正在下载更新', '正在下載更新'),
  '나중에 하기': ('Later', '稍后', '稍後'),
  '업데이트를 마쳤어요': ('Update downloaded', '更新下载完成', '更新下載完成'),
  '업데이트가 필요해요': ('Update required', '需要更新', '需要更新'),
  '최신 버전으로 업데이트한 뒤 이용해 주세요': (
    'Please update to the latest version to continue',
    '请更新到最新版本后继续使用',
    '請更新到最新版本後繼續使用',
  ),
  '업데이트하기': ('Update', '立即更新', '立即更新'),
  '앱을 다시 켜면 적용됩니다': (
    'Restart the app to apply it',
    '重新启动应用后生效',
    '重新啟動 App 後生效',
  ),
  '서버 응답을 기다리고 있습니다…': ('Waiting for the server…', '正在等待服务器响应…', '正在等待伺服器回應…'),
  '게임을 잠시 멈췄어요. 연결과 화면 준비를 기다리고 있어요.': (
    'The game is paused while connection and screens recover.',
    '游戏已暂停，正在等待连接与画面恢复。',
    '遊戲已暫停，正在等待連線與畫面恢復。',
  ),
  '연결이 끊겼어요': ('Connection lost', '连接已断开', '連線已中斷'),
  '네트워크 연결을 확인하는 중…': (
    'Checking the network connection…',
    '正在检查网络连接…',
    '正在檢查網路連線…',
  ),
  '최신 상황을 불러오는 중…': (
    'Loading the latest game state…',
    '正在加载最新游戏状态…',
    '正在載入最新遊戲狀態…',
  ),
  '태블릿 연결을 확인하는 중': ('Checking the tablet connection', '正在检查平板连接', '正在檢查平板連線'),
  '태블릿 연결을 기다리는 중…': (
    'Waiting for the tablet connection…',
    '正在等待平板连接…',
    '正在等待平板連線…',
  ),
  '태블릿에 다시 연결됐어요': ('Reconnected to the tablet', '已重新连接平板', '已重新連線平板'),
  '다시 연결하는 중…': ('Reconnecting…', '正在重新连接…', '正在重新連線…'),
  '다시 연결됐어요': ('Reconnected', '已重新连接', '已重新連線'),
  '구성품': ('Components', '组件', '配件'),
  '이렇게 해요': ('How to play', '玩法', '玩法'),
  '카드': ('Cards', '卡牌', '卡牌'),
  '인원별 카드': ('Cards by player count', '按人数配牌', '按人數配牌'),
  '벌칙 룰렛': ('Penalty roulette', '惩罚轮盘', '懲罰輪盤'),
  '버튼': ('Buttons', '按钮', '按鈕'),
  '카드 내기': ('Play cards', '出牌', '出牌'),
  '기준 카드(A·K·Q)라며 1~3장을 뒷면으로 내요.': (
    'Claim A, K, or Q and play 1–3 cards face down.',
    '声称是 A、K 或 Q，背面朝上打出 1–3 张牌。',
    '聲稱是 A、K 或 Q，背面朝上打出 1–3 張牌。',
  ),
  '거짓말 같으면 외쳐요. 틀린 쪽이 룰렛을 돌려요.': (
    'Call it when you suspect a lie. The wrong side spins the roulette.',
    '怀疑说谎时喊出来。判断错误的一方转轮盘。',
    '懷疑說謊時喊出來。判斷錯誤的一方轉輪盤。',
  ),
  '룰렛은 갈수록 불리해져요. 마지막 한 명이 승리해요.': (
    'The roulette gets harsher. The last player wins.',
    '轮盘会越来越危险，最后一人获胜。',
    '輪盤會越來越危險，最後一人獲勝。',
  ),
  '숫자 카드': ('Number cards', '数字牌', '數字牌'),
  '팀': ('Teams', '队伍', '隊伍'),
  '팀 하트': ('Team hearts', '队伍爱心', '隊伍愛心'),
  '선언': ('Declaration', '宣言', '宣言'),
  '점수': ('Score', '分数', '分數'),
  '내 차례': ('Your turn', '你的回合', '你的回合'),
  '밤': ('Night', '夜晚', '夜晚'),
  '낮': ('Day', '白天', '白天'),
  '카드 뒷면': ('Card back', '卡牌背面', '卡牌背面'),
  '뒷면 카드': ('Face-down card', '背面朝上的牌', '背面朝上的牌'),
};

# Mosigame AI UI 디자인 구조 가이드

이 문서는 Claude, Codex 및 개발자가 Mosigame의 UI를 추가·수정할 때 먼저 읽는
실행형 디자인 구조 문서다. 목표는 화면별 복사 구현을 줄이고, 같은 역할의 색상·폰트·
버튼·모달·애니메이션을 공용 토큰과 위젯으로 재사용하는 것이다.

## 1. 작업 전 필수 순서

새 UI를 만들기 전에 다음 순서로 조사한다.

1. 현재 브랜치·작업 트리·담당자를 확인한다.
2. 이 문서와 [`AGENTS.md`](../../AGENTS.md),
   [`ENGINEERING_CONTRACT.md`](ENGINEERING_CONTRACT.md)를 읽는다.
3. 같은 역할의 기존 위젯과 Preview를 검색한다.
4. 기존 위젯의 파라미터 확장으로 해결할 수 있는지 먼저 판단한다.
5. 두 화면 이상에서 반복될 모양이나 동작이면 공용 위젯으로 추출한다.
6. 작업 범위와 완료 조건을 작업 문서·로그에 남긴 뒤 담당 개발자 브랜치에서 수정한다.
7. 실제 위젯을 재사용하는 Preview와 회귀 테스트를 추가한다.
8. [`MOSIGAME_SYSTEM_MAP.html`](MOSIGAME_SYSTEM_MAP.html)에 구조와 사용처를 갱신한다.

## 2. 현재 디자인 계층

```text
PlatformTheme
├── PlatformColors       플랫폼 UI 의미 색상
├── MosiColorTheme       game_kit에 전달하는 색상 어댑터
├── MosiTypography       제목·본문·버튼·라벨 글자 역할
├── MosiUiStyle          버튼·패널 치수
└── MosiModalStyle       모달 구조·스크림·패딩

PlatformButton
└── MosiButton
    └── MosiPressable    눌림·접근성·햅틱 공통 동작
```

주요 파일:

| 역할 | 파일 |
| --- | --- |
| 플랫폼 테마 주입 | [`lib/platform/theme/platform_theme.dart`](../../lib/platform/theme/platform_theme.dart) |
| 플랫폼 의미 색상 | [`PlatformColors`](../../lib/platform/theme/platform_theme.dart) |
| game_kit 색상 토큰 | [`MosiColorTheme`](../../packages/game_kit/lib/mosi_ui/mosi_design.dart) |
| 글자 역할 토큰 | [`MosiTypography`](../../packages/game_kit/lib/mosi_ui/mosi_design.dart) |
| 버튼·패널 치수 | [`MosiUiStyle`](../../packages/game_kit/lib/mosi_ui/mosi_ui_style.dart) |
| 모달 치수·스크림 | [`MosiModalStyle`](../../packages/game_kit/lib/mosi_ui/mosi_ui_style.dart) |
| 플랫폼 공용 위젯 | [`platform_components.dart`](../../lib/platform/widgets/platform_components.dart) |
| 눌림·접근성 | [`mosi_pressable.dart`](../../packages/game_kit/lib/mosi_ui/mosi_pressable.dart) |
| 모달 프레임 | [`mosi_design.dart`](../../packages/game_kit/lib/mosi_ui/mosi_design.dart) |
| 게임별 모달 팔레트 | [`mosi_game_modal.dart`](../../packages/game_kit/lib/mosi_ui/mosi_game_modal.dart) |
| 고정 브랜드·국기·일러스트 색 | [`platform_paints.dart`](../../lib/platform/theme/platform_paints.dart) |

## 3. 색상 규칙

### 3.1 플랫폼 UI

로비·인증·상점·프로필·공지·점검·시작 화면은 `BuildContext`에서
`PlatformColors`를 읽는다.

```dart
final colors = context.platformColors;

Container(color: colors.surface);
Text('제목', style: TextStyle(color: colors.text));
```

사용 가능한 주요 역할:

```text
canvas, surface, surfaceMuted
primary, primarySoft
text, textMuted
success, successSoft
warning, warningSoft
danger, dangerSoft
border
onPrimary, onSurface, onDanger
disabledText, focus
```

새 화면에서 `Color(0xFF...)`, `Colors.red`, `MosiColors.lime`를 직접 넣지 않는다.
정말 고정되어야 하는 색이면 브랜드·국기·고정 일러스트인지 확인하고
`PlatformPaints`에 이유를 기록한다.

### 3.2 game_kit

`game_kit`은 `project00` 플랫폼 코드를 import하지 않는다. 플랫폼이 제공하는 색상은
`MosiColorTheme`으로 전달한다.

```dart
final theme = MosiColorTheme.of(context);
final buttonText = theme.onPrimary;
final panel = theme.surface;
```

새 코드는 색상 RGB를 비교해 역할을 추측하지 않는다. `MosiColors.resolve()`는 기존
호출부의 호환 브리지이며 신규 UI의 기본 진입점이 아니다.

### 3.3 테마에서 제외하는 색

다음은 앱 키컬러로 변환하지 않는다.

- Google·Apple 등 외부 브랜드 로고 색상
- 한국·영국·중국 국기 색상
- 카드·캐릭터·게임 표지 내부 픽셀 색상
- 게임 고유 보드와 일러스트 색상
- 기기 프레임처럼 실제 기기 색을 표현하는 고정 색상

## 4. 버튼 규칙

플랫폼 UI의 기본 경로는 반드시 다음 순서를 따른다.

```text
PlatformButton → MosiButton → MosiPressable
```

```dart
PlatformButton(
  label: '계속하기',
  style: PlatformButtonStyle.primary,
  onPressed: onContinue,
  loading: isLoading,
)
```

`PlatformButtonStyle`에 없는 변형은 먼저 기존 스타일 확장으로 해결할 수 있는지 확인한다.
화면마다 `GestureDetector`, `AnimatedContainer`, `BoxDecoration`으로 버튼을 복사하지 않는다.

게임 아트가 들어간 버튼은 `MosiSurfaceButton`을 사용할 수 있다. 이 경우에도 눌림·
취소·비활성·접근성은 `MosiPressable`에 맡기고, 게임 고유 배경과 아이콘만 파라미터로 전달한다.

버튼 크기는 `MosiUiStyle`에서 관리한다.

```dart
final ui = MosiUiStyle.of(context);
// height, radius, shadowDepth, borderWidth, horizontalPadding
```

화면에서 명시한 크기는 해당 화면의 의도적인 override이고, 생략한 크기는 테마 기본값을
사용한다. 기본값과 같은 숫자인지를 비교해 테마 적용 여부를 판단하지 않는다.

## 5. 모달 규칙

### 플랫폼 확인·상태 모달

```text
showPlatformConfirmDialog / PlatformStatusCard
└── LobbyModalCard
```

확인·취소·대기 상태가 필요한 플랫폼 모달은
[`platform_confirm_dialog.dart`](../../lib/platform/widgets/platform_confirm_dialog.dart)의
기존 위젯을 재사용한다.

### 게임 룰북·설정 모달

게임별 레이아웃·아트·색상은 `MosiGameModalTheme`에 둔다. 공용 모달 전환은
`showMosiRippleDialog`와 `MosiTransitions`를 사용한다.

모달의 기본 반지름·테두리·그림자·스크림·패딩은 `MosiModalStyle`에서 읽는다.
새 모달마다 `showDialog`와 별도 스크림 색을 복사하지 않는다.

모달에 다음을 확인한다.

- `Semantics(scopesRoute: true)` 또는 동등한 접근성 라벨
- 닫기 가능 여부와 `barrierDismissible` 의도
- 휴대폰·태블릿에서 중앙 정렬과 SafeArea
- 긴 번역의 줄바꿈·스크롤·버튼 축소
- 기본·로딩·오류·비활성 상태

## 6. 폰트·텍스트 규칙

숫자 `fontSize`를 화면 곳곳에 반복하지 않고 `MosiTypography`의 역할을 사용한다.

```dart
final typography = MosiTypography.of(context);

Text('게임 규칙', style: typography.screenTitle);
Text('설명 문장', style: typography.body);
Text('계속하기', style: typography.button);
```

역할:

```text
display, screenTitle, sectionTitle
body, bodySmall
button, label, caption, numeric
```

고정 크기가 꼭 필요하면 해당 위젯의 의도적인 디자인 차이인지 확인하고, 반복될 값이면
`MosiTypography` 또는 `PlatformUiDimensions`에 이름 있는 토큰을 추가한다.

글은 `Text` 대신 `MosiText`로 쓴다(단어 단위 줄바꿈). `maxLines`, `FittedBox`, `MosiBalancedText`를 함께 검토한다.
한 글자만 다음 줄에 남는 방식으로 해결하지 않는다.

## 7. 모션·상태

공용 시간은 [`MosiMotion`](../../packages/game_kit/lib/mosi_ui/mosi_motion.dart)과
[`MosiTransitions`](../../packages/game_kit/lib/mosi_ui/mosi_transitions.dart)을 사용한다.

```text
press / release     버튼 눌림
state               선택·활성 변경
appear / disappear  등장·퇴장
fade / swap         내용 교체
enter / exit        화면·모달 전환
special             특수 연출
```

새 애니메이션에서 `Duration(milliseconds: ...)`를 직접 반복하지 않는다. 접근성의
reduced-motion 설정을 존중하고 `MosiMotion.of(context, duration)` 또는 공용 위젯을 사용한다.

## 8. 새 UI 구현 결정표

| 질문 | 선택 |
| --- | --- |
| 플랫폼 로비 UI인가? | `PlatformButton`, `PlatformPanel`, `PlatformColors` |
| 게임 공용 UI인가? | `MosiButton`, `mosi_ui/mosi_game_modal.dart`의 공용 모달, `MosiTypography` |
| 게임별 아트가 필요한가? | 기존 공용 프레임 + 게임별 테마/아트 파라미터 |
| 두 화면 이상 반복되는가? | 공용 위젯으로 추출 |
| 한 화면에서만 쓰이는가? | 화면 위젯에 두되 공용 토큰을 사용 |
| 국기·브랜드·카드·캐릭터인가? | UI 테마에서 분리된 고정 색 유지 |
| 기존 위젯으로 표현 가능한가? | 새 위젯을 만들지 않고 기존 위젯 확장 |

## 9. 금지 패턴

```dart
// 금지: 화면마다 같은 색과 그림자를 복사
Container(
  color: const Color(0xFF5A3FF0),
  boxShadow: const [BoxShadow(offset: Offset(4, 4))],
);

// 금지: 공용 버튼을 다시 구현
GestureDetector(
  onTap: onPressed,
  child: AnimatedContainer(...),
);

// 금지: 색상값으로 의미 역할 추측
if (color == const Color(0xFFFFFFFF)) { ... }
```

대신 테마 역할과 공용 위젯을 사용한다.

## 10. 완료 체크리스트

- [ ] 기존 위젯·테마·Preview 검색
- [ ] 담당 개발자 브랜치 확인
- [ ] 색상·폰트·치수·그림자·모션이 토큰 또는 파라미터에 연결됨
- [ ] 반복 UI가 공용 위젯으로 재사용됨
- [ ] 고정 아트 색상과 UI 테마 경계를 기록함
- [ ] 기본·활성·비활성·로딩·오류 상태 확인
- [ ] 한국어·영어 등 긴 번역 확인
- [ ] 휴대폰·태블릿 Preview 추가 또는 갱신
- [ ] 대표 회귀 테스트 통과
- [ ] `MOSIGAME_SYSTEM_MAP.html` 갱신
- [ ] 변경 파일·검증 결과·미확인 범위를 보고

이 문서는 현재 구현과 함께 갱신한다. 코드와 문서가 다르면 현재 코드·테스트·설정을
먼저 조사하고 차이를 보고한 뒤 문서를 수정한다.

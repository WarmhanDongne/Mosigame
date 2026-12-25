import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 휴대폰 방 안 위쪽 줄(로고·나가기) 미리보기입니다.
///
/// 언어와 화면 폭을 바꿔 로고와 나가기 버튼이 겹치거나 넘치지 않는지 봅니다.
///
/// ```bash
/// flutter run -t lib/preview/phone_room_bar_preview.dart
/// ```
void main() => runApp(const PhoneRoomBarPreview());

class PhoneRoomBarPreview extends StatefulWidget {
  const PhoneRoomBarPreview({super.key});

  @override
  State<PhoneRoomBarPreview> createState() => _PhoneRoomBarPreviewState();
}

class _PhoneRoomBarPreviewState extends State<PhoneRoomBarPreview> {
  static const _widths = <double>[320, 390, 430];

  AppLanguage _language = AppLanguage.korean;
  int _leaves = 0;

  @override
  Widget build(BuildContext context) {
    GameLocale.current = _language.locale;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _language.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: PlatformTheme.light(),
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            children: <Widget>[
              Wrap(
                children: <Widget>[
                  for (final language in AppLanguage.values)
                    TextButton(
                      onPressed: () => setState(() => _language = language),
                      child: Text(language.name),
                    ),
                ],
              ),
              Text('나가기 누른 횟수: $_leaves'),
              for (final width in _widths) ...<Widget>[
                Text('${width.toInt()}px'),
                // 화면보다 넓은 폭도 그대로 볼 수 있게 옆으로 넘깁니다.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    height: LobbyProtoStyle.phoneCanvas.height / 4,
                    child: LobbyCanvas(
                      design: Size(
                        LobbyProtoStyle.phoneCanvas.width,
                        LobbyProtoStyle.phoneCanvas.height / 4,
                      ),
                      builder: (context, metrics) => Padding(
                        padding: metrics.insets(left: 20, right: 20),
                        child: Center(
                          child: PhoneRoomBar(
                            onLeave: (_) => setState(() => _leaves += 1),
                            // 실제 대기 화면과 같은 도전과제·상점 버튼 자리입니다.
                            actions: <Widget>[
                              LobbyRoundIconButton(
                                icon: Icons.emoji_events_outlined,
                                label: LobbyChallengeText.title,
                                badge: true,
                                onPressed: () {},
                              ),
                              LobbyRoundIconButton(
                                icon: Icons.shopping_bag_outlined,
                                label: PhoneStoreText.title,
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

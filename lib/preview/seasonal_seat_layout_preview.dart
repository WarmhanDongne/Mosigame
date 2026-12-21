import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:project00/platform/home/tablet/widgets/seasonal_seat_layout.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const SeasonalSeatLayoutPreview());

class SeasonalSeatLayoutPreview extends StatefulWidget {
  const SeasonalSeatLayoutPreview({super.key});

  @override
  State<SeasonalSeatLayoutPreview> createState() =>
      _SeasonalSeatLayoutPreviewState();
}

class _SeasonalSeatLayoutPreviewState extends State<SeasonalSeatLayoutPreview> {
  String _id = 'halloween';
  int _revision = 0;
  static const _layout = PlayerLayoutModel(
    players: [
      PlayerLayoutPlayer(
        uid: '1',
        nickname: '물안경',
        characterId: 'kindbear',
        seatIndex: 0,
      ),
      PlayerLayoutPlayer(
        uid: '2',
        nickname: '양동이',
        characterId: 'bee',
        seatIndex: 1,
      ),
      PlayerLayoutPlayer(
        uid: '3',
        nickname: '주사위',
        characterId: 'dice',
        seatIndex: 2,
      ),
      PlayerLayoutPlayer(
        uid: '4',
        nickname: '팝콘',
        characterId: 'frog',
        seatIndex: 3,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = _id == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': _id,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[_id],
          });
    return SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PlatformTheme.light(specialDayTheme: theme),
        home: Builder(
          builder: (context) => Stack(
            children: [
              SeasonalSeatLayout(
                seatTheme: MosiSeatTheme.finalCall,
                builder: (seatTheme) => PlayerLayoutEditor(
                  key: ValueKey('seat-$_revision-$_id'),
                  initialLayout: _layout,
                  tableColor: MosiSeatTheme.finalCall.table,
                  seatTheme: seatTheme,
                  zoomHandoff: false,
                  onPrepare: (_) async => true,
                  onComplete: (_) => setState(() => _revision++),
                  onCancel: () async => false,
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: SafeArea(
                  child: Material(
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: DropdownButton<String>(
                        value: _id,
                        items: const [
                          DropdownMenuItem(value: 'none', child: Text('기본')),
                          DropdownMenuItem(
                            value: 'christmas',
                            child: Text('크리스마스'),
                          ),
                          DropdownMenuItem(
                            value: 'halloween',
                            child: Text('할로윈'),
                          ),
                          DropdownMenuItem(
                            value: 'new-year',
                            child: Text('새해'),
                          ),
                        ],
                        onChanged: (value) => setState(() => _id = value!),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

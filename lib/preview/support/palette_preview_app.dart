import 'package:game_kit/mosi_ui/mosi_ui_style.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';

/// 실제 UI를 서로 다른 ThemeData로 감싸는 Firebase 없는 검증 셸입니다.
class PalettePreviewApp extends StatefulWidget {
  const PalettePreviewApp({
    super.key,
    required this.title,
    required this.builder,
  });
  final String title;
  final WidgetBuilder builder;
  @override
  State<PalettePreviewApp> createState() => _PalettePreviewAppState();
}

class _PalettePreviewAppState extends State<PalettePreviewApp> {
  var _mode = 0;
  bool _large = false;
  @override
  Widget build(BuildContext context) {
    final config = _mode == 0
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'enabled': true,
            'colors': {'primary': _mode == 1 ? '#176B45' : '#C62828'},
          });
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PlatformTheme.light(
        specialDayTheme: config,
        uiStyle: MosiUiStyle.standard.copyWith(
          buttonScale: _large ? 1.15 : 1,
          buttonShadowDepth: _large ? 7 : 4,
        ),
      ),
      home: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            IconButton(
              tooltip: '공용 버튼 크기·그림자 전환',
              icon: const Icon(Icons.format_size),
              onPressed: () => setState(() => _large = !_large),
            ),
            DropdownButton<int>(
              value: _mode,
              items: const [
                DropdownMenuItem(value: 0, child: Text('기본')),
                DropdownMenuItem(value: 1, child: Text('초록 키컬러')),
                DropdownMenuItem(value: 2, child: Text('빨강 키컬러')),
              ],
              onChanged: (value) => setState(() => _mode = value!),
            ),
          ],
        ),
        body: Builder(builder: widget.builder),
      ),
    );
  }
}

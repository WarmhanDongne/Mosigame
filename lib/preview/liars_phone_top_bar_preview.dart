import 'package:flutter/material.dart';
import 'package:game_liars_poker/phone/widgets/top_bar.dart';

void main() => runApp(const _LiarsPhoneTopBarPreview());

class _LiarsPhoneTopBarPreview extends StatefulWidget {
  const _LiarsPhoneTopBarPreview();

  @override
  State<_LiarsPhoneTopBarPreview> createState() =>
      _LiarsPhoneTopBarPreviewState();
}

class _LiarsPhoneTopBarPreviewState extends State<_LiarsPhoneTopBarPreview> {
  bool _landscape = false;
  bool _spectator = false;
  String _lastAction = '규칙 또는 나가기 버튼을 눌러 주세요.';

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      backgroundColor: const Color(0xFF351707),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    label: const Text('가로 화면'),
                    selected: _landscape,
                    onSelected: (value) => setState(() => _landscape = value),
                  ),
                  FilterChip(
                    label: const Text('관전자'),
                    selected: _spectator,
                    onSelected: (value) => setState(() => _spectator = value),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PhoneGameTopBar(
                isLandscape: _landscape,
                leadingWidget: Text(
                  _spectator ? '관전자' : '플레이어',
                  style: const TextStyle(color: Colors.white),
                ),
                onTipPressed: () => _showAction('규칙'),
                onOutPressed: () => _showAction('나가기'),
                onTipPressedAt: (_) => _showAction('규칙'),
                onOutPressedAt: (_) => _showAction('나가기'),
              ),
            ),
            const Spacer(),
            Text(_lastAction, style: const TextStyle(color: Colors.white)),
            const Spacer(),
          ],
        ),
      ),
    ),
  );

  void _showAction(String action) => setState(() => _lastAction = '$action 선택');
}

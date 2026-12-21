import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/phone/screens/phone_room_nickname.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 휴대폰 방 입장 캐릭터 선택의 선택/해제 상태를 확인합니다.
///
/// 선택된 얼굴의 크기는 그대로 두고 외곽 테두리와 체크만 추가하는지
/// 확인할 수 있습니다.
///
/// 실행: flutter run -t lib/preview/phone_room_character_selection_preview.dart
void main() => runApp(const PhoneRoomCharacterSelectionPreview());

class PhoneRoomCharacterSelectionPreview extends StatefulWidget {
  const PhoneRoomCharacterSelectionPreview({super.key});

  @override
  State<PhoneRoomCharacterSelectionPreview> createState() =>
      _PhoneRoomCharacterSelectionPreviewState();
}

class _PhoneRoomCharacterSelectionPreviewState
    extends State<PhoneRoomCharacterSelectionPreview> {
  String _selectedId = roomCharacters.first.id;
  bool _taken = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: PlatformTheme.light(),
    home: Scaffold(
      backgroundColor: MosiColors.violet,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '캐릭터 고르기',
                      style: MosiFonts.sans(
                        size: 24,
                        weight: FontWeight.w800,
                        color: MosiColors.white,
                      ),
                    ),
                  ),
                  MosiButton(
                    label: _taken ? '사용 중 해제' : '사용 중 표시',
                    onPressed: () => setState(() => _taken = !_taken),
                    height: 40,
                    fontSize: 13,
                    radius: 999,
                    shadowOffset: 3,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  itemCount: roomCharacters.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 6,
                    childAspectRatio: .9,
                  ),
                  itemBuilder: (context, index) {
                    final character = roomCharacters[index];
                    return PhoneRoomCharacterChoice(
                      character: character,
                      selected: character.id == _selectedId,
                      taken: _taken && character.id != _selectedId,
                      onTap: () => setState(() => _selectedId = character.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

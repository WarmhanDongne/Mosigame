import 'package:flutter/material.dart';
import 'package:project00/platform/home/phone/widgets/room_code_entry.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/widgets/platform_components.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformRoomCodeThemePreview());
Widget buildPlatformRoomCodeThemePreview() =>
    PalettePreviewApp(title: '방 코드 입력', builder: (_) => const _Code());

class _Code extends StatefulWidget {
  const _Code();
  @override
  State<_Code> createState() => _CodeState();
}

class _CodeState extends State<_Code> {
  final controller = TextEditingController();
  final focus = FocusNode();
  bool enabled = true;
  RoomJoinFeedback? feedback;
  @override
  void dispose() {
    controller.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            title: const Text('입력 활성'),
            value: enabled,
            onChanged: (v) => setState(() => enabled = v),
          ),
          RoomCodeBoxes(
            controller: controller,
            focusNode: focus,
            onSubmitted: () =>
                setState(() => feedback = roomJoinFeedbackFor('not-found')),
            feedback: feedback,
            enabled: enabled,
          ),
          TextField(
            controller: controller,
            maxLength: 5,
            onChanged: (_) => setState(() {}),
          ),
          PlatformButton(
            label: '참여하기',
            onPressed: enabled
                ? () => setState(
                    () => feedback = roomJoinFeedbackFor('not-found'),
                  )
                : null,
          ),
          if (feedback != null)
            PlatformNotice(
              message: feedback!.message,
              style: PlatformNoticeStyle.danger,
            ),
        ],
      ),
    ),
  );
}

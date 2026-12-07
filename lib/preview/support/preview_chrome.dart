import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

class MosigamePreviewApp extends StatelessWidget {
  const MosigamePreviewApp({
    super.key,
    required this.title,
    required this.home,
  });

  final String title;
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: title,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: MosiColors.violet,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF151226),
    ),
    home: home,
  );
}

class PreviewControlBar extends StatelessWidget {
  const PreviewControlBar({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xF21B1730),
    elevation: 10,
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
        child: Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

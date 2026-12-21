import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final html = File('public/sound-lab/index.html').readAsStringSync();

  test('sound lab defines eight use cases with five variants each', () {
    final soundBlock = RegExp(
      r'const soundGroups = \[(.*?)\n\s*\];',
      dotAll: true,
    ).firstMatch(html)!.group(1)!;
    final groupIds = RegExp(r"id: '([^']+)',\s+title:")
        .allMatches(soundBlock)
        .map((match) => match.group(1)!)
        .toList();

    expect(groupIds, hasLength(8));
    expect(groupIds.toSet(), hasLength(8));
    expect(RegExp(r'timing:').allMatches(soundBlock), hasLength(40));
    expect(RegExp(r'label:').allMatches(soundBlock), hasLength(55));
    expect(RegExp(r"label: '열기'").allMatches(soundBlock), hasLength(5));
    expect(RegExp(r"label: '닫기'").allMatches(soundBlock), hasLength(5));
    expect(RegExp(r"label: '성공'").allMatches(soundBlock), hasLength(10));
    expect(RegExp(r"label: '실패'").allMatches(soundBlock), hasLength(10));
    expect(RegExp(r'file: audioPath').allMatches(soundBlock), hasLength(55));
    expect(html, contains('button.addEventListener(\'click\''));
    expect(html, contains('new AudioContextClass()'));
    expect(html, contains('new Audio(action.file)'));
    expect(html, contains('renderSoundGroups()'));
    expect(
      html,
      contains(
        r'button.dataset.sound = `${group.id}-${variant.id}-${action.id}`',
      ),
    );
  });

  test('every effect points to a bundled CC0 Kenney audio file', () {
    final matches = RegExp(
      r"audioPath\('([^']+)', '([^']+)'\)",
    ).allMatches(html);
    final paths = matches
        .map(
          (match) =>
              'public/sound-lab/assets/kenney/${match.group(1)}/Audio/${match.group(2)}.ogg',
        )
        .toList();

    expect(paths, hasLength(55));
    expect(paths.toSet(), hasLength(55));
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(
      File(
        'public/sound-lab/assets/kenney/ui-audio/LICENSE.txt',
      ).existsSync(),
      isTrue,
    );
    expect(
      File(
        'public/sound-lab/assets/kenney/interface-sounds/LICENSE.txt',
      ).existsSync(),
      isTrue,
    );
    expect(html, contains('상업적 사용 가능 · CC0 1.0'));
    expect(html, contains('https://kenney.nl/assets/category:Audio'));
  });

  test('sound lab compares generated and custom background music', () {
    for (final id in [
      'calm-lobby',
      'christmas-bells',
      'playful-menu',
      'suspense',
      'store-groove',
      'custom',
    ]) {
      expect(html, contains('value="$id"'), reason: id);
    }
    expect(html, contains('id="bgmVolume"'));
    expect(html, contains('id="sfxVolume"'));
    expect(html, contains('id="duckBgm"'));
    expect(html, contains('id="customMusic"'));
    expect(html, contains('accept="audio/*"'));
    expect(html, contains('customAudio.loop = true'));
  });

  test('sound lab is standalone responsive and accessible', () {
    expect(html, contains('name="viewport"'));
    expect(html, contains('@media (max-width: 760px)'));
    expect(html, contains('@media (prefers-reduced-motion: reduce)'));
    expect(html, contains('aria-live="polite"'));
    expect(html, contains('aria-label="사운드 믹서"'));
    expect(html, isNot(contains('<script src=')));
    expect(html, isNot(contains('<link rel="stylesheet"')));
  });
}

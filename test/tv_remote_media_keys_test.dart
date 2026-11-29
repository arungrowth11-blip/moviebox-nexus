import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/platform/tv_remote_media_keys.dart';

void main() {
  group('tvRemotePlaybackCommandForKey', () {
    test('maps dedicated play, pause and toggle media keys', () {
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.mediaPlay),
        TvRemotePlaybackCommand.play,
      );
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.mediaPause),
        TvRemotePlaybackCommand.pause,
      );
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.mediaPlayPause),
        TvRemotePlaybackCommand.toggle,
      );
    });

    test('leaves OK and D-pad keys to the player focus handler', () {
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.select),
        isNull,
      );
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.arrowLeft),
        isNull,
      );
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.arrowRight),
        isNull,
      );
      expect(
        tvRemotePlaybackCommandForKey(LogicalKeyboardKey.goBack),
        isNull,
      );
    });
  });
}

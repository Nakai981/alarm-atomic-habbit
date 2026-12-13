import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class AlarmService {
  final AudioPlayer _player = AudioPlayer();
  Timer? _hapticTimer;
  bool _ringing = false;

  bool get isRinging => _ringing;

  Future<void> start() async {
    if (_ringing) return;
    _ringing = true;

    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource('sounds/alarm.wav'));
    } catch (_) {
      // Web browsers may block autoplay before user interaction.
    }

    _hapticTimer?.cancel();
    HapticFeedback.vibrate();
    _hapticTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_ringing) {
        HapticFeedback.vibrate();
      }
    });
  }

  Future<void> stop() async {
    _ringing = false;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    try {
      await _player.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}

import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:vibration/vibration.dart';

class FakeCallSession {
  bool _active = false;

  Future<void> start() async {
    if (_active) return;
    _active = true;
    await FlutterRingtonePlayer.playRingtone(
      looping: true,
      volume: 1.0,
    );
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      await Vibration.vibrate(duration: 1200);
    }
  }

  Future<void> stop() async {
    if (!_active) return;
    _active = false;
    await FlutterRingtonePlayer.stop();
    await Vibration.cancel();
  }
}

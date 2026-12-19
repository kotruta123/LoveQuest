import 'package:audioplayers/audioplayers.dart';

class RoomAudio {
  AudioPlayer? _player;
  bool sound = false;
  Future<void> play(String key, {bool test = false}) async {
    if (!test && !sound) return;
    try {
      _player ??= AudioPlayer();
      await _player!.play(AssetSource('$key.wav'), volume: .46);
    } catch (_) {
      /* Unsupported audio must not block a move or a message. */
    }
  }

  void dispose() {
    _player?.dispose();
  }
}

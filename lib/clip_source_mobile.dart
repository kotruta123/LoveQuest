import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

class ClipSource {
  ClipSource._(this._directory, this.controller);
  final Directory _directory;
  final VideoPlayerController controller;

  static Future<ClipSource> create(Uint8List bytes, String type) async {
    final ext = switch (type) {
      'video/quicktime' => 'mov',
      'video/webm' => 'webm',
      _ => 'mp4',
    };
    final dir = await (await getTemporaryDirectory()).createTemp(
      'hugshuffle-clip-',
    );
    try {
      final file = await File('${dir.path}/video.$ext').writeAsBytes(bytes);
      return ClipSource._(dir, VideoPlayerController.file(file));
    } catch (_) {
      await dir.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> dispose() async {
    try {
      await controller.dispose();
    } finally {
      if (await _directory.exists()) await _directory.delete(recursive: true);
    }
  }
}

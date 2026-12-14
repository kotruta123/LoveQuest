import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

class ClipSource {
  ClipSource._(this._url, this.controller);
  final String _url;
  final VideoPlayerController controller;

  static Future<ClipSource> create(Uint8List bytes, String type) async {
    final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: type));
    final url = web.URL.createObjectURL(blob);
    return ClipSource._(url, VideoPlayerController.networkUrl(Uri.parse(url)));
  }

  Future<void> dispose() async {
    try {
      await controller.dispose();
    } finally {
      web.URL.revokeObjectURL(_url);
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

import 'clip_source.dart';

const mediaLimit = 8000000;
const clipLimit = 5000000;
const _sampleRate = 16000;
const _maxVoiceBytes = _sampleRate * 2 * 30;

int attachmentSize(String? bytes) {
  if (bytes == null || bytes.isEmpty) return 0;
  final padding = bytes.endsWith('==')
      ? 2
      : bytes.endsWith('=')
      ? 1
      : 0;
  return bytes.length * 3 ~/ 4 - padding;
}

int mediaUsage(Iterable<Map<String, dynamic>> entries) => entries.fold(
  0,
  (n, e) => n + attachmentSize(e['voice']) + attachmentSize(e['video']),
);

/// 16 kHz mono signed 16-bit little-endian samples. Only the audio samples
/// and a generated WAV header are retained.
Uint8List voiceWav(Uint8List pcm) {
  if (pcm.length.isOdd || pcm.length < 2 || pcm.length > _maxVoiceBytes) {
    throw const FormatException('Voice notes must be 30 seconds or shorter.');
  }
  final bytes = Uint8List(44 + pcm.length);
  final h = ByteData.sublistView(bytes);
  void text(int at, String tag) => bytes.setAll(at, tag.codeUnits);
  void u32(int at, int value) => h.setUint32(at, value, Endian.little);
  void u16(int at, int value) => h.setUint16(at, value, Endian.little);
  text(0, 'RIFF');
  u32(4, pcm.length + 36);
  text(8, 'WAVEfmt ');
  u32(16, 16);
  u16(20, 1);
  u16(22, 1);
  u32(24, _sampleRate);
  u32(28, _sampleRate * 2);
  u16(32, 2);
  u16(34, 16);
  text(36, 'data');
  u32(40, pcm.length);
  bytes.setAll(44, pcm);
  return bytes;
}

String videoMime(Uint8List bytes) {
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    return String.fromCharCodes(bytes.sublist(8, 12)) == 'qt  '
        ? 'video/quicktime'
        : 'video/mp4';
  }
  if (bytes.length >= 4 &&
      ByteData.sublistView(bytes).getUint32(0) == 0x1a45dfa3) {
    return 'video/webm';
  }
  throw const FormatException('Choose a playable MP4, MOV or WebM clip.');
}

Future<({String bytes, String mime})?> pickClip(int remaining) async {
  final video = await ImagePicker().pickVideo(source: ImageSource.gallery);
  if (video == null) return null;
  final size = await video.length();
  if (size > clipLimit) {
    throw const FormatException('Choose a video under 5 MB.');
  }
  if (size > remaining) {
    throw const FormatException(
      'Not enough space in the shared 8 MB audio and video library.',
    );
  }
  final bytes = await video.readAsBytes();
  if (bytes.length != size) {
    throw const FormatException('Choose the video again.');
  }
  final mime = videoMime(bytes);
  final source = await ClipSource.create(bytes, mime);
  try {
    await source.controller.initialize().timeout(const Duration(seconds: 12));
    final info = source.controller.value;
    if (info.duration <= Duration.zero ||
        info.duration > const Duration(seconds: 30) ||
        info.size.isEmpty) {
      throw const FormatException(
        'Choose a playable video up to 30 seconds long.',
      );
    }
    return (bytes: base64Encode(bytes), mime: mime);
  } finally {
    await source.dispose();
  }
}

class ClipViewer extends StatefulWidget {
  const ClipViewer({super.key, required this.video, required this.type});
  final String video, type;
  @override
  State<ClipViewer> createState() => _ClipViewerState();
}

class _ClipViewerState extends State<ClipViewer> {
  ClipSource? source;
  bool failed = false, ready = false;
  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final clip = await ClipSource.create(
        base64Decode(widget.video),
        widget.type,
      );
      if (!mounted) {
        await clip.dispose();
        return;
      }
      source = clip;
      await clip.controller.initialize().timeout(const Duration(seconds: 12));
      if (mounted) setState(() => ready = true);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    source?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) return const Text('This device cannot play this clip.');
    if (!ready) return const LinearProgressIndicator();
    final player = source!.controller;
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 290),
          child: AspectRatio(
            aspectRatio: player.value.aspectRatio,
            child: VideoPlayer(player),
          ),
        ),
        Row(
          children: [
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: player,
              builder: (_, state, child) => IconButton(
                tooltip: state.isPlaying ? 'Pause video' : 'Play video',
                icon: Icon(state.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: () async {
                  try {
                    await (state.isPlaying ? player.pause() : player.play());
                  } catch (_) {
                    if (mounted) setState(() => failed = true);
                  }
                },
              ),
            ),
            Expanded(
              child: VideoProgressIndicator(player, allowScrubbing: true),
            ),
            Text('  ${player.value.duration.inSeconds}s'),
          ],
        ),
      ],
    );
  }
}

class VoicePlayer extends StatefulWidget {
  const VoicePlayer({super.key, required this.voice});
  final String voice;
  @override
  State<VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<VoicePlayer> {
  AudioPlayer? player;
  bool failed = false, busy = false;
  Future<void> toggle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final audio = player ??= AudioPlayer();
      if (audio.state == PlayerState.playing) {
        await audio.pause();
      } else if (audio.state == PlayerState.paused) {
        await audio.resume();
      } else {
        await audio.play(
          BytesSource(base64Decode(widget.voice), mimeType: 'audio/wav'),
        );
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (failed) return const Text('This device cannot play the recording.');
    return StreamBuilder<PlayerState>(
      stream: player?.onPlayerStateChanged,
      builder: (context, snap) {
        final live = player?.state == PlayerState.playing;
        final seconds =
            ((attachmentSize(widget.voice) - 44) / (_sampleRate * 2)).ceil();
        return OutlinedButton.icon(
          onPressed: busy ? null : toggle,
          icon: Icon(live ? Icons.pause_rounded : Icons.play_arrow_rounded),
          label: Text('${live ? "Pause" : "Play"} voice note · ${seconds}s'),
        );
      },
    );
  }
}

class RecordSheet extends StatefulWidget {
  const RecordSheet({super.key});
  @override
  State<RecordSheet> createState() => _RecordSheetState();
}

/// Request permission only after explicit action. An interrupted session is
/// discarded rather than continuing to record in another app.
class _RecordSheetState extends State<RecordSheet> with WidgetsBindingObserver {
  final recorder = AudioRecorder();
  final data = BytesBuilder();
  StreamSubscription<Uint8List>? sub;
  Timer? timer;
  bool busy = false, recording = false;
  String? error;
  int elapsed = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    sub?.cancel();
    recorder.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (recording && state != AppLifecycleState.resumed) finish(discard: true);
  }

  Future<void> start() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!await recorder.hasPermission()) {
        throw const FormatException(
          'Allow microphone access to record a note.',
        );
      }
      if (!mounted) return;
      final stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
        ),
      );
      if (!mounted) return;
      recording = true;
      sub = stream.listen((chunk) {
        final left = _maxVoiceBytes - data.length;
        if (left > 0) {
          data.add(chunk.length <= left ? chunk : chunk.sublist(0, left));
        }
        if (data.length >= _maxVoiceBytes) finish();
      }, onError: (_) => finish(discard: true));
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => elapsed++);
        if (elapsed >= 30) finish();
      });
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error =
          'Recording is unavailable. Use a supported browser over HTTPS or a phone with microphone access.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> finish({bool discard = false}) async {
    if (busy || !recording || !mounted) return;
    setState(() {
      busy = true;
      recording = false;
    });
    timer?.cancel();
    try {
      await recorder.stop();
      await sub?.cancel();
      if (!mounted) return;
      if (discard) {
        Navigator.pop(context);
        return;
      }
      if (data.length < 1600) throw const FormatException();
      Navigator.pop(context, base64Encode(voiceWav(data.takeBytes())));
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          data.clear();
          elapsed = 0;
          error = 'Recording interrupted. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Voice note'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recording) ...[
          Icon(
            Icons.mic,
            size: 52,
            color: Theme.of(context).colorScheme.primary,
          ),
          Text('$elapsed / 30 seconds'),
          LinearProgressIndicator(value: elapsed / 30),
        ] else
          const Text(
            'Ask everyone in the recording first. Up to 30 seconds will be saved with this entry on your device.',
          ),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Discard'),
      ),
      FilledButton(
        onPressed: busy
            ? null
            : recording
            ? () => finish()
            : start,
        child: Text(recording ? 'Stop & attach' : 'Record'),
      ),
    ],
  );
}

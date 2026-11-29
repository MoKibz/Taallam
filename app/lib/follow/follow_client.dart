import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Experimental reading helper (see docs/09-open-questions.md). It is off
/// unless the build names a server, e.g.
/// `--dart-define=FOLLOW_SERVER_URL=ws://127.0.0.1:8000`.
const followServerUrl = String.fromEnvironment('FOLLOW_SERVER_URL');
const _token = String.fromEnvironment('FOLLOW_SERVER_TOKEN');
bool get followAvailable => followServerUrl.isNotEmpty;

/// One ayah of the page being followed: where its words sit in the server's
/// running word count. Only positions come from the server, never Quran text.
typedef FollowAyah = ({int surah, int ayah, int offset, int count});
typedef FollowProgress = ({Set<int> heard, Set<int> skipped, int cursor});

enum FollowState { connecting, ready, listening, microphoneOff, unavailable }

const FollowProgress _nothing = (heard: {}, skipped: {}, cursor: 0);

/// Sends the pupil's microphone to the reading server and reports which word
/// positions it heard. Audio is streamed, never written to disk here.
class FollowClient {
  final state = ValueNotifier(FollowState.connecting);
  final layout = ValueNotifier<List<FollowAyah>>(const []);
  final progress = ValueNotifier<FollowProgress>(_nothing);
  final _recorder = AudioRecorder();
  WebSocketChannel? _socket;
  StreamSubscription<dynamic>? _replies;
  StreamSubscription<Uint8List>? _audio;
  bool _disposed = false;

  Future<void> open(int page) async {
    await _close();
    if (_disposed) return;
    state.value = FollowState.connecting;
    layout.value = const [];
    progress.value = _nothing;
    try {
      final socket = WebSocketChannel.connect(
        Uri.parse(followServerUrl).replace(
          path: '/ws/recite',
          queryParameters: _token.isEmpty ? null : {'token': _token},
        ),
      );
      _socket = socket;
      await socket.ready;
      if (_socket != socket) return;
      _replies = socket.stream.listen(
        (data) => _onReply(socket, data),
        onError: (_) => _lost(socket),
        onDone: () => _lost(socket),
      );
      socket.sink.add(jsonEncode({'type': 'select_page', 'page': page}));
    } catch (_) {
      if (!_disposed) state.value = FollowState.unavailable;
    }
  }

  void _onReply(WebSocketChannel socket, dynamic data) {
    if (_socket != socket || data is! String) return;
    final message = jsonDecode(data) as Map<String, dynamic>;
    switch (message['type']) {
      case 'target':
        layout.value = [
          for (final row in message['layout'] as List)
            (
              surah: row['surah'] as int,
              ayah: row['ayah'] as int,
              offset: row['offset'] as int,
              count: row['word_count'] as int,
            ),
        ];
        if (state.value == FollowState.connecting) {
          state.value = FollowState.ready;
        }
      case 'progress':
        progress.value = (
          heard: {...(message['matched'] as List? ?? const []).cast<int>()},
          skipped: {...(message['skipped'] as List? ?? const []).cast<int>()},
          cursor: message['cursor'] as int? ?? 0,
        );
      case 'error':
        _lost(socket);
    }
  }

  void _lost(WebSocketChannel socket) {
    if (_socket != socket || _disposed) return;
    unawaited(_stopMicrophone());
    state.value = FollowState.unavailable;
  }

  Future<void> start() async {
    if (state.value != FollowState.ready &&
        state.value != FollowState.microphoneOff) {
      return;
    }
    if (!await _recorder.hasPermission()) {
      state.value = FollowState.microphoneOff;
      return;
    }
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    _audio = stream.listen((bytes) => _socket?.sink.add(bytes));
    state.value = FollowState.listening;
  }

  Future<void> stop() async {
    await _stopMicrophone();
    if (state.value == FollowState.listening) state.value = FollowState.ready;
  }

  void startAgain() {
    progress.value = _nothing;
    _socket?.sink.add(jsonEncode({'type': 'reset'}));
  }

  Future<void> _stopMicrophone() async {
    await _audio?.cancel();
    _audio = null;
    if (await _recorder.isRecording()) await _recorder.stop();
  }

  Future<void> _close() async {
    await _stopMicrophone();
    await _replies?.cancel();
    final socket = _socket;
    _socket = null;
    await socket?.sink.close();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _close();
    await _recorder.dispose();
  }
}

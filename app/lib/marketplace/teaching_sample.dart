import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../l10n/teaching_sample_strings.dart';

/// Only curated demo identifiers resolve to local app assets.
class TeachingSample extends StatefulWidget {
  const TeachingSample({super.key, required this.source});
  final String source;

  @override
  State<TeachingSample> createState() => _TeachingSampleState();
}

class _TeachingSampleState extends State<TeachingSample> {
  static const _bundled = {
    'demo:reading': 'assets/marketplace/reading',
    'demo:revision': 'assets/marketplace/revision',
  };

  VideoPlayerController? _controller;
  bool _loading = false;
  bool _failed = false;

  @override
  void didUpdateWidget(covariant TeachingSample oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _release();
      _loading = false;
      _failed = false;
    }
  }

  void _release() {
    final c = _controller;
    _controller = null;
    c?.removeListener(_refresh);
    c?.dispose();
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle() async {
    if (_loading) return;
    var c = _controller;
    if (_failed || c?.value.hasError == true) {
      _release();
      c = null;
    }
    try {
      if (c == null) {
        final asset = _bundled[widget.source];
        if (asset != null) {
          c = VideoPlayerController.asset('$asset.mp4');
        } else {
          final uri = Uri.tryParse(widget.source);
          if (uri == null ||
              uri.scheme != 'https' ||
              uri.host.isEmpty ||
              uri.userInfo.isNotEmpty) {
            setState(() => _failed = true);
            return;
          }
          c = VideoPlayerController.networkUrl(uri);
        }
        _controller = c;
        c.addListener(_refresh);
        setState(() {
          _loading = true;
          _failed = false;
        });
        await c.initialize().timeout(const Duration(seconds: 20));
        if (!mounted || _controller != c) return;
      }
      if (c.value.isPlaying) {
        await c.pause();
      } else {
        if (c.value.isCompleted) await c.seekTo(Duration.zero);
        if (mounted && _controller == c) await c.play();
      }
    } catch (_) {
      if (mounted && _controller == c) setState(() => _failed = true);
    } finally {
      if (mounted && _controller == c) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = TeachingSampleStrings.of(context);
    final c = _controller;
    final asset = _bundled[widget.source];
    final failed = _failed || c?.value.hasError == true;
    final ready = c != null && c.value.isInitialized && !failed;
    final playing = ready && c.value.isPlaying;
    final title = failed
        ? l.retry
        : playing
        ? l.pause
        : c?.value.isCompleted == true
        ? l.replay
        : l.play;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: const Color(0xff372b22),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ready)
                Center(
                  child: AspectRatio(
                    aspectRatio: c.value.aspectRatio,
                    child: VideoPlayer(c),
                  ),
                )
              else if (asset != null)
                ExcludeSemantics(
                  child: Image.asset('$asset.jpg', fit: BoxFit.cover),
                ),
              Align(
                alignment: AlignmentDirectional.bottomStart,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: _loading && !failed
                      ? const CircularProgressIndicator()
                      : FilledButton.icon(
                          onPressed: _toggle,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xff39291e),
                            foregroundColor: Colors.white,
                          ),
                          icon: Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(title),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

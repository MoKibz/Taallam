import 'dart:async';

import 'package:flutter/widgets.dart';

/// Refreshes a queue while its page is visible and when the app resumes.
class RequestList<T> extends StatefulWidget {
  const RequestList({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final AsyncWidgetBuilder<T> builder;

  @override
  State<RequestList<T>> createState() => RequestListState<T>();
}

class RequestListState<T> extends State<RequestList<T>>
    with WidgetsBindingObserver {
  late Future<T> _result;
  late final Timer _timer;
  bool _loading = false;
  bool _refreshAgain = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _result = _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (!_loading &&
          (state == null || state == AppLifecycleState.resumed) &&
          ModalRoute.of(context)?.isCurrent != false) {
        refresh();
      }
    });
  }

  Future<T> _load() async {
    _loading = true;
    try {
      return await widget.load();
    } finally {
      _loading = false;
      if (_refreshAgain && mounted) {
        _refreshAgain = false;
        scheduleMicrotask(() {
          if (mounted) refresh();
        });
      }
    }
  }

  void refresh() {
    if (_loading) {
      _refreshAgain = true;
      return;
    }
    final next = _load();
    setState(() {
      _result = next;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<T>(future: _result, builder: widget.builder);
}

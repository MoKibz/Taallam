import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

typedef LessonPayload = Map<String, dynamic>;

class LessonPageState {
  int page = 1;
  bool hidden = false;
  String? from, to;
  final Map<String, LessonPayload> marks = {};

  List<List<LessonPayload>> get annotations {
    final grouped = <String, List<LessonPayload>>{};
    for (final mark in marks.values) {
      final key = (mark['annotation_id'] ?? mark['id']) as String;
      (grouped[key] ??= []).add(mark);
    }
    for (final group in grouped.values) {
      group.sort(
        (a, b) => ((a['annotation_word_index'] ?? 0) as int).compareTo(
          (b['annotation_word_index'] ?? 0) as int,
        ),
      );
    }
    return grouped.values.toList().reversed.toList();
  }

  void apply(String event, LessonPayload payload) {
    switch (event) {
      case 'page.goto':
        page = payload['page'] as int;
      case 'range.set':
        from = payload['from_word'] as String?;
        to = payload['to_word'] as String?;
      case 'text.hidden':
        hidden = payload['hidden'] as bool;
      case 'mark.add':
        marks[payload['id'] as String] = Map.of(payload);
      case 'mark.remove':
        marks.remove(payload['id']);
    }
  }
}

class LessonChannel extends ChangeNotifier {
  LessonChannel(this.client, this.id);
  final SupabaseClient client;
  final String id;
  final page = LessonPageState();
  LessonSession? session;
  RealtimeChannel? _channel;
  Timer? _poll;
  bool _closed = false, _refreshing = false, _writing = false;
  int _revision = 0;
  bool subscribed = false;
  DateTime _lastEvent = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> open() async {
    await refresh();
    if (_closed ||
        _channel != null ||
        session?.mode != LessonMode.online ||
        session?.endedAt != null) {
      return;
    }
    final channel = client.channel(
      'lesson:$id',
      opts: const RealtimeChannelConfig(private: true, ack: true),
    );
    _channel = channel;
    for (final event in [
      'page.goto',
      'range.set',
      'mark.add',
      'mark.remove',
      'text.hidden',
      'session.end',
    ]) {
      channel.onBroadcast(
        event: event,
        callback: (envelope) {
          if (_closed) return;
          final payload = envelope['payload'];
          if (payload is! Map<String, dynamic>) return;
          if (event == 'session.end') {
            // The broadcast precedes the transaction; confirm it against the database.
            unawaited(_quietRefresh());
            return;
          }
          _revision++;
          _lastEvent = DateTime.now();
          page.apply(event, payload);
          notifyListeners();
        },
      );
    }
    channel.subscribe((status, _) {
      subscribed = status == RealtimeSubscribeStatus.subscribed;
      if (subscribed) {
        unawaited(_quietRefresh());
      }
    });
    _poll = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_quietRefresh()),
    );
  }

  Future<void> _quietRefresh() async {
    if (_closed ||
        _writing ||
        DateTime.now().difference(_lastEvent).inMilliseconds < 1200) {
      return;
    }
    try {
      await refresh();
    } catch (_) {
      // The next subscription or poll retries after network recovery.
    }
  }

  Future<void> refresh() async {
    if (_closed || _refreshing) return;
    _refreshing = true;
    final revision = _revision;
    try {
      final row = await client.from('sessions').select().eq('id', id).single();
      final marks = await client
          .from('marks')
          .select(
            'id,word_id,type,note,annotation_id,annotation_word_index,created_at',
          )
          .eq('session_id', id)
          .order('created_at')
          .order('id');
      if (_closed || revision != _revision) return;
      session = LessonSession.fromJson(row);
      page
        ..page = session!.currentPage
        ..hidden = session!.textHidden
        ..from = session!.fromWord
        ..to = session!.toWord;
      page.marks
        ..clear()
        ..addEntries(marks.map((m) => MapEntry(m['id'] as String, m)));
      notifyListeners();
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _send(String event, LessonPayload payload) async {
    final channel = _channel;
    if (channel == null) return;
    try {
      if (subscribed) {
        await channel
            .sendBroadcastMessage(event: event, payload: {'payload': payload})
            .timeout(const Duration(seconds: 1));
      } else {
        await channel.httpSend(
          event: event,
          payload: payload,
          timeout: const Duration(seconds: 1),
        );
      }
    } catch (_) {
      // A disconnected client restores committed changes from the database.
    }
  }

  Future<void> change(
    String event,
    LessonPayload payload,
    Future<void> Function() persist,
  ) => _commit([(event, payload)], persist);

  Future<void> _commit(
    List<(String, LessonPayload)> events,
    Future<void> Function() persist,
  ) async {
    if (_writing) throw StateError('Lesson change pending');
    _writing = true;
    _revision++;
    final ending = events.first.$1 == 'session.end';
    try {
      // Ending invalidates the private channel grant, so announce it while the
      // lesson is open. Receivers confirm the end against the database.
      if (ending) await _send(events.first.$1, events.first.$2);
      await persist();
      if (!_closed) {
        for (final (event, payload) in events) {
          page.apply(event, payload);
        }
        notifyListeners();
      }
      if (!ending) {
        await Future.wait([
          for (final (event, payload) in events) _send(event, payload),
        ]);
      }
    } finally {
      _revision++;
      _writing = false;
    }
  }

  Future<void> setPage(int value) =>
      change('page.goto', {'page': value}, () async {
        await client
            .from('sessions')
            .update({'current_page': value})
            .eq('id', id)
            .select('id')
            .single();
      });

  Future<void> setRange(String first, String last) {
    final range = {'from_word': first, 'to_word': last};
    return change('range.set', range, () async {
      await client
          .from('sessions')
          .update(range)
          .eq('id', id)
          .select('id')
          .single();
    });
  }

  Future<void> setHidden(bool value) =>
      change('text.hidden', {'hidden': value}, () async {
        await client
            .from('sessions')
            .update({'text_hidden': value})
            .eq('id', id)
            .select('id')
            .single();
      });

  Future<void> addMark(LessonPayload mark) => addMarks([mark]);

  Future<void> addMarks(List<LessonPayload> marks) async {
    if (marks.isEmpty) return;
    final pupil = session!.studentId;
    final teacher = client.auth.currentUser!.id;
    await _commit([for (final mark in marks) ('mark.add', mark)], () async {
      // A phrase is one transaction. A refused or interrupted insert must not
      // leave the first half of the phrase marked on the pupil's device.
      await client.from('marks').insert([
        for (final mark in marks)
          {
            ...mark,
            'session_id': id,
            'student_id': pupil,
            'created_by': teacher,
          },
      ]);
    });
  }

  Future<void> removeAnnotation(List<LessonPayload> annotation) async {
    if (annotation.isEmpty) return;
    final ids = annotation.map((mark) => mark['id'] as String).toList();
    await _commit(
      [
        for (final markId in ids) ('mark.remove', {'id': markId}),
      ],
      () async {
        final group = annotation.first['annotation_id'];
        final query = client.from('marks').delete().eq('session_id', id);
        if (group is String) {
          await query.eq('annotation_id', group);
        } else {
          await query.eq('id', ids.single);
        }
      },
    );
  }

  Future<void> removeMark(String markId) => change(
    'mark.remove',
    {'id': markId},
    () async {
      await client.from('marks').delete().eq('session_id', id).eq('id', markId);
    },
  );

  Future<void> end(LessonPayload wrap) => change('session.end', {}, () async {
    await client.functions.invoke(
      'end-session',
      body: {'session_id': id, ...wrap},
    );
  });

  @override
  void dispose() {
    _closed = true;
    _poll?.cancel();
    final channel = _channel;
    if (channel != null) unawaited(client.removeChannel(channel));
    super.dispose();
  }
}

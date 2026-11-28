import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/request_list.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../profile/profile_labels.dart';

class EnrolmentStore {
  const EnrolmentStore([this.client]);
  final SupabaseClient? client;
  SupabaseClient get _db => client ?? Supabase.instance.client;

  Future<List<Map<String, dynamic>>> enrolment(String studentId) async =>
      await _db
          .from('enrolments')
          .select(
            'id,status,safety_stopped_at,requested_at,organisations(name)',
          )
          .eq('student_id', studentId)
          .order('created_at', ascending: false)
          .limit(1);

  Future<List<Map<String, dynamic>>> pending() async {
    final queue = List<Map<String, dynamic>>.from(
      await _db.rpc('pending_enrolment_leaves') as List,
    );
    if (queue.isEmpty) return queue;
    // RLS hides pupil details after a safety stop. The opaque reference
    // still lets the responsible teacher confirm a departure.
    final visible = await _db
        .from('enrolments')
        .select('id,students(full_name)')
        .inFilter('id', queue.map((r) => r['enrolment_id'] as String).toList());
    final names = {
      for (final row in visible) row['id']: row['students']?['full_name'],
    };
    return [
      for (final row in queue)
        {...row, 'student_name': names[row['enrolment_id']]},
    ];
  }

  Future<void> request(String studentId) async {
    await _db.rpc('request_enrolment_leave', params: {'p_student': studentId});
  }

  Future<void> stop(String studentId) async {
    await _db.rpc('stop_student_lessons', params: {'p_student': studentId});
  }

  Future<void> confirm(String enrolmentId) async {
    await _db.rpc(
      'confirm_enrolment_leave',
      params: {'p_enrolment': enrolmentId},
    );
  }
}

class ParentLeaveScreen extends StatelessWidget {
  const ParentLeaveScreen({
    super.key,
    required this.studentId,
    required this.studentName,
    this.browsePage,
    this.store = const EnrolmentStore(),
  });
  final String studentId, studentName;
  final WidgetBuilder? browsePage;
  final EnrolmentStore store;

  @override
  Widget build(BuildContext context) => _LeaveScreen(
    key: ValueKey(studentId),
    studentId: studentId,
    name: studentName,
    browsePage: browsePage,
    store: store,
  );
}

class PendingLeavesScreen extends StatelessWidget {
  const PendingLeavesScreen({super.key, this.store = const EnrolmentStore()});
  final EnrolmentStore store;
  @override
  Widget build(BuildContext context) => _LeaveScreen(store: store);
}

class _LeaveScreen extends StatefulWidget {
  const _LeaveScreen({
    super.key,
    required this.store,
    this.studentId,
    this.name,
    this.browsePage,
  });
  final EnrolmentStore store;
  final String? studentId, name;
  final WidgetBuilder? browsePage;
  @override
  State<_LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<_LeaveScreen> {
  final queue = GlobalKey<RequestListState<List<Map<String, dynamic>>>>();
  bool busy = false;

  Future<List<Map<String, dynamic>>> load() {
    final id = widget.studentId;
    return id == null ? widget.store.pending() : widget.store.enrolment(id);
  }

  void refresh() => queue.currentState?.refresh();

  Future<void> confirmAction(
    String label,
    String detail,
    Future<void> Function() submit,
  ) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(label),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(label),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      await submit();
      if (mounted) refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.failedAction)),
        );
        refresh();
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget reference(String id, AppLocalizations l) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(l.leaveReference),
    subtitle: SelectableText(id),
    trailing: IconButton(
      tooltip: MaterialLocalizations.of(context).copyButtonLabel,
      onPressed: () => Clipboard.setData(ClipboardData(text: id)),
      icon: const Icon(LucideIcons.copy),
    ),
  );

  Widget parent(Map<String, dynamic>? row, AppLocalizations l) {
    if (row == null || row['status'] == 'closed') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmptyState(
            icon: LucideIcons.bookOpen,
            title: row == null ? l.leaveNone : l.leaveClosed,
            message: row == null ? null : l.leaveClosedDetail,
          ),
          FilledButton(
            onPressed: () {
              final buildPage = widget.browsePage;
              if (buildPage == null) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(builder: buildPage),
                );
              }
            },
            child: Text(l.findMadrasa),
          ),
        ],
      );
    }
    final id = widget.studentId!;
    final pending = row['status'] == 'leave_requested';
    final stopped = row['safety_stopped_at'] != null;
    final org = row['organisations']?['name'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (org != null)
          Text(org, style: Theme.of(context).textTheme.titleMedium),
        Text(
          pending ? l.leavePending : l.leaveActive,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: MadrasaSpace.sm),
        Text(pending ? l.leavePendingDetail : l.leaveRequestDetail),
        if (pending) ...[
          if (row['requested_at'] != null)
            Text(
              localDayTime(
                context,
                DateTime.parse(row['requested_at'] as String),
              ),
            ),
          const SizedBox(height: MadrasaSpace.md),
          Text(l.leaveHelp),
          reference(row['id'] as String, l),
        ] else ...[
          const SizedBox(height: MadrasaSpace.md),
          FilledButton(
            onPressed: busy
                ? null
                : () => confirmAction(
                    l.leaveRequest,
                    l.leaveRequestDetail,
                    () => widget.store.request(id),
                  ),
            child: Text(l.leaveRequest),
          ),
        ],
        const Divider(height: 40),
        if (stopped)
          Text(l.leaveStopped)
        else ...[
          Text(l.leaveStopDetail),
          const SizedBox(height: MadrasaSpace.sm),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => confirmAction(
                    l.leaveStop,
                    l.leaveStopDetail,
                    () => widget.store.stop(id),
                  ),
            icon: const Icon(LucideIcons.shield),
            label: Text(l.leaveStop),
          ),
        ],
      ],
    );
  }

  Widget teacher(Map<String, dynamic> row, AppLocalizations l) {
    final id = row['enrolment_id'] as String;
    final name = row['student_name'] as String?;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(MadrasaSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (name != null)
              Text(name, style: Theme.of(context).textTheme.titleLarge),
            Text(
              localDayTime(
                context,
                DateTime.parse(row['requested_at'] as String),
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            reference(id, l),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => confirmAction(
                      l.leaveConfirm,
                      '${l.leaveConfirmDetail}\n\n${name ?? l.leaveReference}\n$id',
                      () => widget.store.confirm(id),
                    ),
              child: Text(l.leaveConfirm),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final isParent = widget.studentId != null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              back: true,
              title: isParent ? l.leaveTitle : l.leaveQueue,
              caption: widget.name,
            ),
            Expanded(
              child: RequestList<List<Map<String, dynamic>>>(
                key: queue,
                load: load,
                builder: (context, snap) {
                  if (!snap.hasData && !snap.hasError) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: refresh,
                        child: Text(l.retry),
                      ),
                    );
                  }
                  final rows = snap.requireData;
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: ListView(
                        padding: const EdgeInsets.all(MadrasaSpace.lg),
                        children: [
                          if (isParent)
                            parent(rows.firstOrNull, l)
                          else if (rows.isEmpty)
                            EmptyState(
                              icon: LucideIcons.circleCheck,
                              title: l.leaveNoRequests,
                            )
                          else
                            for (final row in rows) teacher(row, l),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

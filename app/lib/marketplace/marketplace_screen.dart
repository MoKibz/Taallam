import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/request_list.dart';
import '../auth/onboarding.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../l10n/marketplace_strings.dart';
import '../l10n/app_localizations.dart';
import '../parent/leave_screen.dart';
import '../models/models.dart';

class MarketplaceScreen extends StatelessWidget {
  const MarketplaceScreen({
    super.key,
    required this.role,
    this.client,
    this.initialStudentId,
  });
  final UserRole role;
  final SupabaseClient? client;
  final String? initialStudentId;

  @override
  Widget build(BuildContext context) => role == UserRole.parent
      ? _FamilyMarketplace(
          client: client ?? Supabase.instance.client,
          initialStudentId: initialStudentId,
        )
      : _StaffMarketplace(
          admin: role == UserRole.admin,
          client: client ?? Supabase.instance.client,
        );
}

typedef RowData = Map<String, dynamic>;
List<RowData> _rows(dynamic value) => (value as List)
    .map((row) => Map<String, dynamic>.from(row as Map))
    .toList();

String _money(int minor, String currency, String locale) {
  final format = NumberFormat.simpleCurrency(name: currency, locale: locale);
  return format.format(minor / math.pow(10, format.decimalDigits ?? 2));
}

class _FamilyMarketplace extends StatefulWidget {
  const _FamilyMarketplace({required this.client, this.initialStudentId});
  final SupabaseClient client;
  final String? initialStudentId;
  @override
  State<_FamilyMarketplace> createState() => _FamilyMarketplaceState();
}

class _FamilyMarketplaceState extends State<_FamilyMarketplace> {
  SupabaseClient get db => widget.client;
  List<RowData>? pupils;
  List<RowData> schools = [], requests = [], enrolments = [], history = [];
  String? selected;
  bool loading = true, busy = false, failed = false;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    selected = widget.initialStudentId;
    _loadPupils();
  }

  Future<void> _loadPupils({String? select}) async {
    try {
      final data = _rows(
        await db.from('students').select('id,full_name').order('full_name'),
      );
      if (!mounted) return;
      setState(() {
        pupils = data;
        selected =
            select ??
            (data.any((p) => p['id'] == selected)
                ? selected
                : data.firstOrNull?['id'] as String?);
        failed = false;
      });
      await _loadSelected();
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> _loadSelected() async {
    final student = selected;
    final request = ++generation;
    setState(() {
      loading = true;
      failed = false;
      schools = [];
      requests = [];
      enrolments = [];
      history = [];
    });
    if (student == null) {
      setState(() => loading = false);
      return;
    }
    try {
      final links = _rows(
        await db
            .from('enrolments')
            .select('id,org_id,status')
            .eq('student_id', student)
            .neq('status', 'closed'),
      );
      final teachingHistory = _rows(
        await db
            .from('assignments')
            .select('org_id,organisations(name)')
            .eq('student_id', student),
      );
      final myRequests = _rows(
        await db.rpc('my_marketplace_requests', params: {'p_student': student}),
      );
      // The server checks eligibility again; a stale client cannot bypass it.
      final listings = links.isEmpty
          ? _rows(
              await db.rpc('browse_madrasas', params: {'p_student': student}),
            )
          : <RowData>[];
      if (!mounted || request != generation) return;
      setState(() {
        enrolments = links;
        history = teachingHistory;
        requests = myRequests;
        schools = listings;
        loading = false;
      });
    } catch (_) {
      if (mounted && request == generation) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  Future<void> _newPupil() async {
    final id = await showDialog<String>(
      context: context,
      builder: (_) => _NewPupilDialog(client: db),
    );
    if (id != null && mounted) await _loadPupils(select: id);
  }

  Future<void> _school(RowData school) async {
    final student = selected;
    if (student == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _SchoolDetail(student: student, school: school, client: db),
      ),
    );
    if (mounted) await _loadSelected();
  }

  Future<void> _manageEnrolment() async {
    final pupil = pupils?.where((row) => row['id'] == selected).firstOrNull;
    if (pupil == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParentLeaveScreen(
          studentId: pupil['id'] as String,
          studentName: pupil['full_name'] as String,
          store: EnrolmentStore(db),
        ),
      ),
    );
    if (mounted) await _loadSelected();
  }

  Future<void> _review(String org) async {
    if (selected == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _ReviewDialog(student: selected!, org: org, client: db),
    );
  }

  String _status(MarketplaceStrings l, String value) => switch (value) {
    'pending' => l.pending,
    'accepted' => l.accepted,
    'declined' => l.declined,
    _ => l.cancelled,
  };

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(back: true, title: l.title),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(MadrasaSpace.lg),
                children: [
                  if (pupils != null && pupils!.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: selected,
                      decoration: InputDecoration(labelText: l.pupil),
                      items: [
                        for (final p in pupils!)
                          DropdownMenuItem(
                            value: p['id'] as String,
                            child: Text(p['full_name'] as String),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => selected = value);
                        _loadSelected();
                      },
                    ),
                  if (pupils != null && pupils!.isEmpty) Text(l.noPupils),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: busy ? null : _newPupil,
                    icon: const Icon(Icons.person_add_outlined),
                    label: Text(l.addPupil),
                  ),
                  const SizedBox(height: 20),
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (failed) ...[
                    Text(l.loadFailed),
                    TextButton(onPressed: _loadPupils, child: Text(l.retry)),
                  ] else if (selected != null) ...[
                    if (enrolments.isNotEmpty) ...[
                      Text(l.blocked),
                      OutlinedButton(
                        onPressed: _manageEnrolment,
                        child: Text(AppLocalizations.of(context)!.leaveTitle),
                      ),
                    ] else ...[
                      if (schools.isEmpty) Text(l.noSchools),
                      for (final school in schools)
                        ShellRow(
                          title: school['name'] as String,
                          subtitle:
                              '${school['country']} · ${_money(school['rate_minor'] as int, school['currency'] as String, locale)} ${l.monthly}',
                          onTap: () => _school(school),
                        ),
                    ],
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        l.writeReview,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      for (final id
                          in history.map((h) => h['org_id'] as String).toSet())
                        TextButton(
                          onPressed: () => _review(id),
                          child: Text(
                            (history.firstWhere(
                                          (h) => h['org_id'] == id,
                                        )['organisations']
                                        as Map?)?['name']
                                    as String? ??
                                l.writeReview,
                          ),
                        ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      l.myRequests,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (requests.isEmpty) Text(l.noRequests),
                    for (final request in requests)
                      ListTile(
                        title: Text(_status(l, request['status'] as String)),
                        subtitle: Text(
                          schools
                                      .where(
                                        (s) => s['org_id'] == request['org_id'],
                                      )
                                      .firstOrNull?['name']
                                  as String? ??
                              l.requests,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewPupilDialog extends StatefulWidget {
  const _NewPupilDialog({required this.client});
  final SupabaseClient client;
  @override
  State<_NewPupilDialog> createState() => _NewPupilDialogState();
}

class _NewPupilDialogState extends State<_NewPupilDialog> {
  final name = TextEditingController();
  String track = 'reading';
  bool consent = false, busy = false, failed = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !consent || name.text.trim().isEmpty) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final id = await widget.client.rpc(
        'create_family_pupil',
        params: {
          'p_name': name.text.trim(),
          'p_track': track,
          'p_consent': consent,
        },
      );
      if (mounted) Navigator.pop(context, id as String);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    return AlertDialog(
      title: Text(l.addPupil),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.pupilName),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: track,
              decoration: InputDecoration(labelText: l.track),
              items: [
                DropdownMenuItem(value: 'reading', child: Text(l.reading)),
                DropdownMenuItem(value: 'hifz', child: Text(l.hifz)),
                DropdownMenuItem(value: 'both', child: Text(l.both)),
              ],
              onChanged: busy
                  ? null
                  : (value) => setState(() => track = value!),
            ),
            const SizedBox(height: 12),
            Text(l.safeguards),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              title: Text(l.consent),
              onChanged: busy
                  ? null
                  : (value) => setState(() => consent = value ?? false),
            ),
            if (failed) Text(l.actionFailed),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: busy || !consent || name.text.trim().isEmpty
              ? null
              : submit,
          child: Text(l.create),
        ),
      ],
    );
  }
}

class _SchoolDetail extends StatefulWidget {
  const _SchoolDetail({
    required this.student,
    required this.school,
    required this.client,
  });
  final SupabaseClient client;
  final String student;
  final RowData school;
  @override
  State<_SchoolDetail> createState() => _SchoolDetailState();
}

class _SchoolDetailState extends State<_SchoolDetail> {
  SupabaseClient get db => widget.client;
  late Future<List<RowData>> reviews = _load();
  bool busy = false, sent = false, failed = false;
  Future<List<RowData>> _load() async => _rows(
    await db.rpc(
      'marketplace_reviews_for',
      params: {'p_student': widget.student, 'p_org': widget.school['org_id']},
    ),
  );
  Future<void> _apply() async {
    if (busy || sent) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await db.rpc(
        'request_marketplace_join',
        params: {'p_student': widget.student, 'p_org': widget.school['org_id']},
      );
      if (mounted) setState(() => sent = true);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context), school = widget.school;
    final locale = Localizations.localeOf(context).toString();
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(back: true, title: school['name'] as String),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(MadrasaSpace.lg),
                children: [
                  Text(school['description'] as String),
                  const SizedBox(height: 12),
                  Text(
                    '${_money(school['rate_minor'] as int, school['currency'] as String, locale)} ${l.monthly}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    [
                      school['country'],
                      ...(school['languages'] as List),
                      ...(school['tracks'] as List).map(
                        (track) => switch (track) {
                          'reading' => l.reading,
                          'hifz' => l.hifz,
                          'both' => l.both,
                          _ => l.track,
                        },
                      ),
                    ].join(' · '),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy || sent ? null : _apply,
                    child: Text(sent ? l.requested : l.apply),
                  ),
                  if (failed) Text(l.actionFailed),
                  const SizedBox(height: 24),
                  Text(
                    l.reviews,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  FutureBuilder<List<RowData>>(
                    future: reviews,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return TextButton(
                          onPressed: () => setState(() {
                            reviews = _load();
                          }),
                          child: Text(l.retry),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.data!.isEmpty) return Text(l.noReviews);
                      return Column(
                        children: [
                          for (final r in snapshot.data!)
                            ListTile(
                              title: Text('${r['rating']} / 5'),
                              subtitle: Text(r['body'] as String),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({
    required this.student,
    required this.org,
    required this.client,
  });
  final SupabaseClient client;
  final String student, org;
  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final body = TextEditingController();
  int rating = 5;
  bool busy = false, failed = false;
  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy || body.text.trim().isEmpty) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await widget.client.rpc(
        'write_marketplace_review',
        params: {
          'p_student': widget.student,
          'p_org': widget.org,
          'p_rating': rating,
          'p_body': body.text.trim(),
        },
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    return AlertDialog(
      title: Text(l.writeReview),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.reviewHelp),
            DropdownButtonFormField<int>(
              initialValue: rating,
              decoration: InputDecoration(labelText: l.rating),
              items: [
                for (var n = 1; n <= 5; n++)
                  DropdownMenuItem(value: n, child: Text('$n / 5')),
              ],
              onChanged: (value) => setState(() => rating = value!),
            ),
            TextField(
              controller: body,
              maxLength: 2000,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l.review),
            ),
            if (failed) Text(l.reviewUnavailable),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: busy || body.text.trim().isEmpty ? null : _save,
          child: Text(l.sendReview),
        ),
      ],
    );
  }
}

class _StaffMarketplace extends StatefulWidget {
  const _StaffMarketplace({required this.admin, required this.client});
  final SupabaseClient client;
  final bool admin;
  @override
  State<_StaffMarketplace> createState() => _StaffMarketplaceState();
}

class _StaffMarketplaceState extends State<_StaffMarketplace> {
  SupabaseClient get db => widget.client;
  final requests = GlobalKey<RequestListState<List<RowData>>>();
  bool busy = false;
  Future<List<RowData>> _load() async =>
      _rows(await db.rpc('marketplace_requests_for_org'));
  Future<void> _reviewRequest(RowData request, bool accept) async {
    if (busy) return;
    final l = MarketplaceStrings.of(context);
    setState(() => busy = true);
    try {
      String? teacher;
      if (accept) {
        final staff = _rows(await db.rpc('teaching_staff'));
        if (!mounted) return;
        if (staff.isEmpty) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.noStaff)));
          return;
        }
        teacher = await showDialog<String>(
          context: context,
          builder: (dialog) => SimpleDialog(
            title: Text(l.chooseTeacher),
            children: [
              for (final member in staff)
                SimpleDialogOption(
                  onPressed: () =>
                      Navigator.pop(dialog, member['id'] as String),
                  child: Text(member['full_name'] as String),
                ),
            ],
          ),
        );
        if (teacher == null || !mounted) return;
      }
      await db.rpc(
        'review_marketplace_request',
        params: {
          'p_request': request['id'],
          'p_teacher': teacher,
          'p_accept': accept,
        },
      );
      if (mounted) {
        requests.currentState?.refresh();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.actionFailed)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(back: true, title: l.requests),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(MadrasaSpace.lg),
                children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            OnboardingForm(mode: SetupMode.pupil, client: db),
                      ),
                    ),
                    label: Text(AppLocalizations.of(context)!.invitePupil),
                  ),
                  const SizedBox(height: 12),
                  if (widget.admin) ...[
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => _ListingEditor(client: db),
                        ),
                      ),
                      child: Text(l.listing),
                    ),
                    const SizedBox(height: 20),
                  ],
                  RequestList<List<RowData>>(
                    key: requests,
                    load: _load,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return TextButton(
                          onPressed: () => requests.currentState?.refresh(),
                          child: Text(l.retry),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.data!.isEmpty) return Text(l.noRequests);
                      return Column(
                        children: [
                          for (final request in snapshot.data!)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      request['student_name'] as String,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        TextButton(
                                          onPressed: busy
                                              ? null
                                              : () => _reviewRequest(
                                                  request,
                                                  false,
                                                ),
                                          child: Text(l.decline),
                                        ),
                                        FilledButton(
                                          onPressed: busy
                                              ? null
                                              : () => _reviewRequest(
                                                  request,
                                                  true,
                                                ),
                                          child: Text(l.accept),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingEditor extends StatefulWidget {
  const _ListingEditor({required this.client});
  final SupabaseClient client;
  @override
  State<_ListingEditor> createState() => _ListingEditorState();
}

class _ListingEditorState extends State<_ListingEditor> {
  SupabaseClient get db => widget.client;
  final description = TextEditingController(),
      rate = TextEditingController(),
      currency = TextEditingController(text: 'GBP');
  bool published = false, loading = true, failed = false, busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final entries = _rows(await db.rpc('my_madrasa_listing'));
      if (!mounted) return;
      if (entries.isNotEmpty) {
        final row = entries.single;
        description.text = row['description'] as String;
        currency.text = row['currency'] as String;
        final decimals =
            NumberFormat.simpleCurrency(name: currency.text).decimalDigits ?? 2;
        rate.text = ((row['rate_minor'] as int) / math.pow(10, decimals))
            .toStringAsFixed(decimals);
        published = row['published'] as bool;
      }
      setState(() => loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    description.dispose();
    rate.dispose();
    currency.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    final l = MarketplaceStrings.of(context),
        code = currency.text.trim().toUpperCase();
    final amount = double.tryParse(rate.text.trim());
    final decimals = NumberFormat.simpleCurrency(name: code).decimalDigits ?? 2;
    final scaled = amount == null
        ? double.nan
        : amount * math.pow(10, decimals);
    if (description.text.trim().isEmpty ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(code) ||
        amount == null ||
        !scaled.isFinite ||
        scaled < 0 ||
        scaled > 2147483647 ||
        (scaled - scaled.round()).abs() > .000001) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.invalidListing)));
      return;
    }
    setState(() => busy = true);
    try {
      await db.rpc(
        'publish_madrasa_listing',
        params: {
          'p_description': description.text.trim(),
          'p_rate_minor': scaled.round(),
          'p_currency': code,
          'p_published': published,
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.saved)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.actionFailed)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(back: true, title: l.listing),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : failed
                  ? Center(
                      child: TextButton(onPressed: _load, child: Text(l.retry)),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(MadrasaSpace.lg),
                      children: [
                        TextField(
                          controller: description,
                          maxLength: 4000,
                          maxLines: 4,
                          decoration: InputDecoration(labelText: l.description),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: rate,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(labelText: l.rate),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: currency,
                          maxLength: 3,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(labelText: l.currency),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l.published),
                          value: published,
                          onChanged: busy
                              ? null
                              : (value) => setState(() => published = value),
                        ),
                        FilledButton(
                          onPressed: busy ? null : _save,
                          child: Text(l.save),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import '../core/side_notice.dart';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/request_list.dart';
import '../auth/onboarding.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../l10n/marketplace_strings.dart';
import '../l10n/family_marketplace_strings.dart';
import 'provider_profile.dart';
import 'provider_price.dart';
import 'provider_reviews.dart';
import '../l10n/app_localizations.dart';
import '../parent/leave_screen.dart';
import 'provider_editor.dart';
import '../models/models.dart';

class MarketplaceScreen extends StatelessWidget {
  const MarketplaceScreen({
    super.key,
    required this.role,
    this.client,
    this.initialStudentId,
    this.embedded = false,
  });
  final UserRole role;
  final bool embedded;
  final SupabaseClient? client;
  final String? initialStudentId;

  @override
  Widget build(BuildContext context) =>
      role == UserRole.parent || role == UserRole.student
      ? _FamilyMarketplace(
          parent: role == UserRole.parent,
          client: client ?? Supabase.instance.client,
          initialStudentId: initialStudentId,
          embedded: embedded,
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

String _requestStatus(MarketplaceStrings l, String value) => switch (value) {
  'pending' => l.pending,
  'accepted' => l.accepted,
  'declined' => l.declined,
  _ => l.cancelled,
};

String? _requestedOffer(BuildContext context, RowData request) {
  final name = request['programme_title'] as String?;
  final rate = request['rate_minor'] as int?;
  final currency = request['currency'] as String?;
  if (rate == null || currency == null) return name;
  final price = formatProviderPrice(
    request,
    Localizations.localeOf(context).toString(),
  );
  return [
    ?name,
    '$price ${MarketplaceStrings.of(context).monthly}',
  ].join(' · ');
}

class _FamilyMarketplace extends StatefulWidget {
  const _FamilyMarketplace({
    required this.parent,
    required this.embedded,
    required this.client,
    this.initialStudentId,
  });
  final bool parent, embedded;
  final SupabaseClient client;
  final String? initialStudentId;
  @override
  State<_FamilyMarketplace> createState() => _FamilyMarketplaceState();
}

class _FamilyMarketplaceState extends State<_FamilyMarketplace> {
  SupabaseClient get db => widget.client;
  List<RowData>? pupils;
  List<RowData> requests = [], enrolments = [], history = [];
  late Future<List<RowData>> directory = _profiles();
  Future<List<RowData>> _profiles() async {
    final rows = _rows(await db.rpc('browse_provider_profiles'));
    unawaited(_loadRatings(rows));
    return rows;
  }

  /// Average rating and review count for each listed provider.
  Map<String, ReviewSummary> ratings = {};
  String kind = 'all', sort = 'top';
  final Set<String> tracks = {};
  Timer? poll;
  int beat = 0;

  Future<void> _loadRatings(List<RowData> rows) async {
    final found = <String, ReviewSummary>{};
    await Future.wait([
      for (final row in rows)
        () async {
          try {
            found[row['org_id'] as String] = ReviewSummary(
              _rows(
                await db.rpc(
                  'provider_profile_reviews',
                  params: {'p_org': row['org_id']},
                ),
              ),
            );
          } on Object {
            // A provider without a readable rating is still listed.
          }
        }(),
    ]);
    if (mounted && found.isNotEmpty) {
      setState(() => ratings = {...ratings, ...found});
    }
  }

  /// Keeps the directory, ratings and request statuses current without a spinner.
  Future<void> _refreshQuietly() async {
    if (opening || ModalRoute.of(context)?.isCurrent == false) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    try {
      final rows = _rows(await db.rpc('browse_provider_profiles'));
      if (!mounted) return;
      setState(() {
        directory = Future.value(rows);
        beat++;
      });
      await _loadRatings(rows);
      final student = selected;
      if (widget.parent && student != null && !loading && !failed) {
        final turn = generation;
        final mine = _rows(
          await db.rpc(
            'my_marketplace_requests',
            params: {'p_student': student},
          ),
        );
        if (mounted && turn == generation) setState(() => requests = mine);
      }
    } on Object {
      // The next tick tries again; what is on screen stays.
    }
  }

  List<RowData> _visible(List<RowData> all) {
    final list = [
      for (final p in all)
        if ((kind == 'all' || p['kind'] == kind) &&
            (tracks.isEmpty ||
                List<String>.from(
                  p['tracks'] as List? ?? [],
                ).any((t) => t == 'both' || tracks.contains(t))))
          p,
    ];
    double average(RowData p) => ratings[p['org_id']]?.average ?? 0;
    int count(RowData p) => ratings[p['org_id']]?.total ?? 0;
    int byName(RowData a, RowData b) =>
        (a['name'] as String).compareTo(b['name'] as String);
    list.sort(
      (a, b) => switch (sort) {
        'top' => switch (average(b).compareTo(average(a))) {
          0 => switch (count(b).compareTo(count(a))) {
            0 => byName(a, b),
            final n => n,
          },
          final n => n,
        },
        'reviews' => switch (count(b).compareTo(count(a))) {
          0 => byName(a, b),
          final n => n,
        },
        'price' => switch (((a['rate_minor'] as num?) ?? 0).compareTo(
          (b['rate_minor'] as num?) ?? 0,
        )) {
          0 => byName(a, b),
          final n => n,
        },
        _ => byName(a, b),
      },
    );
    return list;
  }

  String? selected;
  bool loading = true, failed = false, opening = false;
  Future<void>? familyLoad;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    selected = widget.initialStudentId;
    if (widget.parent) familyLoad = _loadPupils();
    poll = Timer.periodic(const Duration(seconds: 8), (_) => _refreshQuietly());
  }

  @override
  void dispose() {
    poll?.cancel();
    super.dispose();
  }

  Future<void> _loadPupils({String? select}) async {
    setState(() => loading = true);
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
            .select('org_id,ended_at,organisations(name)')
            .eq('student_id', student),
      );
      final myRequests = _rows(
        await db.rpc('my_marketplace_requests', params: {'p_student': student}),
      );
      if (!mounted || request != generation) return;
      setState(() {
        enrolments = links;
        history = teachingHistory;
        requests = myRequests;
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
    if (id != null && mounted) await (familyLoad = _loadPupils(select: id));
  }

  Future<void> _school(RowData school) async {
    if (opening) return;
    opening = true;
    if (widget.parent && loading) await familyLoad;
    if (!mounted) return;
    final pupil = pupils?.where((p) => p['id'] == selected).firstOrNull;
    final enrolled =
        enrolments.isNotEmpty || history.any((a) => a['ended_at'] == null);
    final pending = requests
        .where(
          (r) => r['org_id'] == school['org_id'] && r['status'] == 'pending',
        )
        .firstOrNull;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SchoolDetail(
          school: school,
          client: db,
          parent: widget.parent,
          pupil: pupil,
          enrolled: enrolled,
          pending: pending,
          eligibilityKnown: !loading && !failed,
        ),
      ),
    );
    opening = false;
    if (mounted && widget.parent) await (familyLoad = _loadPupils());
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
    if (mounted) await (familyLoad = _loadSelected());
  }

  Future<void> _review(String org) async {
    if (selected == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _ReviewDialog(student: selected!, org: org, client: db),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    final copy = FamilyMarketplaceStrings.of(context);
    final locale = Localizations.localeOf(context).toString();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.embedded)
                  ScreenHeader(back: true, title: copy.title),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      setState(() => directory = _profiles());
                      if (widget.parent) await (familyLoad = _loadPupils());
                      await directory.catchError((Object _) => <RowData>[]);
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(MadrasaSpace.lg),
                      children: [
                        if (widget.parent && pupils?.isNotEmpty == true) ...[
                          DropdownButtonFormField<String>(
                            key: ValueKey(selected),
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
                              familyLoad = _loadSelected();
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        FutureBuilder<List<RowData>>(
                          future: directory,
                          builder: (context, snap) {
                            if (snap.hasError) {
                              return Column(
                                children: [
                                  Text(l.loadFailed),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => directory = _profiles()),
                                    child: Text(l.retry),
                                  ),
                                ],
                              );
                            }
                            if (!snap.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final everyone = snap.requireData;
                            if (everyone.isEmpty) return Text(copy.empty);
                            final providers = _visible(everyone);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    for (final (value, label) in [
                                      ('all', l.all),
                                      ('madrasa', l.madrasas),
                                      ('individual', l.teachers),
                                    ])
                                      ChoiceChip(
                                        label: Text(label),
                                        selected: kind == value,
                                        onSelected: (_) =>
                                            setState(() => kind = value),
                                      ),
                                    for (final (value, label) in [
                                      ('reading', l.reading),
                                      ('hifz', l.hifz),
                                    ])
                                      FilterChip(
                                        label: Text(label),
                                        selected: tracks.contains(value),
                                        onSelected: (on) => setState(
                                          () => on
                                              ? tracks.add(value)
                                              : tracks.remove(value),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    LiveBadge(beat: beat),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        l.profileCount(providers.length),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: context.colors.ink3,
                                            ),
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: l.sortBy,
                                      initialValue: sort,
                                      onSelected: (value) =>
                                          setState(() => sort = value),
                                      itemBuilder: (_) => [
                                        for (final (value, label) in [
                                          ('top', l.topRated),
                                          ('reviews', l.mostReviewed),
                                          ('price', l.lowestPrice),
                                          ('name', l.byName),
                                        ])
                                          PopupMenuItem(
                                            value: value,
                                            child: Text(label),
                                          ),
                                      ],
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                          horizontal: 4,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.sort, size: 18),
                                            const SizedBox(width: 6),
                                            Text(switch (sort) {
                                              'top' => l.topRated,
                                              'reviews' => l.mostReviewed,
                                              'price' => l.lowestPrice,
                                              _ => l.byName,
                                            }),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if (providers.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 24,
                                    ),
                                    child: Text(l.noMatches),
                                  ),
                                AnimatedSwitcher(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : MadrasaMotion.standard,
                                  child: Column(
                                    key: ValueKey(
                                      '$kind|$sort|${tracks.join()}|${providers.map((p) => p['org_id']).join()}',
                                    ),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final provider in providers)
                                        _ProviderCard(
                                          provider: provider,
                                          summary: ratings[provider['org_id']],
                                          kindLabel:
                                              provider['kind'] == 'individual'
                                              ? copy.teacher
                                              : copy.madrasa,
                                          price: formatProviderPrice(
                                            provider,
                                            locale,
                                          ),
                                          onTap: () => _school(provider),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        if (widget.parent) ...[
                          const SizedBox(height: 16),
                          if (failed) ...[
                            Text(l.loadFailed),
                            TextButton(
                              onPressed: () => familyLoad = _loadPupils(),
                              child: Text(l.retry),
                            ),
                          ] else if (!loading) ...[
                            if (enrolments.isNotEmpty) ...[
                              Text(copy.enrolled),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: OutlinedButton(
                                  onPressed: _manageEnrolment,
                                  child: Text(
                                    AppLocalizations.of(context)!.leaveTitle,
                                  ),
                                ),
                              ),
                            ],
                            if (pupils?.isEmpty == true) Text(copy.needsPupil),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton.icon(
                                onPressed: _newPupil,
                                icon: const Icon(Icons.person_add_outlined),
                                label: Text(l.addPupil),
                              ),
                            ),
                            if (history.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                l.writeReview,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              for (final id
                                  in history
                                      .map((h) => h['org_id'] as String)
                                      .toSet())
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton(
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
                                ),
                            ],
                            if (requests.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                l.myRequests,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              FutureBuilder<List<RowData>>(
                                future: directory,
                                builder: (context, snap) => Column(
                                  children: [
                                    for (final request in requests)
                                      ListTile(
                                        title: Text(
                                          snap.data
                                                      ?.where(
                                                        (p) =>
                                                            p['org_id'] ==
                                                            request['org_id'],
                                                      )
                                                      .firstOrNull?['name']
                                                  as String? ??
                                              l.requests,
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _requestStatus(
                                                l,
                                                request['status'] as String,
                                              ),
                                            ),
                                            if (_requestedOffer(
                                                  context,
                                                  request,
                                                )
                                                case final String summary)
                                              Text(summary),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.provider,
    required this.summary,
    required this.kindLabel,
    required this.price,
    required this.onTap,
  });
  final RowData provider;
  final ReviewSummary? summary;
  final String kindLabel, price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = MarketplaceStrings.of(context);
    final text = Theme.of(context).textTheme;
    final individual = provider['kind'] == 'individual';
    final country = provider['country'] as String? ?? '';
    final about = provider['description'] as String? ?? '';
    final offered = [
      for (final t in List<String>.from(provider['tracks'] as List? ?? []))
        switch (t) {
          'reading' => l.reading,
          'hifz' => l.hifz,
          'both' => l.both,
          _ => t,
        },
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MadrasaRadius.card),
          side: BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(MadrasaSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProviderAvatar(
                      photo: provider['photo_url'] as String?,
                      individual: individual,
                      name: provider['name'] as String? ?? '',
                    ),
                    const SizedBox(width: MadrasaSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  provider['name'] as String,
                                  style: text.titleMedium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (individual && provider['verified'] == true)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 6,
                                  ),
                                  child: Tooltip(
                                    message: l.checked,
                                    child: Icon(
                                      Icons.verified_outlined,
                                      size: 18,
                                      color: c.accent,
                                      semanticLabel: l.checked,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            [
                              kindLabel,
                              if (country.isNotEmpty) country,
                              ...offered,
                            ].join(' · '),
                            style: text.bodySmall?.copyWith(color: c.ink3),
                          ),
                          const SizedBox(height: 4),
                          RatingLine(summary: summary),
                        ],
                      ),
                    ),
                    const SizedBox(width: MadrasaSpace.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          price,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l.monthly,
                          style: text.bodySmall?.copyWith(color: c.ink3),
                        ),
                      ],
                    ),
                  ],
                ),
                if (about.isNotEmpty) ...[
                  const SizedBox(height: MadrasaSpace.sm),
                  Text(
                    about,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: c.ink2),
                  ),
                ],
              ],
            ),
          ),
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
    required this.school,
    required this.client,
    required this.parent,
    required this.pupil,
    required this.enrolled,
    required this.pending,
    required this.eligibilityKnown,
  });
  final SupabaseClient client;
  final RowData school;
  final RowData? pupil;
  final bool parent, enrolled, eligibilityKnown;
  final RowData? pending;
  @override
  State<_SchoolDetail> createState() => _SchoolDetailState();
}

class _SchoolDetailState extends State<_SchoolDetail> {
  late Future<List<RowData>> reviews = _loadReviews();
  bool busy = false, sent = false, failed = false;
  String? selectedProgramme;
  RowData? submittedOffer;

  /// The newest state of this family's request here, kept current while the page is open.
  RowData? liveRequest;
  Timer? poll;
  int beat = 0;
  @override
  void initState() {
    super.initState();
    _recordView();
    poll = Timer.periodic(const Duration(seconds: 6), (_) => _refreshQuietly());
  }

  @override
  void dispose() {
    poll?.cancel();
    super.dispose();
  }

  /// New reviews and the provider's answer to a request appear without leaving the page.
  Future<void> _refreshQuietly() async {
    if (busy || ModalRoute.of(context)?.isCurrent == false) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    try {
      final latest = await _loadReviews();
      if (!mounted) return;
      setState(() {
        reviews = Future.value(latest);
        beat++;
      });
      final pupil = widget.pupil;
      final asked = submittedOffer ?? widget.pending;
      if (widget.parent && pupil != null && asked != null) {
        final mine = _rows(
          await widget.client.rpc(
            'my_marketplace_requests',
            params: {'p_student': pupil['id']},
          ),
        );
        final now = mine.where((row) => row['id'] == asked['id']).firstOrNull;
        if (mounted && now != null) setState(() => liveRequest = now);
      }
    } on Object {
      // The next tick tries again; what is on screen stays.
    }
  }

  Future<void> _recordView() async {
    try {
      await widget.client.rpc(
        'record_provider_view',
        params: {'p_org': widget.school['org_id']},
      );
    } on Exception {
      // Counting a view must never keep a family from reading the profile.
    }
  }

  Future<List<RowData>> _loadReviews() async => _rows(
    await widget.client.rpc(
      'provider_profile_reviews',
      params: {'p_org': widget.school['org_id']},
    ),
  );

  Future<void> _apply() async {
    if (busy ||
        sent ||
        !widget.parent ||
        widget.enrolled ||
        widget.pending != null ||
        !widget.eligibilityKnown ||
        widget.pupil == null) {
      return;
    }
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final programmeId = selectedProgramme;
      final requestId = await widget.client.rpc(
        programmeId == null
            ? 'request_marketplace_join'
            : 'request_marketplace_programme',
        params: {
          'p_student': widget.pupil!['id'],
          'p_org': widget.school['org_id'],
          'p_programme': ?programmeId,
        },
      );
      if (!mounted) return;
      setState(() => sent = true);
      // Read the accepted price snapshot; the provider may have edited its price
      // between the family opening the detail and submitting the request.
      try {
        final mine = _rows(
          await widget.client.rpc(
            'my_marketplace_requests',
            params: {'p_student': widget.pupil!['id']},
          ),
        );
        final submitted = mine
            .where((row) => row['id'] == requestId)
            .firstOrNull;
        if (mounted) setState(() => submittedOffer = submitted);
      } on Exception {
        // The request has been saved. Reopening the directory loads the receipt.
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    final copy = FamilyMarketplaceStrings.of(context);
    final pupil = widget.pupil;
    final requested = sent || widget.pending != null;
    final receipt = liveRequest ?? submittedOffer ?? widget.pending;
    final answer = receipt?['status'] as String?;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(back: true, title: copy.title),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(MadrasaSpace.lg),
                    children: [
                      ProviderProfileBody(
                        profile: widget.school,
                        selectedProgramme: selectedProgramme,
                        onProgrammeChanged:
                            widget.parent &&
                                widget.eligibilityKnown &&
                                pupil != null &&
                                !widget.enrolled &&
                                !requested &&
                                !busy
                            ? (id) => setState(() => selectedProgramme = id)
                            : null,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.reviews,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          LiveBadge(beat: beat),
                        ],
                      ),
                      const SizedBox(height: MadrasaSpace.sm),
                      FutureBuilder<List<RowData>>(
                        future: reviews,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return TextButton(
                              onPressed: () =>
                                  setState(() => reviews = _loadReviews()),
                              child: Text(l.retry),
                            );
                          }
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snapshot.requireData.isEmpty) {
                            return Text(l.noReviews);
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ReviewSummaryCard(
                                summary: ReviewSummary(snapshot.requireData),
                              ),
                              for (final r in snapshot.requireData)
                                ReviewCard(
                                  key: ValueKey(
                                    '${r['created_at']}|${r['body']}',
                                  ),
                                  review: r,
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                if (widget.parent)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (failed) Text(l.actionFailed),
                        if (receipt != null)
                          if (_requestedOffer(context, receipt)
                              case final String summary)
                            Text(summary),
                        if (answer != null && answer != 'pending')
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              _requestStatus(l, answer),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: context.colors.accent),
                            ),
                          ),
                        if (!widget.eligibilityKnown)
                          Text(l.loadFailed)
                        else if (widget.enrolled)
                          Text(copy.enrolled)
                        else if (pupil == null)
                          Text(copy.needsPupil)
                        else
                          FilledButton(
                            onPressed: busy || requested ? null : _apply,
                            child: Text(
                              requested
                                  ? l.requested
                                  : copy.requestFor(
                                      pupil['full_name'] as String,
                                    ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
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
          showSideNotice(context, l.noStaff);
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
        showSideNotice(context, l.actionFailed);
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
                  ProviderEditorLink(client: db),
                  const SizedBox(height: 16),
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: LiveBadge(),
                  ),
                  const SizedBox(height: 8),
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
                                    if (_requestedOffer(context, request)
                                        case final String summary)
                                      Text(summary),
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

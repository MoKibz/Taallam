import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/profile_card.dart';
import '../core/theme.dart';
import '../l10n/provider_profile_strings.dart';
import 'teaching_sample.dart';

/// The same public fields appear in the family view and the provider's preview.
class ProviderProfileBody extends StatelessWidget {
  const ProviderProfileBody({super.key, required this.profile});
  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final l = ProviderProfileStrings.of(context);
    final individual = profile['kind'] == 'individual';
    final type = individual ? l.individual : l.madrasa;
    final country = profile['country'] as String? ?? '';
    final name = profile['name'] as String? ?? '';
    final lesson = profile['lesson_details'] as String? ?? '';
    final sample = profile['video_url'] as String? ?? '';
    final about = profile['description'] as String? ?? '';
    final qualifications = profile['qualifications'] as String? ?? '';
    final languages = List<String>.from(profile['languages'] as List? ?? []);
    final tracks = List<String>.from(profile['tracks'] as List? ?? []).map(
      (t) => switch (t) {
        'reading' => l.reading,
        'hifz' => l.hifz,
        'both' => l.both,
        _ => t,
      },
    );
    final format = NumberFormat.simpleCurrency(
      name: profile['currency'] as String? ?? 'GBP',
      locale: Localizations.localeOf(context).toString(),
    );
    final monthlyPrice = format.format(
      (profile['rate_minor'] as int? ?? 0) /
          math.pow(10, format.decimalDigits ?? 2),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCard(
          name: name,
          detail: [type, if (country.isNotEmpty) country].join(' · '),
          avatar: CircleAvatar(
            backgroundColor: context.colors.secondSoft,
            foregroundColor: context.colors.second,
            child: Icon(
              individual ? Icons.person_outline_rounded : Icons.mosque_outlined,
            ),
          ),
        ),
        if (languages.isNotEmpty || tracks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final value in {...languages, ...tracks})
                  Chip(label: Text(value)),
              ],
            ),
          ),
        Card(
          margin: const EdgeInsets.symmetric(vertical: 16),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$monthlyPrice ${l.everyMonth}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (lesson.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(lesson),
                ],
              ],
            ),
          ),
        ),
        if (sample.isNotEmpty) ...[
          Text(
            l.teachingSample,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TeachingSample(source: sample),
          const SizedBox(height: 20),
        ],
        if (about.isNotEmpty) ...[
          Text(l.teaching, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(about),
        ],
        if (qualifications.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            individual ? l.teacherQualifications : l.schoolQualifications,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(qualifications),
        ],
      ],
    );
  }
}

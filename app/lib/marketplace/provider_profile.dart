import 'package:flutter/material.dart';

import '../core/profile_card.dart';
import '../core/avatars.dart';
import '../core/theme.dart';
import '../l10n/provider_profile_strings.dart';
import 'teaching_sample.dart';
import 'provider_price.dart';

/// The same public fields appear in the family view and the provider's preview.
class ProviderProfileBody extends StatelessWidget {
  const ProviderProfileBody({
    super.key,
    required this.profile,
    this.selectedProgramme,
    this.onProgrammeChanged,
  });
  final String? selectedProgramme;
  final ValueChanged<String?>? onProgrammeChanged;
  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final l = ProviderProfileStrings.of(context);
    final individual = profile['kind'] == 'individual';
    final type = individual ? l.individual : l.madrasa;
    final country = profile['country'] as String? ?? '';
    final name = profile['name'] as String? ?? '';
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
    final programmes = List<Map<String, dynamic>>.from(
      profile['programmes'] as List? ?? [],
    );
    final choose = programmes.isNotEmpty ? onProgrammeChanged : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCard(
          name: name,
          detail: [type, if (country.isNotEmpty) country].join(' · '),
          avatar: ProviderAvatar(
            photo: profile['photo_url'] as String?,
            individual: individual,
            name: name,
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
        const SizedBox(height: 16),
        _OfferCard(
          offer: profile,
          selected: selectedProgramme == null,
          choose: choose == null ? null : () => choose(null),
        ),
        const SizedBox(height: 16),
        if (sample.isNotEmpty) ...[
          Text(
            l.teachingSample,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TeachingSample(source: sample),
          const SizedBox(height: 20),
        ],
        if (programmes.isNotEmpty) ...[
          Text(l.programmes, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final programme in programmes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _OfferCard(
                offer: programme,
                selected: selectedProgramme == programme['id'],
                choose: choose == null
                    ? null
                    : () => choose(programme['id'] as String),
              ),
            ),
          const SizedBox(height: 8),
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

class ProviderAvatar extends StatelessWidget {
  const ProviderAvatar({
    super.key,
    required this.photo,
    required this.individual,
    this.name = '',
  });
  final String? photo;
  final bool individual;

  /// Used for initials when an independent teacher has no photo.
  final String name;
  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(photo ?? '');
    final icon = Icon(Icons.mosque_outlined, color: context.colors.second);
    final valid =
        url != null &&
        url.scheme == 'https' &&
        url.host.isNotEmpty &&
        url.userInfo.isEmpty;
    if (individual && !valid && name.trim().isNotEmpty) {
      // Initials from the teacher's own name, not from the title in front of it.
      final own = name.trim().replaceFirst(
        RegExp(r'^(Ustadha?|Shaykha?|Sheikha?|Qari|Qaria|Hafiz|Hafiza)\s+'),
        '',
      );
      return ExcludeSemantics(child: ParentAvatar(name: own));
    }
    if (individual) {
      return ExcludeSemantics(
        child: TeacherAvatar(name: '', photoUrl: valid ? photo : null),
      );
    }
    return CircleAvatar(
      backgroundColor: context.colors.secondSoft,
      child: valid
          ? ClipOval(
              child: Image.network(
                url.toString(),
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, error, stack) => icon,
              ),
            )
          : icon,
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.selected, this.choose});
  final Map<String, dynamic> offer;
  final bool selected;
  final VoidCallback? choose;
  @override
  Widget build(BuildContext context) {
    final l = ProviderProfileStrings.of(context);
    final title = offer['title'] as String?;
    final details = offer['lesson_details'] as String? ?? '';
    final monthly = formatProviderPrice(
      offer,
      Localizations.localeOf(context).toString(),
    );
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: choose == null ? null : selected,
      button: choose != null,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: choose,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null) Text(title, style: text.titleMedium),
                      Text(
                        '$monthly ${l.everyMonth}',
                        style: title == null ? text.titleLarge : text.bodyLarge,
                      ),
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(details),
                      ],
                    ],
                  ),
                ),
                if (choose != null)
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected
                        ? context.colors.accent
                        : context.colors.ink3,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../l10n/marketplace_strings.dart';

/// What a provider's reviews add up to: the average, how many, and how many of each rating.
class ReviewSummary {
  ReviewSummary(Iterable<Map<String, dynamic>> reviews)
    : counts = List<int>.filled(5, 0) {
    for (final review in reviews) {
      final rating = (review['rating'] as num?)?.toInt();
      if (rating == null || rating < 1 || rating > 5) continue;
      counts[rating - 1]++;
    }
  }

  /// `counts[0]` is the number of one-star reviews, `counts[4]` of five-star.
  final List<int> counts;
  int get total => counts.fold(0, (sum, n) => sum + n);
  double get average {
    if (total == 0) return 0;
    var sum = 0;
    for (var i = 0; i < 5; i++) {
      sum += counts[i] * (i + 1);
    }
    return sum / total;
  }
}

Duration _grow(BuildContext context) =>
    Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 500);

/// Five stars, filled to the nearest half.
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 16});
  final double rating;
  final double size;
  @override
  Widget build(BuildContext context) {
    final colour = context.colors.second;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              rating >= i - .25
                  ? Icons.star_rounded
                  : rating >= i - .75
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
              size: size,
              color: colour,
            ),
        ],
      ),
    );
  }
}

/// "4.7 ★★★★★ (7)" on one line, or "No reviews yet".
class RatingLine extends StatelessWidget {
  const RatingLine({super.key, required this.summary});
  final ReviewSummary? summary;
  @override
  Widget build(BuildContext context) {
    final l = MarketplaceStrings.of(context);
    final text = Theme.of(context).textTheme.bodySmall;
    final s = summary;
    if (s == null) return const SizedBox(height: 18);
    if (s.total == 0) {
      return Text(
        l.noReviews,
        style: text?.copyWith(color: context.colors.ink3),
      );
    }
    return Semantics(
      label: l.ratingSummary(s.average.toStringAsFixed(1), s.total),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ExcludeSemantics(
            child: Text(
              s.average.toStringAsFixed(1),
              style: text?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colors.ink,
              ),
            ),
          ),
          const SizedBox(width: 4),
          StarRating(rating: s.average, size: 15),
          const SizedBox(width: 4),
          ExcludeSemantics(
            child: Text(
              '(${s.total})',
              style: text?.copyWith(color: context.colors.ink3),
            ),
          ),
        ],
      ),
    );
  }
}

/// The large average with a bar for each rating.
class ReviewSummaryCard extends StatelessWidget {
  const ReviewSummaryCard({super.key, required this.summary});
  final ReviewSummary summary;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = MarketplaceStrings.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(MadrasaSpace.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(MadrasaRadius.card),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Semantics(
            label: l.ratingSummary(
              summary.average.toStringAsFixed(1),
              summary.total,
            ),
            child: ExcludeSemantics(
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: summary.average),
                    duration: _grow(context),
                    curve: MadrasaMotion.enterCurve,
                    builder: (context, value, _) => Text(
                      value.toStringAsFixed(1),
                      style: text.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  StarRating(rating: summary.average, size: 18),
                  const SizedBox(height: 4),
                  Text(
                    l.reviewCount(summary.total),
                    style: text.bodySmall?.copyWith(color: c.ink3),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: MadrasaSpace.xl),
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                children: [
                  for (var stars = 5; stars >= 1; stars--)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 14,
                            child: Text('$stars', style: text.bodySmall),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(
                                  end: summary.total == 0
                                      ? 0
                                      : summary.counts[stars - 1] /
                                            summary.total,
                                ),
                                duration: _grow(context),
                                curve: MadrasaMotion.enterCurve,
                                builder: (context, value, _) =>
                                    LinearProgressIndicator(
                                      value: value,
                                      minHeight: 8,
                                      backgroundColor: c.surface2,
                                      color: c.second,
                                    ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 26,
                            child: Text(
                              '${summary.counts[stars - 1]}',
                              textAlign: TextAlign.end,
                              style: text.bodySmall?.copyWith(color: c.ink3),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One family's review. Reviews carry no name: the backend keeps the family private.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});
  final Map<String, dynamic> review;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = MarketplaceStrings.of(context);
    final text = Theme.of(context).textTheme;
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final written = DateTime.tryParse(review['created_at'] as String? ?? '');
    return Container(
      margin: const EdgeInsets.only(top: MadrasaSpace.sm),
      padding: const EdgeInsets.all(MadrasaSpace.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(MadrasaRadius.card),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                label: '${rating.toStringAsFixed(0)} / 5',
                child: StarRating(rating: rating),
              ),
              const SizedBox(width: MadrasaSpace.sm),
              Expanded(
                child: Text(
                  [
                    l.fromParent,
                    if (written != null) l.ago(written),
                  ].join(' · '),
                  style: text.bodySmall?.copyWith(color: c.ink3),
                ),
              ),
            ],
          ),
          const SizedBox(height: MadrasaSpace.sm),
          Text(review['body'] as String? ?? '', style: text.bodyMedium),
        ],
      ),
    );
  }
}

/// A small dot with a label, shown while a screen keeps itself up to date.
/// The dot pulses once each time [beat] changes, that is, each time fresh data lands.
class LiveBadge extends StatefulWidget {
  const LiveBadge({super.key, this.beat = 0});
  final int beat;
  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void _beat() {
    // A steady dot when the device asks for less motion.
    if (!MediaQuery.disableAnimationsOf(context)) pulse.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _beat();
    });
  }

  @override
  void didUpdateWidget(LiveBadge old) {
    super.didUpdateWidget(old);
    if (old.beat != widget.beat) _beat();
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const live = Color(0xff2e8b57);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulse,
            builder: (context, _) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: live,
                boxShadow: [
                  BoxShadow(
                    color: live.withValues(alpha: .45 * (1 - pulse.value)),
                    spreadRadius: 5 * pulse.value,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            MarketplaceStrings.of(context).live,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: c.ink2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

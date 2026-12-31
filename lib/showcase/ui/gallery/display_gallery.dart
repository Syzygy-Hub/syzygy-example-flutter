import 'package:flutter/material.dart' hide Badge, Chip;
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Everything that shows content.
class DisplayGallery extends StatefulWidget {
  const DisplayGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  State<DisplayGallery> createState() => _DisplayGalleryState();
}

class _DisplayGalleryState extends State<DisplayGallery> {
  static const _swatches = [
    ('Teal', Colors.teal, ColorSwatchShape.circle),
    ('Indigo', Colors.indigo, ColorSwatchShape.square),
  ];

  int _rating = 3;
  bool _hasChip = true;
  int _page = 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      StarRatingView(
        rating: _rating,
        onRatingChanged: (rating) {
          setState(() => _rating = rating);
          widget.show('StarRatingView: $rating');
        },
      ),
      Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final size in AvatarSize.values)
            Avatar(initials: 'AB', size: size),
          const AvatarGroup(avatars: ['AB', 'CD', 'EF', 'GH', 'IJ'], max: 3),
          const CountBadge(count: 7),
          const CountBadge(count: 120),
        ],
      ),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final variant in BadgeVariant.values)
            Badge(text: variant.name, variant: variant),
          const Chip(text: 'Chip'),
          if (_hasChip)
            Chip(
              text: 'Removable',
              onRemove: () {
                setState(() => _hasChip = false);
                widget.show('Chip: removed');
              },
            ),
        ],
      ),
      CardView(
        onTap: () => widget.show('CardView: tapped'),
        child: const Text('CardView: tap me'),
      ),
      const StatsCard(
        label: 'StatsCard',
        value: '12,400',
        trend: TrendDirection.up,
        trendValue: '+12%',
      ),
      SectionHeader(
        title: 'SectionHeader',
        actionLabel: 'See all',
        onActionPressed: () => widget.show('SectionHeader: see all'),
      ),
      ListRow(
        title: 'ListRow',
        subtitle: 'With a subtitle',
        leading: const Icon(Icons.star_outline),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => widget.show('ListRow: tapped'),
      ),
      const DividerLine(),
      const Accordion(
        initiallyOpenIndexes: {0},
        sections: [
          AccordionSection(title: 'Accordion', child: Text('First part')),
          AccordionSection(title: 'Second section', child: Text('More')),
        ],
      ),
      const Timeline(
        items: [
          TimelineItem(
            title: 'Timeline',
            subtitle: 'Order placed',
            timestamp: '9:00',
          ),
          TimelineItem(title: 'Shipped', timestamp: '14:30'),
        ],
      ),
      const Timeline(
        alignment: TimelineItemAlignment.trailing,
        items: [TimelineItem(title: 'On the other side')],
      ),
      SizedBox(
        height: 80,
        child: PagerView(
          onPageChanged: (page) {
            setState(() => _page = page);
            widget.show('PagerView: page ${page + 1}');
          },
          children: const [
            Center(child: Text('PagerView: swipe me')),
            Center(child: Text('Second page')),
            Center(child: Text('Third page')),
          ],
        ),
      ),
      Center(child: PageControl(pageCount: 3, currentPage: _page)),
      Row(
        spacing: AppSpacing.md,
        children: [
          for (final (name, color, shape) in _swatches)
            ColorSwatchView(
              color: color,
              shape: shape,
              label: name,
              isSelected: shape == ColorSwatchShape.circle,
            ),
        ],
      ),
    ],
  );
}

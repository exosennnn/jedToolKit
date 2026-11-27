import 'package:flutter/cupertino.dart';

import '../../core/settings/app_settings.dart';

Color jedAccent(BuildContext context) =>
    AppSettings.instance.accent.resolveFrom(context);

/// "EYEBROW / Big title / subtitle" block at the top of each page.
class HeroHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData? icon;
  final double titleSize;

  const HeroHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.icon,
    this.titleSize = 34,
  });

  @override
  Widget build(BuildContext context) {
    final accent = jedAccent(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: accent),
                const SizedBox(width: 8),
              ],
              Text(
                eyebrow.toUpperCase(),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w700,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// One row inside a [CardSection], plus how far its divider is inset.
class CardEntry {
  final Widget child;
  final double dividerInset;
  const CardEntry(this.child, {this.dividerInset = 18});
}

/// Small uppercase title + rounded card of rows + optional footer.
class CardSection extends StatelessWidget {
  final String? title;
  final List<CardEntry> entries;
  final String? footer;

  const CardSection(
      {super.key, this.title, required this.entries, this.footer});

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final sep = CupertinoColors.separator.resolveFrom(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 10),
            child: Text(
              title!.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: secondary,
              ),
            ),
          ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: CupertinoColors.secondarySystemGroupedBackground
                .resolveFrom(context),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: CupertinoColors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                entries[i].child,
                if (i != entries.length - 1)
                  Container(
                    height: 0.5,
                    margin: EdgeInsets.only(left: entries[i].dividerInset),
                    color: sep,
                  ),
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              footer!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.3,
                color: secondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Round tinted badge holding an icon (36 px).
class IconCircle extends StatelessWidget {
  final IconData icon;
  const IconCircle(this.icon, {super.key});

  @override
  Widget build(BuildContext context) {
    final accent = jedAccent(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accent.withValues(alpha: 0.1),
      ),
      child: Icon(icon, size: 16, color: accent),
    );
  }
}

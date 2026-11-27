import 'package:flutter/cupertino.dart';

import '../../core/jedui/jedui_components.dart' show JedPressable;
import '../../core/settings/app_settings.dart';
import 'about_widgets.dart';

// Port of PolicyView.swift (data models + view).

sealed class PolicyItem {
  const PolicyItem();
}

class PolicyParagraph extends PolicyItem {
  final String text;
  const PolicyParagraph(this.text);
}

class PolicyHeading extends PolicyItem {
  final String text;
  const PolicyHeading(this.text);
}

class PolicyListItem extends PolicyItem {
  final String title;
  final String? description;
  final IconData? icon;
  const PolicyListItem({required this.title, this.description, this.icon});
}

class PolicyLink extends PolicyItem {
  final String title;
  final String url;
  const PolicyLink(this.title, this.url);
}

class PolicySection {
  final String title;
  final List<PolicyItem> items;
  const PolicySection(this.title, this.items);
}

class PolicyView extends StatelessWidget {
  final IconData headerIcon;
  final String headerTitle;
  final String headerSubtitle;
  final List<PolicySection> sections;
  final List<String> footerLines;
  final ValueChanged<String> onLinkTap;

  const PolicyView({
    super.key,
    required this.headerIcon,
    required this.headerTitle,
    required this.headerSubtitle,
    required this.sections,
    required this.footerLines,
    required this.onLinkTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        final tertiary = CupertinoColors.tertiaryLabel.resolveFrom(context);
        return SingleChildScrollView(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HeroHeader(
                  eyebrow: 'Security & Transparency',
                  icon: headerIcon,
                  title: headerTitle,
                  subtitle: headerSubtitle,
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      for (final s in sections) ...[
                        CardSection(
                          title: s.title,
                          entries: [
                            for (final item in s.items)
                              CardEntry(
                                _item(context, item),
                                dividerInset: _wide(item) ? 56 : 18,
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 32),
                    child: Column(
                      children: [
                        for (var i = 0; i < footerLines.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              footerLines[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: i == 0 ? 12 : 11,
                                fontWeight:
                                    i == 0 ? FontWeight.w500 : FontWeight.w400,
                                color: tertiary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _wide(PolicyItem i) => i is PolicyListItem && i.icon != null;

  Widget _item(BuildContext context, PolicyItem item) {
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final accent = jedAccent(context);

    switch (item) {
      case PolicyParagraph(:final text):
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: secondary,
            ),
          ),
        );

      case PolicyHeading(:final text):
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: label,
            ),
          ),
        );

      case PolicyListItem(:final title, :final description, :final icon):
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              if (icon != null) ...[
                IconCircle(icon),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: label,
                      ),
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: secondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );

      case PolicyLink(:final title, :final url):
        return JedPressable(
          onTap: () => onLinkTap(url),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
                Icon(
                  CupertinoIcons.arrow_up_right,
                  size: 13,
                  color: accent.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        );
    }
  }
}

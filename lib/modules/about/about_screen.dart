import 'package:flutter/cupertino.dart';

import '../../core/jedui/jedui_components.dart' show JedPressable;
import '../../core/jedui/jedui_route.dart';
import '../../core/links/jed_links.dart';
import '../../core/settings/app_settings.dart';
import '../settings/settings_screen.dart' show kAppVersion, kAppCodename;
import 'about_widgets.dart';
import 'developers_screen.dart';
import 'privacy_policy_screen.dart';

enum _Style { subtitle, value, plain }

class _Row {
  final String title;
  final String? detail;
  final IconData? icon;
  final VoidCallback? onTap;
  final _Style style;
  const _Row(this.title,
      {this.detail, this.icon, this.onTap, this.style = _Style.plain});
}

class _Sec {
  final String title;
  final List<_Row> rows;
  final String? footer;
  const _Sec(this.title, this.rows, {this.footer});
}

/// Port of AboutView / AboutViewModel, trimmed to what exists on Android.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _githubUrl = 'https://github.com/ProtonyteTV/jedToolKit';

  List<_Sec> _sections(BuildContext context) => [
        const _Sec(
          'Core Features',
          [
            _Row('jedPhoneInfo',
                detail: 'Get a full overview of your Android device.',
                icon: CupertinoIcons.device_phone_portrait,
                style: _Style.subtitle),
            _Row('jedHWChecker',
                detail:
                    'Run essential hardware tests for components like the display, cameras, and more.',
                icon: CupertinoIcons.wrench,
                style: _Style.subtitle),
            _Row('jedBenchmark 2',
                detail:
                    'A lightweight benchmarking module designed to test CPU, Memory, and GPU.',
                icon: CupertinoIcons.speedometer,
                style: _Style.subtitle),
            _Row('jedRAMChecker',
                detail:
                    'Live memory footprint, pressure, and device memory details.',
                icon: CupertinoIcons.memories,
                style: _Style.subtitle),
            _Row('jedDiskChecker',
                detail:
                    "Accurately measure your device's storage read and write speeds.",
                icon: CupertinoIcons.folder,
                style: _Style.subtitle),
            _Row('jedPanicAnalyzer',
                detail:
                    'Parse and interpret crash history, ANR traces, and app logs from your device.',
                icon: CupertinoIcons.doc_text,
                style: _Style.subtitle),
            _Row('jedTerminal Lite',
                detail: 'A terminal interface made for jedToolKit.',
                icon: CupertinoIcons.command,
                style: _Style.subtitle),
          ],
          footer:
              'A modular diagnostics and utility suite designed for Android devices.',
        ),
        const _Sec(
          'Core System',
          [
            _Row('jedUI',
                detail:
                    "The core UI/UX experience. Powers the application's layout, navigation flow, and modular presentation shell.",
                icon: CupertinoIcons.paintbrush,
                style: _Style.subtitle),
          ],
          footer:
              'jedUI is the high-level application interface. It does not modify, replace, or extend Android.',
        ),
        const _Sec('Built With', [
          _Row('Flutter', icon: CupertinoIcons.bolt),
          _Row('Coffee', icon: CupertinoIcons.flame),
          _Row('Passion', icon: CupertinoIcons.heart),
          _Row('Music', icon: CupertinoIcons.music_note),
          _Row('A little help from my friends', icon: CupertinoIcons.person_3),
        ]),
        const _Sec('Version Information', [
          _Row('jedToolKit Version', detail: kAppVersion, style: _Style.value),
          _Row('Codename', detail: kAppCodename, style: _Style.value),
        ]),
        _Sec(
          'Links',
          [
            _Row('Meet the Team',
                icon: CupertinoIcons.person_2,
                onTap: () => Navigator.of(context).push(JedPageRoute<void>(
                    builder: (_) => const DevelopersScreen()))),
            _Row('Visit jedPlatforms Github',
                icon: CupertinoIcons.globe,
                onTap: () => JedLinks.open(context, _githubUrl)),
            _Row('View Privacy Policy',
                icon: CupertinoIcons.lock_shield,
                onTap: () => Navigator.of(context).push(JedPageRoute<void>(
                    builder: (_) => const PrivacyPolicyScreen()))),
          ],
          footer: '© 2026 jedToolKit. All rights reserved.',
        ),
      ];

  Widget _rowView(BuildContext context, _Row r) {
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final tertiary = CupertinoColors.tertiaryLabel.resolveFrom(context);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          if (r.icon != null) ...[
            IconCircle(r.icon!),
            const SizedBox(width: 14)
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: label)),
                if (r.detail != null && r.style == _Style.subtitle) ...[
                  const SizedBox(height: 3),
                  Text(r.detail!,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: secondary)),
                ],
              ],
            ),
          ),
          if (r.detail != null && r.style == _Style.value)
            Text(r.detail!,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: secondary))
          else if (r.onTap != null)
            Icon(CupertinoIcons.chevron_forward, size: 13, color: tertiary),
        ],
      ),
    );
    return r.onTap == null
        ? content
        : JedPressable(onTap: r.onTap, child: content);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        return CupertinoPageScaffold(
          backgroundColor:
              CupertinoColors.systemGroupedBackground.resolveFrom(context),
          navigationBar: const CupertinoNavigationBar(
            transitionBetweenRoutes: false,
            middle: Text('About'),
          ),
          child: SingleChildScrollView(
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const HeroHeader(
                    eyebrow: 'Application Details',
                    title: 'About',
                    subtitle:
                        'Explore the core components, modules, architecture layers, and background information powering jedToolKit.',
                  ),
                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      children: [
                        for (final s in _sections(context)) ...[
                          CardSection(
                            title: s.title,
                            footer: s.footer,
                            entries: [
                              for (final r in s.rows)
                                CardEntry(_rowView(context, r),
                                    dividerInset: r.icon != null ? 68 : 18),
                            ],
                          ),
                          const SizedBox(height: 24),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

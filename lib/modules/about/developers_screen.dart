import 'dart:typed_data';

import 'package:flutter/cupertino.dart';

import '../../core/jedui/jedui_components.dart' show JedPressable;
import '../../core/profile/user_profile_service.dart';
import '../../core/settings/app_settings.dart';
import 'about_widgets.dart';

class _Dev {
  final String name;
  final String role;
  final String bio;
  final String? asset; // optional photo in assets/developers/
  final Uint8List? photo; // used for the signed-in user (jedUser)
  const _Dev(this.name, this.role, this.bio, {this.asset, this.photo});
}

/// Port of DevelopersView / DevelopersViewModel.
/// The last card is the user: it copies the name and photo saved in
/// jedAccount (UserProfileService), like UserProfileManager.getUserAsDeveloper().
class DevelopersScreen extends StatelessWidget {
  const DevelopersScreen({super.key});

  static const _team = <_Dev>[
    _Dev(
      'Kyle Genesis Lambot',
      'Founder',
      'As the founder of jedToolKit, Kyle provides the project’s vision and direction and led the porting of jedUI 6.0 to Android.',
      asset: 'assets/developers/kyle.jpg',
    ),
    _Dev(
      'Jay Mark Almojuela',
      'Lead Android Developer',
      "Mark designs the app's layout and user experience, focusing on creating an intuitive and beautiful interface.",
      asset: 'assets/developers/mark.jpg',
    ),
    _Dev(
      'Pokyo',
      'Lead QA Tester',
      'Pokyo is our bug detective, stress testing the app to find and report issues before they reach our users.',
      asset: 'assets/developers/pokyo.jpg',
    ),
  ];

  /// jedUser: name and photo come from the local profile.
  static _Dev _userCard() {
    final svc = UserProfileService.instance;
    final name = (svc.username ?? '').trim();
    return _Dev(
      name.isEmpty ? 'You' : name,
      'jedUser',
      'This is your profile in the jedToolKit community. Thanks for being a part of the project!',
      photo: svc.profileImage,
    );
  }

  void _showBio(BuildContext context, _Dev d) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(d.name),
        content: Text(d.bio),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  Widget _avatar(BuildContext context, _Dev d) {
    final accent = jedAccent(context);
    final hairline =
        CupertinoColors.label.resolveFrom(context).withValues(alpha: 0.06);

    final fallback = Container(
      color: accent.withValues(alpha: 0.12),
      child:
          Icon(CupertinoIcons.person_crop_circle_fill, size: 30, color: accent),
    );

    Widget image;
    if (d.photo != null) {
      image = Image.memory(d.photo!,
          width: 54, height: 54, fit: BoxFit.cover, gaplessPlayback: true);
    } else if (d.asset != null) {
      image = Image.asset(d.asset!,
          width: 54,
          height: 54,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              fallback); // missing photo -> person icon
    } else {
      image = fallback;
    }

    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: hairline),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(child: image),
    );
  }

  Widget _card(BuildContext context, _Dev d) {
    return JedPressable(
      onTap: () => _showBio(context, d),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            _avatar(context, d),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color:
                          CupertinoColors.secondaryLabel.resolveFrom(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 14,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      // Rebuilds when the accent changes or the user edits their name / photo.
      listenable:
          Listenable.merge([AppSettings.instance, UserProfileService.instance]),
      builder: (context, _) {
        final devs = [..._team, _userCard()];
        return CupertinoPageScaffold(
          backgroundColor:
              CupertinoColors.systemGroupedBackground.resolveFrom(context),
          navigationBar: const CupertinoNavigationBar(
            transitionBetweenRoutes: false,
            middle: Text('Leadership'),
          ),
          child: SingleChildScrollView(
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const HeroHeader(
                    eyebrow: 'Behind jedToolKit',
                    title: 'Meet the Team',
                    subtitle:
                        'The Creators, maintainers, and contributors driving the development and innovation of jedToolKit.',
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: CardSection(
                      entries: [
                        for (final d in devs)
                          CardEntry(_card(context, d), dividerInset: 88),
                      ],
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 16, 32, 24),
                      child: Text(
                        'Thank you to everyone supporting the growth of jedToolKit.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.secondaryLabel
                              .resolveFrom(context),
                        ),
                      ),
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

import 'package:flutter/cupertino.dart';

import '../../core/links/jed_links.dart';
import 'policy_view.dart';

/// Privacy policy for jedToolKit on Android. Written from what this app
/// actually does (offline-first, local-only), not copied from the iOS text.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = <PolicySection>[
    PolicySection('Our Core Promise', [
      PolicyParagraph(
        'jedToolKit for Android is a private, offline-first utility. '
        'jedPlatforms does not run servers for this app, so what it reads '
        'and creates stays on your phone.',
      ),
    ]),
    PolicySection('On-Device Processing', [
      PolicyListItem(
        title: 'Tests & Benchmarks Run Locally',
        description:
            'Hardware tests, benchmarks, memory and storage checks all run on your device. Results and history are saved only on your device.',
        icon: CupertinoIcons.speedometer,
      ),
      PolicyListItem(
        title: 'Device Information',
        description:
            'jedPhoneInfo and the checkers read details like model, Android version, memory, storage, battery and sensors so they can show them to you. They appear on screen only.',
        icon: CupertinoIcons.device_phone_portrait,
      ),
      PolicyListItem(
        title: 'Zero Server Infrastructure',
        description:
            'jedPlatforms does not own, host, or send data to servers for this app.',
        icon: CupertinoIcons.xmark_circle,
      ),
    ]),
    PolicySection("Data We Don't Collect", [
      PolicyHeading('To be clear, we DO NOT collect:'),
      PolicyListItem(
        title: 'Personal Information',
        description:
            'Your email, contacts, or messages. The display name and photo you set in your local profile never leave your device.',
        icon: CupertinoIcons.person_crop_circle_badge_xmark,
      ),
      PolicyListItem(
        title: 'Usage Analytics',
        description: 'How you use the app or what you tap on.',
        icon: CupertinoIcons.eye_slash,
      ),
      PolicyListItem(
        title: 'Device & Location Data',
        description: 'Unique identifiers, IP addresses, or GPS location.',
        icon: CupertinoIcons.location_slash,
      ),
      PolicyListItem(
        title: 'Ads & Tracking',
        description: 'The app has no ads and no advertising or tracking SDKs.',
        icon: CupertinoIcons.hand_raised,
      ),
    ]),
    PolicySection('Permissions & Access', [
      PolicyHeading('Android asks for access only when a feature needs it:'),
      PolicyListItem(
        title: 'Camera',
        description:
            'For the Camera Test. Camera images are shown on screen and are not uploaded.',
        icon: CupertinoIcons.camera,
      ),
      PolicyListItem(
        title: 'Microphone',
        description:
            'For the Microphone Test. It records a short clip and plays it back. The clip stays in the app\'s private storage on your device.',
        icon: CupertinoIcons.mic,
      ),
      PolicyListItem(
        title: 'Biometrics',
        description:
            'For the Biometrics Test and App Lock. Android handles the check, and the app never sees your fingerprint or face data.',
        icon: CupertinoIcons.lock,
      ),
      PolicyListItem(
        title: 'Photos & Files',
        description:
            'Your profile photo is chosen with Android\'s picker, and Panic Analyzer imports a file through Android\'s file picker. The app only gets the item you choose.',
        icon: CupertinoIcons.folder,
      ),
      PolicyListItem(
        title: 'Flashlight, Vibration & Sensors',
        description:
            'Hardware tests can use the flashlight, vibration motor, speaker, screen brightness and motion sensors. Readings are shown on screen only.',
        icon: CupertinoIcons.device_phone_portrait,
      ),
      PolicyListItem(
        title: 'Network Access',
        description:
            'Used only when Offline Mode is off and you run a network feature, such as the ping command in jedTerminal Lite, which contacts the host you type. The Wi-Fi, Bluetooth and cellular tests only check the current status of those connections.',
        icon: CupertinoIcons.wifi,
      ),
      PolicyListItem(
        title: 'Offline Mode',
        description:
            'Offline Mode is on by default and blocks the app\'s internet access. You can turn it off in Settings for features that need the internet.',
        icon: CupertinoIcons.airplane,
      ),
    ]),
    PolicySection('Logs & Sharing', [
      PolicyListItem(
        title: 'Panic Analyzer',
        description:
            'Reads the exit history Android keeps for this app (crashes, freezes, low-memory kills) and this app\'s own log lines. It does not read other apps or system folders, and it does not need root.',
        icon: CupertinoIcons.doc_text,
      ),
      PolicyListItem(
        title: 'Sharing',
        description:
            'When you tap Share or export, the text goes only to the app you pick in Android\'s share sheet.',
        icon: CupertinoIcons.share,
      ),
    ]),
    PolicySection('Data Security', [
      PolicyListItem(
        title: '100% On-Device',
        description: 'All data processing happens locally on your phone.',
        icon: CupertinoIcons.lock_shield,
      ),
      PolicyListItem(
        title: 'No Cloud Sync',
        description:
            'jedPlatforms never uploads your data to any cloud service.',
        icon: CupertinoIcons.cloud,
      ),
      PolicyListItem(
        title: 'No Telemetry',
        description: 'The app doesn\'t send any data in the background.',
        icon: CupertinoIcons.antenna_radiowaves_left_right,
      ),
      PolicyListItem(
        title: 'Local Account',
        description:
            'jedAccount (your name, photo and preferences) is stored on your device and is not sent to any server.',
        icon: CupertinoIcons.person_crop_circle,
      ),
      PolicyListItem(
        title: 'Android Backup',
        description:
            'If Android backup is on for this app, your phone may include its saved settings in your Google backup. That is a Google feature that you control in Android settings, not something jedPlatforms receives.',
        icon: CupertinoIcons.arrow_counterclockwise,
      ),
    ]),
    PolicySection('Contact & Questions', [
      PolicyParagraph('If you have any questions, you can always reach out.'),
      PolicyLink('Email Support', 'mailto:jedplatforms@gmail.com'),
      PolicyLink('Follow on X (Twitter)', 'https://x.com/jedPlatforms'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor:
          CupertinoColors.systemGroupedBackground.resolveFrom(context),
      navigationBar: const CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: Text('Privacy Disclosure'),
      ),
      child: PolicyView(
        headerIcon: CupertinoIcons.lock_shield,
        headerTitle: 'Privacy Policy',
        headerSubtitle: 'Your data is yours. Period.',
        sections: _sections,
        footerLines: const [
          'Last updated: November 27, 2026',
          'Your privacy settings are enforced on your device.',
        ],
        onLinkTap: (url) => JedLinks.open(context, url),
      ),
    );
  }
}

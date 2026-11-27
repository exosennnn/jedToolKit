import 'package:flutter/cupertino.dart';

import '../../core/jedui/jedui_status.dart';
import '../../core/links/jed_links.dart';
import '../../core/network/network_manager.dart';
import '../../core/settings/app_settings.dart';
import '../../core/update/software_update_checker.dart';

/// Port of jedOSUpdateCheckerViewController (iOS), without update channels.
class SoftwareUpdateScreen extends StatefulWidget {
  const SoftwareUpdateScreen({super.key});

  @override
  State<SoftwareUpdateScreen> createState() => _SoftwareUpdateScreenState();
}

class _SoftwareUpdateScreenState extends State<SoftwareUpdateScreen> {
  final _checker = SoftwareUpdateChecker.shared;

  @override
  void initState() {
    super.initState();
    // iOS checks every time the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checker.checkForUpdate());
  }

  Future<void> _turnOffOfflineMode() async {
    await NetworkManager.shared.setOfflineMode(false);
    await _checker.checkForUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final bg = CupertinoColors.systemGroupedBackground.resolveFrom(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        _checker,
        NetworkManager.shared,
        AppSettings.instance,
      ]),
      builder: (context, _) {
        final accent = CupertinoDynamicColor.resolve(
          AppSettings.instance.accent,
          context,
        );
        // Offline mode wins, even if an old result is still stored.
        final offline = NetworkManager.shared.isOfflineModeEnabled;
        final status = offline ? UpdateStatus.offline : _checker.status;

        return CupertinoPageScaffold(
          backgroundColor: bg,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverNavigationBar(
                largeTitle: const Text(
                  'Software Update',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                backgroundColor: bg,
                border: null,
              ),
              CupertinoSliverRefreshControl(onRefresh: _checker.checkForUpdate),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverToBoxAdapter(
                  child: _body(context, status, accent),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, UpdateStatus status, Color accent) {
    switch (status) {
      case UpdateStatus.available:
        return _availableCard(context, accent);
      case UpdateStatus.upToDate:
        return _messageCard(
          context,
          icon: CupertinoIcons.checkmark_circle_fill,
          iconColor: JedStatus.pass(context),
          title: "You're already up to date",
          message:
              'jedToolKit ${_checker.currentVersion} matches the latest release.',
          accent: accent,
          actionLabel: 'Check Again',
          onAction: _checker.checkForUpdate,
        );
      case UpdateStatus.offline:
        return _messageCard(
          context,
          icon: CupertinoIcons.airplane,
          iconColor: CupertinoColors.systemGrey.resolveFrom(context),
          title: 'Offline Mode is on',
          message:
              'Turn Offline Mode off to check for updates. It lets this app use the internet.',
          accent: accent,
          actionLabel: 'Turn Off Offline Mode',
          onAction: _turnOffOfflineMode,
          filled: true,
        );
      case UpdateStatus.failed:
        return _messageCard(
          context,
          icon: CupertinoIcons.exclamationmark_triangle_fill,
          iconColor: JedStatus.warn(context),
          title: "Couldn't check for updates",
          message: _checker.error ?? 'Please try again.',
          accent: accent,
          actionLabel: 'Try Again',
          onAction: _checker.checkForUpdate,
        );
      case UpdateStatus.idle:
      case UpdateStatus.checking:
        return _card(
          context,
          child: Column(
            children: [
              const SizedBox(height: 8),
              const CupertinoActivityIndicator(radius: 14),
              const SizedBox(height: 16),
              Text(
                'Checking for updates…',
                style: TextStyle(
                  fontSize: 15,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
    }
  }

  // ------------------------------------------------------------------ cards

  Widget _card(BuildContext context, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: CupertinoColors.label.resolveFrom(context).withAlpha(10),
        ),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withAlpha(8),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _availableCard(BuildContext context, Color accent) {
    final label = CupertinoColors.label.resolveFrom(context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final notes = _checker.changelog.isEmpty
        ? 'No release notes provided.'
        : _checker.changelog;

    return _card(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(64 * 0.22),
                ),
                child: Icon(
                  CupertinoIcons.arrow_down_circle_fill,
                  size: 34,
                  color: JedStatus.on(accent),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'jedToolKit ${_checker.latestVersion}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: label,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'New Update Available',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: label.withAlpha(15)),
          const SizedBox(height: 20),
          Text(
            "What's New",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: label,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            notes,
            style: TextStyle(fontSize: 14, height: 1.35, color: secondary),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              color: accent,
              borderRadius: BorderRadius.circular(14),
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: () => JedLinks.open(context, _checker.downloadUrl),
              child: Text(
                'Update Now',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: JedStatus.on(accent),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Installed: ${_checker.currentVersion}',
              style: TextStyle(fontSize: 12, color: secondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required Color accent,
    required String actionLabel,
    required VoidCallback onAction,
    bool filled = false,
  }) {
    return _card(
      context,
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconColor.withAlpha(24),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.label.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 16),
          if (filled)
            CupertinoButton(
              color: accent,
              borderRadius: BorderRadius.circular(14),
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: JedStatus.on(accent),
                ),
              ),
            )
          else
            CupertinoButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: TextStyle(fontWeight: FontWeight.w600, color: accent),
              ),
            ),
        ],
      ),
    );
  }
}

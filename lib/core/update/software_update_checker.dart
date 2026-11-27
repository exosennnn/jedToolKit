import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../modules/settings/settings_screen.dart' show kAppVersion;
import '../network/network_manager.dart';

/// Where the app looks for the latest version.
///
/// NOTE: this is the link as given. A normal github.com page URL returns an
/// HTML page, not the file. If the check fails to parse, use the "raw" form:
///   https://raw.githubusercontent.com/exosennnn/<repo>/main/update.json
const String kUpdateFeedUrl = 'https://github.com/exosennnn/update.json';

/// Opened by "Update Now" when update.json has no "url" of its own.
const String kUpdateFallbackPage = 'https://github.com/exosennnn';

enum UpdateStatus { idle, checking, upToDate, available, offline, failed }

/// Port of SoftwareUpdateChecker.swift (Android, single feed: no channels).
///
/// Expected update.json:
///   { "version": "1.0.1", "changelog": "What changed...", "url": "https://..." }
/// "url" is optional.
class SoftwareUpdateChecker extends ChangeNotifier {
  SoftwareUpdateChecker._();

  /// One shared checker for the whole app.
  static final SoftwareUpdateChecker shared = SoftwareUpdateChecker._();

  UpdateStatus _status = UpdateStatus.idle;
  String _latestVersion = '';
  String _changelog = '';
  String? _downloadUrl;
  String? _error;
  int _requestId = 0;

  UpdateStatus get status => _status;
  bool get isUpdateAvailable => _status == UpdateStatus.available;
  String get currentVersion => kAppVersion;
  String get latestVersion => _latestVersion;
  String get changelog => _changelog;
  String get downloadUrl => _downloadUrl ?? kUpdateFallbackPage;
  String? get error => _error;

  void _set(UpdateStatus s, {String? error}) {
    _status = s;
    _error = error;
    notifyListeners();
  }

  /// Checks the feed. Safe to call repeatedly: only the newest call counts.
  Future<void> checkForUpdate() async {
    final id = ++_requestId;

    // Same rule as iOS: no network while offline mode is on.
    if (NetworkManager.shared.isOfflineModeEnabled) {
      _set(UpdateStatus.offline);
      return;
    }

    _set(UpdateStatus.checking);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client
          .getUrl(Uri.parse(kUpdateFeedUrl))
          .timeout(const Duration(seconds: 15));
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        throw HttpException('The update server answered ${res.statusCode}.');
      }
      if (res.contentLength > 256 * 1024) {
        throw const FormatException('The update file is too large.');
      }
      final body = await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 15));
      if (id != _requestId) return; // a newer check started

      final json = jsonDecode(body);
      if (json is! Map || json['version'] is! String) {
        throw const FormatException('Unexpected update file format.');
      }
      final version = (json['version'] as String).trim();
      _latestVersion = version;
      _changelog = json['changelog'] is String
          ? (json['changelog'] as String).trim()
          : '';
      final url = json['url'];
      _downloadUrl = url is String && url.startsWith('https://') ? url : null;

      _set(
        isNewerVersion(version, currentVersion)
            ? UpdateStatus.available
            : UpdateStatus.upToDate,
      );
    } catch (e) {
      if (id != _requestId) return;
      _set(UpdateStatus.failed, error: _friendly(e));
    } finally {
      client.close(force: true);
    }
  }

  static String _friendly(Object e) {
    if (e is TimeoutException) return 'The update server took too long to answer.';
    if (e is SocketException) return "Couldn't reach the update server.";
    if (e is HttpException) return e.message;
    if (e is FormatException) {
      return e.message.isEmpty
          ? "The update file couldn't be read."
          : e.message;
    }
    return 'Something went wrong while checking for updates.';
  }

  /// True if [a] is a higher version than [b] (numeric, like iOS `.numeric`:
  /// 1.0.10 > 1.0.9, and a missing part counts as 0).
  @visibleForTesting
  static bool isNewerVersion(String a, String b) {
    List<int> parts(String v) => v
        .split(RegExp(r'[.+-]'))
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final x = parts(a), y = parts(b);
    final n = x.length > y.length ? x.length : y.length;
    for (var i = 0; i < n; i++) {
      final xi = i < x.length ? x[i] : 0;
      final yi = i < y.length ? y[i] : 0;
      if (xi != yi) return xi > yi;
    }
    return false;
  }
}

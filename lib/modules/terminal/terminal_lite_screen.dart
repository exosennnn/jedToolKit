import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/network/network_manager.dart';
import '../../core/settings/app_settings.dart';
import 'terminal_channel.dart';

// Port of jedTerminalLiteViewController.swift.

enum _Kind { input, output, error, accent, system }

class _Line {
  final String text;
  final _Kind kind;
  const _Line(this.text, this.kind);
}

class TerminalLiteScreen extends StatefulWidget {
  const TerminalLiteScreen({super.key});

  @override
  State<TerminalLiteScreen> createState() => _TerminalLiteScreenState();
}

class _TerminalLiteScreenState extends State<TerminalLiteScreen> {
  static const _defaultShortcuts = [
    'help',
    'device',
    'ping google.com',
    'meminfo',
    'df',
    'ls',
  ];
  static const _prompt = 'jed \$ ';
  static const _maxLines = 500;
  static const _maxRecent = 8;

  final List<_Line> _lines = [];
  bool _didTrim = false;

  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  bool _busy = false;

  final List<String> _recent = []; // most-recent-first
  final List<String> _history = []; // for up/down recall
  int? _cursor;

  HttpClient? _pingClient;
  int _pingGen = 0; // bumps to silence a superseded / cancelled ping

  List<String> get _shortcuts => [
        ..._defaultShortcuts,
        ..._recent.where((c) => !_defaultShortcuts.contains(c)),
      ];

  @override
  void initState() {
    super.initState();
    _append(
      'jedPlatforms jed [Version 27.0.091526]\nType \'help\' to get started.',
      _Kind.output,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _pingGen++;
    _pingClient?.close(force: true);
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- buffer

  void _append(String text, _Kind kind) {
    for (final seg in text.split('\n')) {
      _lines.add(_Line(seg, kind));
    }
    if (_lines.length > _maxLines) {
      // Keep exactly one trim marker at the top.
      if (_didTrim) {
        _lines.removeAt(0);
      }
      _lines.removeRange(0, _lines.length - _maxLines);
      _didTrim = true;
      _lines.insert(0, const _Line('— earlier output trimmed —', _Kind.system));
    }
    if (mounted) {
      setState(() {});
    }
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    });
  }

  void _copyTranscript() {
    Clipboard.setData(
        ClipboardData(text: _lines.map((l) => l.text).join('\n')));
    HapticFeedback.selectionClick();
  }

  void _clear() {
    setState(() {
      _lines.clear();
      _didTrim = false;
    });
  }

  // ---------------------------------------------------------------- input

  void _runCurrentInput() {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) {
      return;
    }
    _input.clear();
    _execute(text);
    _focus.requestFocus();
  }

  void _recall(int offset) {
    if (_history.isEmpty) {
      return;
    }
    final int next = _cursor == null ? _history.length - 1 : _cursor! + offset;
    if (next < 0) {
      _cursor = 0;
    } else if (next >= _history.length) {
      setState(() => _cursor = null);
      _input.clear();
      return;
    } else {
      _cursor = next;
    }
    final c = _cursor;
    if (c != null) {
      _input.value = TextEditingValue(
        text: _history[c],
        selection: TextSelection.collapsed(offset: _history[c].length),
      );
    }
    setState(() {});
  }

  void _record(String command, String cmd) {
    if (cmd == 'clear') {
      return;
    }
    if (_history.isEmpty || _history.last != command) {
      _history.add(command);
    }
    _cursor = null;
    _recent.remove(command);
    _recent.insert(0, command);
    if (_recent.length > _maxRecent) {
      _recent.removeRange(_maxRecent, _recent.length);
    }
    if (mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------------------------- engine

  Future<void> _execute(String command) async {
    _append('$_prompt$command', _Kind.input);

    final sp = command.indexOf(' ');
    final cmd = (sp < 0 ? command : command.substring(0, sp)).toLowerCase();
    final args = sp < 0 ? '' : command.substring(sp + 1).trim();

    try {
      switch (cmd) {
        case 'help':
          _append(
            'Available Real Core Commands:\n'
            '• help       - Display terminal operations engine guide\n'
            '• device     - Android device, SoC, ABI and kernel info\n'
            '• ping <host>- Check a host is reachable and measure latency\n'
            '• meminfo    - System RAM and this app\'s memory use\n'
            '• df         - /data partition size, used and free\n'
            '• ls         - List this app\'s private files folder\n'
            '• battery    - Level, status, health, temperature, voltage\n'
            '• uptime     - Time since boot and awake time\n'
            '• date       - Fetch unified system date-time stamps\n'
            '• jtkcheck   - Check Android version, kernel and ABI\n'
            '• clear      - Flush active console buffers',
            _Kind.output,
          );
          break;

        case 'device':
          final d = await TerminalChannel.device();
          final soc = '${d['soc'] ?? ''}';
          _append(
            _rows([
              ['Device', '${d['manufacturer']} ${d['model']} (${d['device']})'],
              ['Brand', '${d['brand']}'],
              ['Board', '${d['board']}'],
              ['Hardware', '${d['hardware']}'],
              if (soc.isNotEmpty) ['SoC', soc],
              ['ABIs', '${d['abis']}'],
              ['Android', '${d['release']} (API ${d['sdkInt']})'],
              if ('${d['securityPatch']}'.isNotEmpty)
                ['Patch', '${d['securityPatch']}'],
              ['Kernel', '${d['kernel']}'],
            ]),
            _Kind.output,
          );
          break;

        case 'ping':
          if (args.isEmpty) {
            _append(
              'Usage: ping <host_address> (e.g., ping google.com or ping example.com)',
              _Kind.error,
            );
          } else {
            await _ping(args);
          }
          break;

        case 'meminfo':
          final m = await TerminalChannel.meminfo();
          _append(
            _rows([
              ['MemTotal', _size(_n(m['totalBytes']))],
              ['MemAvailable', _size(_n(m['availBytes']))],
              [
                'LowMemory',
                m['lowMemory'] == true
                    ? 'YES (system is low on RAM)'
                    : 'no (threshold ${_size(_n(m['thresholdBytes']))})',
              ],
              ['App PSS', _size(_n(m['appPssBytes']))],
              [
                'App heap',
                '${_size(_n(m['heapUsedBytes']))} used / ${_size(_n(m['heapMaxBytes']))} max',
              ],
            ]),
            _Kind.output,
          );
          break;

        case 'df':
          final s = await TerminalChannel.storage();
          final total = _n(s['totalBytes']);
          final free = _n(s['freeBytes']);
          final used = total - free;
          final pct = total > 0 ? (used * 100 / total).round() : 0;
          _append(
            'Filesystem   Size      Used      Avail     Use%\n'
            '${'${s['path']}'.padRight(12)} '
            '${_size(total).padRight(9)} ${_size(used).padRight(9)} '
            '${_size(free).padRight(9)} $pct%',
            _Kind.output,
          );
          break;

        case 'ls':
          final r = await TerminalChannel.ls();
          final entries = ((r['entries'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          if (entries.isEmpty) {
            _append('${r['path']}\n(empty)', _Kind.output);
          } else {
            _append(
              '${r['path']}\n'
              '${entries.map((e) {
                final dir = e['dir'] == true;
                final size = dir ? '-' : _size(_n(e['size']));
                return '${dir ? 'd' : '-'} ${size.padLeft(9)}  ${e['name']}${dir ? '/' : ''}';
              }).join('\n')}',
              _Kind.output,
            );
          }
          break;

        case 'battery':
          final b = await TerminalChannel.battery();
          final level = _n(b['level']);
          final temp = b['tempC'];
          final mv = _n(b['voltageMv']);
          _append(
            _rows([
              ['Level', level >= 0 ? '$level%' : 'N/A'],
              ['Status', '${b['state']}'],
              ['Power', '${b['plugged']}'],
              ['Health', '${b['health']}'],
              if (temp is num) ['Temp', '${temp.toStringAsFixed(1)} °C'],
              if (mv > 0) ['Voltage', '$mv mV'],
              if ('${b['technology']}'.isNotEmpty)
                ['Type', '${b['technology']}'],
            ]),
            _Kind.output,
          );
          break;

        case 'uptime':
          final u = await TerminalChannel.uptime();
          _append(
            _rows([
              ['Since boot', _duration(_n(u['bootSec']))],
              ['Awake', _duration(_n(u['awakeSec']))],
            ]),
            _Kind.output,
          );
          break;

        case 'date':
          _append(_dateString(DateTime.now()), _Kind.output);
          break;

        case 'clear':
          _clear();
          break;

        case 'tribute':
          _append(
            '🎸 Tribute to Jediah Red and quiet inspiration behind jedToolKit and jedAI.\n'
            '\n'
            'The name \'jedOS\' is a tribute to someone very special in Kyle\'s journey:\n'
            'Jediah the bassist. It combines individuality, legacy, and resilience.\n'
            '\n'
            'More than a name — it\'s a tribute.',
            _Kind.accent,
          );
          break;

        case 'jtkcheck':
          final d = await TerminalChannel.device();
          final sdk = _n(d['sdkInt']);
          _append(
            _rows([
                  ['Android', '${d['release']} (API $sdk)'],
                  ['Kernel', '${d['kernel']}'],
                  ['ABIs', '${d['abis']}'],
                ]) +
                '\n${_compat(sdk, '${d['release']}')}',
            _Kind.output,
          );
          break;

        default:
          _append(
            'jedAS: command not found: $cmd. Use \'help\' to review syntax routing maps.',
            _Kind.error,
          );
      }
    } on MissingPluginException {
      _append(
        'Error: the native TerminalChannel is not registered.\n'
        'Add TerminalChannel.register(this, flutterEngine); to MainActivity\n'
        'and fully rebuild the app (hot reload does not load Java changes).',
        _Kind.error,
      );
    } on PlatformException catch (e) {
      _append('Error: ${e.code}: ${e.message ?? 'no details'}', _Kind.error);
    } catch (e) {
      _append('Error: $e', _Kind.error);
    }

    _record(command, cmd);
  }

  // ---------------------------------------------------------------- ping

  Future<void> _ping(String target) async {
    if (NetworkManager.shared.isOfflineModeEnabled) {
      _append(
        'Terminal Error: Offline Mode is currently active.\n'
        'Turn it off in Settings to execute network diagnostics tasks.',
        _Kind.error,
      );
      return;
    }

    var full = target;
    final lower = full.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      full = 'https://$full';
    }
    final uri = Uri.tryParse(full);
    if (uri == null || uri.host.isEmpty) {
      _append(
        'Error: Specified host string \'$target\' is formatted improperly.',
        _Kind.error,
      );
      return;
    }

    // Supersede any straggling ping.
    _pingClient?.close(force: true);
    final gen = ++_pingGen;

    setState(() => _busy = true);
    _append(
        'PING ${uri.host}: sending network challenge packets...', _Kind.output);

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    _pingClient = client;
    final sw = Stopwatch()..start();
    try {
      final req =
          await client.openUrl('HEAD', uri).timeout(const Duration(seconds: 5));
      final resp = await req.close().timeout(const Duration(seconds: 5));
      await resp.drain<void>();
      sw.stop();
      if (gen != _pingGen || !mounted) {
        return;
      }
      _append('Connection validated: received confirmation from ${uri.host}',
          _Kind.output);
      _append(
        '64 bytes response loop back stream: status=${resp.statusCode} '
        'latency=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)} ms',
        _Kind.output,
      );
    } catch (e) {
      if (gen != _pingGen || !mounted) {
        return; // cancelled or superseded: stay silent
      }
      _append(
        'Connection dropped: failed to link with host server payload. [$e]',
        _Kind.error,
      );
    } finally {
      client.close(force: true);
      if (gen == _pingGen && mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ---------------------------------------------------------------- format helpers

  static int _n(Object? v) => v is num ? v.toInt() : 0;

  /// Binary units like Android/Linux tools (1 GB = 1024 MB).
  static String _size(int bytes) {
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var v = bytes.toDouble();
    var i = 0;
    while (v >= 1024 && i < units.length - 1) {
      v /= 1024;
      i++;
    }
    return i == 0
        ? '$bytes B'
        : '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
  }

  /// Aligned "Label:  value" rows.
  static String _rows(List<List<String>> rows) {
    final w = rows.fold<int>(0, (m, r) => r[0].length > m ? r[0].length : m);
    return rows.map((r) => '${'${r[0]}:'.padRight(w + 2)}${r[1]}').join('\n');
  }

  static String _plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'}';

  static String _duration(int total) {
    final d = total ~/ 86400;
    final h = (total % 86400) ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final parts = <String>[
      if (d > 0) _plural(d, 'day'),
      if (h > 0) _plural(h, 'hour'),
      if (m > 0) _plural(m, 'minute'),
      if (s > 0 || total == 0) _plural(s, 'second'),
    ];
    return parts.join(', ');
  }

  static String _dateString(DateTime t) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${months[t.month - 1]} ${t.day}, ${t.year}, '
        '$h12:${two(t.minute)}:${two(t.second)} ${t.hour >= 12 ? 'PM' : 'AM'}';
  }

  // Android 8.0 (API 26) and up counts as supported. Adjust to your real minimum.
  static String _compat(int sdk, String release) {
    if (sdk <= 0) {
      return 'Unknown Android version';
    }
    if (sdk >= 26) {
      return ' Android $release – Fully supported.';
    }
    return ' Android $release – Compatibility unknown. Use with caution.';
  }

  // ---------------------------------------------------------------- UI

  Color _lineColor(BuildContext context, _Kind k) {
    switch (k) {
      case _Kind.input:
        return CupertinoColors.white;
      case _Kind.output:
        return CupertinoColors.systemGreen.darkColor;
      case _Kind.error:
        return CupertinoColors.systemRed.darkColor;
      case _Kind.accent:
        return CupertinoColors.systemYellow.darkColor;
      case _Kind.system:
        return CupertinoColors.systemGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final label = CupertinoColors.label.resolveFrom(context);
    final card =
        CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context);
    final hairline = label.withValues(alpha: 0.04);

    return CupertinoPageScaffold(
      backgroundColor:
          CupertinoColors.systemGroupedBackground.resolveFrom(context),
      navigationBar: const CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: Text('jedTerminal Lite'),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // ---- Console ----
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: CupertinoColors.black.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: hairline),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
                      child: Row(
                        children: [
                          Text(
                            'Console',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              color: secondary,
                            ),
                          ),
                          const Spacer(),
                          CupertinoButton(
                            padding: const EdgeInsets.all(8),
                            minimumSize: Size.zero,
                            onPressed: _lines.isEmpty ? null : _copyTranscript,
                            child:
                                const Icon(CupertinoIcons.doc_on_doc, size: 18),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.all(8),
                            minimumSize: Size.zero,
                            onPressed:
                                (_busy || _lines.isEmpty) ? null : _clear,
                            child: const Icon(CupertinoIcons.trash, size: 18),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SelectableRegion(
                        selectionControls: cupertinoTextSelectionControls,
                        child: ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.all(16),
                          itemCount: _lines.length,
                          itemBuilder: (context, i) {
                            final l = _lines[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                l.text.isEmpty ? ' ' : l.text,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: _lineColor(context, l.kind),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---- Suggestions ----
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Command Suggestions',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: secondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: _shortcuts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cmd = _shortcuts[i];
                  return CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    onPressed: _busy ? null : () => _execute(cmd),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: hairline),
                      ),
                      child: Text(
                        cmd,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _busy ? secondary : label,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ---- Input bar ----
            Container(
              margin: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: hairline),
              ),
              child: Row(
                children: [
                  Text(
                    _prompt,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: secondary,
                    ),
                  ),
                  Expanded(
                    child: CupertinoTextField(
                      controller: _input,
                      focusNode: _focus,
                      enabled: !_busy,
                      placeholder: _busy
                          ? 'Executing operational task...'
                          : 'Enter command...',
                      decoration: null,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: label,
                      ),
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.none,
                      keyboardType:
                          TextInputType.visiblePassword, // no autocomplete bar
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _runCurrentInput(),
                    ),
                  ),
                  if (_busy)
                    const CupertinoActivityIndicator()
                  else ...[
                    CupertinoButton(
                      padding: const EdgeInsets.all(6),
                      minimumSize: Size.zero,
                      onPressed: (_history.isEmpty || _cursor == 0)
                          ? null
                          : () => _recall(-1),
                      child: const Icon(CupertinoIcons.chevron_up, size: 16),
                    ),
                    CupertinoButton(
                      padding: const EdgeInsets.all(6),
                      minimumSize: Size.zero,
                      onPressed: _cursor == null ? null : () => _recall(1),
                      child: const Icon(CupertinoIcons.chevron_down, size: 16),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

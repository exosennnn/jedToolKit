import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

/// Opens web and mail links in the user's own browser or mail app.
/// Uses TerminalChannel.java (method "openUrl"), so no extra package is needed.
class JedLinks {
  static const _channel = MethodChannel('com.jedplatforms.jedtoolkit/terminal');

  static Future<void> open(BuildContext context, String url) async {
    var opened = false;
    try {
      opened =
          await _channel.invokeMethod<bool>('openUrl', {'url': url}) ?? false;
    } catch (_) {
      opened = false;
    }
    if (opened || !context.mounted) return;

    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text("Couldn't open the link"),
        content: Text('No app on this phone could open:\n$url'),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              Navigator.pop(ctx);
            },
            child: const Text('Copy link'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

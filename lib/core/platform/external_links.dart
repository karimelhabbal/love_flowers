import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens the phone's own apps for maps, dialling and sharing.
///
/// The app ships no maps SDK and no extra plugin: a three-method channel is
/// enough to hand a plain `https://`, `tel:` or share payload to the OS. When
/// the platform has no implementation (web, desktop, widget tests) the caller
/// falls back to copying the text, so the buttons never dead-end.
class ExternalLinks {
  const ExternalLinks._();

  static const MethodChannel _channel = MethodChannel(
    'loveflowers/external_links',
  );

  static Future<bool> open(Uri uri) =>
      _invoke('open', <String, String>{'url': uri.toString()});

  static Future<bool> dial(Uri uri) =>
      _invoke('open', <String, String>{'url': uri.toString()});

  static Future<bool> share(String text, {String? subject}) =>
      _invoke('share', <String, String>{
        'text': text,
        'subject': ?subject,
      });

  static Future<bool> _invoke(String method, Map<String, String> arguments) async {
    if (kIsWeb) return false;
    try {
      final opened = await _channel.invokeMethod<bool>(method, arguments);
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}

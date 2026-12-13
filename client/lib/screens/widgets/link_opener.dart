// Opening a web page outside the app, shared by the screens that link out
// (#445, #662). Tests pass a fake LinkOpener.
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] outside the app; false when it could not.
typedef LinkOpener = Future<bool> Function(Uri uri);

/// Opens [uri] in the browser, or the app that handles it.
Future<bool> openLinkExternally(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

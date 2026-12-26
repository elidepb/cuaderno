import 'package:url_launcher/url_launcher.dart';

import 'url_detect.dart';

/// Abre un `http`/`https` en el navegador. El esquema se normaliza
/// porque Android no trata `Https://` igual que `https://`.
Future<bool> openNoteUrl(String? href) async {
  if (href == null) return false;
  final normalized = normalizeHttpUrl(href);
  final uri = Uri.tryParse(normalized);
  if (uri == null) return false;
  if (uri.scheme != 'http' && uri.scheme != 'https') return false;
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

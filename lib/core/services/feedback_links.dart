import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const repositoryUrl = 'https://github.com/usama-codes/mobile-assistant';

/// The installed app version, such as "1.0.0".
final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

/// A GitHub issue form with the app version, and where the assistant thinks,
/// already filled in.
Uri issueFormUri({
  required String template,
  String? version,
  String? inferenceStrategy,
}) {
  const modes = {'local': 'Phone', 'hybrid': 'Hybrid', 'cloud': 'Cloud'};
  final mode = modes[inferenceStrategy];
  return Uri.parse('$repositoryUrl/issues/new').replace(
    queryParameters: {
      'template': template,
      if (version != null) 'version': version,
      if (mode != null) 'mode': mode,
    },
  );
}

/// Opens [uri] in the browser. Returns false if nothing could open it.
Future<bool> openInBrowser(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

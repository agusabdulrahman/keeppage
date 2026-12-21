import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';

/// Pages served next to the web app (web/privacy.html, web/terms.html).
const String kPrivacyPath = 'privacy.html';
const String kTermsPath = 'terms.html';

/// Public web address, used for the links outside the browser (mobile).
const String kWebAppUrl =
    'https://pustaka-drive.agusabdulrahman069.workers.dev/';

/// "Kebijakan Privasi · Ketentuan Layanan". Google's brand verification asks
/// for a privacy policy link visible on the app's home page.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, this.center = false});

  final bool center;

  static Uri urlFor(String path, {Uri? base}) =>
      (base ?? Uri.parse(kWebAppUrl)).resolve(path);

  Future<void> _open(String path) async {
    // On web, stay on the same origin (localhost or the deployed domain).
    final base = Uri.base.scheme.startsWith('http') ? Uri.base : null;
    await launchUrl(urlFor(path, base: base), webOnlyWindowName: '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.sans(size: 11, color: AppColors.subtle);
    Widget link(String label, String path, Key key) => InkWell(
      key: key,
      onTap: () => _open(path),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: style.copyWith(decoration: TextDecoration.underline),
        ),
      ),
    );
    return Wrap(
      alignment: center ? WrapAlignment.center : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        link('Kebijakan Privasi', kPrivacyPath, const Key('link-privacy')),
        Text('·', style: style),
        link('Ketentuan Layanan', kTermsPath, const Key('link-terms')),
      ],
    );
  }
}

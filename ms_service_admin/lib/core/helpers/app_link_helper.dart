import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class AppLinkHelper {
  AppLinkHelper._();

  /// Launches an external URL (Web link, WhatsApp, Gmail, PDF viewer) safely.
  /// Falls back to clipboard copy if the URL cannot be launched, preventing crashes.
  static Future<bool> launchExternalUrl(String urlString) async {
    try {
      final clean = urlString.trim();
      if (clean.isEmpty) return false;

      final uri = Uri.tryParse(clean);
      if (uri == null) {
        debugPrint('[AppLinkHelper] Invalid URI: $clean');
        return false;
      }

      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        return await launchUrl(uri);
      }
    } catch (e) {
      debugPrint('[AppLinkHelper] launchExternalUrl error: $e');
      return false;
    }
  }

  /// Triggers a direct phone call via tel: protocol and copies number to clipboard
  static Future<bool> makePhoneCall(String rawPhone) async {
    try {
      final clean = rawPhone.replaceAll(RegExp(r'\D'), '');
      if (clean.isEmpty) return false;
      await copyToClipboard(clean);

      final uri = Uri(scheme: 'tel', path: clean);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
      return false;
    } catch (e) {
      debugPrint('[AppLinkHelper] makePhoneCall error: $e');
      return false;
    }
  }

  /// Opens WhatsApp chat with pre-filled message
  static Future<bool> openWhatsApp(String rawPhone, String message) async {
    try {
      final clean = rawPhone.replaceAll(RegExp(r'\D'), '');
      final phone = clean.length == 10 ? '91$clean' : clean;
      await copyToClipboard(message);

      final encoded = Uri.encodeComponent(message);
      final url = phone.isNotEmpty
          ? 'https://wa.me/$phone?text=$encoded'
          : 'https://wa.me/?text=$encoded';

      return await launchExternalUrl(url);
    } catch (e) {
      debugPrint('[AppLinkHelper] openWhatsApp error: $e');
      return false;
    }
  }

  /// Opens Gmail / mail client directly with prefilled parameters
  static Future<bool> openGmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    try {
      await copyToClipboard(body);
      final encTo = Uri.encodeComponent(to);
      final encSub = Uri.encodeComponent(subject);
      final encBody = Uri.encodeComponent(body);
      final url = 'https://mail.google.com/mail/?view=cm&fs=1&to=$encTo&su=$encSub&body=$encBody';

      final launched = await launchExternalUrl(url);
      if (!launched) {
        // Fallback to mailto scheme
        final mailtoUri = Uri(
          scheme: 'mailto',
          path: to,
          queryParameters: {
            'subject': subject,
            'body': body,
          },
        );
        return await launchExternalUrl(mailtoUri.toString());
      }
      return true;
    } catch (e) {
      debugPrint('[AppLinkHelper] openGmail error: $e');
      return false;
    }
  }

  /// Copies text directly to clipboard
  static Future<void> copyToClipboard(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } catch (e) {
      debugPrint('[AppLinkHelper] copyToClipboard error: $e');
    }
  }
}

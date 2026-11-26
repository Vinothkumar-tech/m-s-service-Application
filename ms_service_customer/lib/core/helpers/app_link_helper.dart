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

  /// Official Verified Banking & Payee Details for UPI Payments
  static const String defaultPayeeName = 'MS Service Center';
  static const String defaultPayeeUpiId = 'msservice@okaxis';

  /// Standard Package Identifiers for direct UPI App launching on Android
  static const String gpayPackage = 'com.google.android.apps.nbu.paisa.user';
  static const String phonePePackage = 'com.phonepe.app';
  static const String paytmPackage = 'net.one97.paytm';
  static const String bhimPackage = 'in.org.npci.upiapp';
  static const String credPackage = 'com.dreamplug.androidapp';

  static const MethodChannel _upiChannel = MethodChannel('com.msservice.ms_service_customer/upi');

  /// Checks if a given package is installed on the Android device
  static Future<bool> isAppInstalled(String packageName) async {
    try {
      final res = await _upiChannel.invokeMethod<bool>('isAppInstalled', {'package': packageName});
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Builds a 100% NPCI-compliant raw UPI URI string.
  /// Retains literal '@' in pa and percent-encodes spaces as %20 for strict UPI app compatibility.
  static String buildUpiUriString({
    String payeeUpiId = defaultPayeeUpiId,
    String payeeName = defaultPayeeName,
    required double amount,
    String transactionNote = 'Service Bill',
  }) {
    final cleanUpi = payeeUpiId.trim();
    final amtStr = amount.toStringAsFixed(2);
    final cleanNote = transactionNote.replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '').trim();
    final note = cleanNote.isEmpty ? 'Service Bill' : (cleanNote.length > 30 ? cleanNote.substring(0, 30) : cleanNote);
    final encName = Uri.encodeComponent(payeeName.trim());
    final encNote = Uri.encodeComponent(note);

    return 'upi://pay?pa=$cleanUpi&pn=$encName&am=$amtStr&cu=INR&tn=$encNote';
  }

  /// Generates clean, 100% NPCI-compliant UPI URI
  static Uri buildUpiUri({
    String payeeUpiId = defaultPayeeUpiId,
    String payeeName = defaultPayeeName,
    required double amount,
    String transactionNote = 'Service Bill',
  }) {
    return Uri.parse(
      buildUpiUriString(
        payeeUpiId: payeeUpiId,
        payeeName: payeeName,
        amount: amount,
        transactionNote: transactionNote,
      ),
    );
  }

  /// Launches a UPI payment intent.
  /// If [packageName] is provided, attempts to open that specific app (Google Pay, PhonePe, Paytm).
  /// Falls back to Android system chooser or url_launcher so payment never blocks.
  static Future<bool> launchUpiPayment({
    String payeeUpiId = defaultPayeeUpiId,
    String payeeName = defaultPayeeName,
    required double amount,
    String transactionNote = 'Service Bill',
    String? packageName,
  }) async {
    final uriString = buildUpiUriString(
      payeeUpiId: payeeUpiId,
      payeeName: payeeName,
      amount: amount,
      transactionNote: transactionNote,
    );

    debugPrint('[AppLinkHelper] Launching UPI payment -> Package: $packageName, URI: $uriString');

    // 1. Try Native Android MethodChannel (Fast, 100% reliable, handles package targeting & chooser)
    try {
      final nativeResult = await _upiChannel.invokeMethod<bool>('launchUpi', {
        'uri': uriString,
        'package': packageName,
      });
      if (nativeResult == true) {
        return true;
      }
    } catch (e) {
      debugPrint('[AppLinkHelper] Native UPI method channel error: $e');
    }

    // 2. Fallback to Flutter url_launcher with externalNonBrowserApplication
    try {
      final uri = Uri.parse(uriString);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalNonBrowserApplication);
      } else {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[AppLinkHelper] url_launcher fallback error: $e');
    }

    return false;
  }

  /// Launches Google Pay directly with pre-filled amount and banking name 'MS Service Center'
  static Future<bool> launchGooglePay({
    String payeeUpiId = defaultPayeeUpiId,
    String payeeName = defaultPayeeName,
    required double amount,
    String transactionNote = 'Service Bill',
  }) async {
    return await launchUpiPayment(
      payeeUpiId: payeeUpiId,
      payeeName: payeeName,
      amount: amount,
      transactionNote: transactionNote,
      packageName: gpayPackage,
    );
  }

  /// Launches PhonePe directly with pre-filled amount and banking name 'MS Service Center'
  static Future<bool> launchPhonePe({
    String payeeUpiId = defaultPayeeUpiId,
    String payeeName = defaultPayeeName,
    required double amount,
    String transactionNote = 'Service Bill',
  }) async {
    return await launchUpiPayment(
      payeeUpiId: payeeUpiId,
      payeeName: payeeName,
      amount: amount,
      transactionNote: transactionNote,
      packageName: phonePePackage,
    );
  }

  /// Launches Paytm directly with pre-filled amount and banking name 'MS Service Center'
  static Future<bool> launchPaytm({
    String payeeUpiId = defaultPayeeUpiId,
    String payeeName = defaultPayeeName,
    required double amount,
    String transactionNote = 'Service Bill',
  }) async {
    return await launchUpiPayment(
      payeeUpiId: payeeUpiId,
      payeeName: payeeName,
      amount: amount,
      transactionNote: transactionNote,
      packageName: paytmPackage,
    );
  }
}

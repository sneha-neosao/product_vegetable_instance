import 'dart:io';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'logger.dart';

/// Helper utility to dynamically generate share content and share the app.
class AppShareHelper {
  /// Shares the app with dynamic [appName], package name, store link, and [shareText].
  ///
  /// - If [appName] is not provided, it is dynamically retrieved from [PackageInfo.fromPlatform].
  /// - If [customShareText] is not provided, it generates an engaging message including the dynamic
  ///   app name and platform-specific store URL (Google Play Store for Android, App Store for iOS).
  static Future<void> shareApp({
    String? appName,
    String? customShareText,
    String? subject,
  }) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();

      final String resolvedAppName = (appName != null && appName.trim().isNotEmpty)
          ? appName.trim()
          : (packageInfo.appName.trim().isNotEmpty
              ? packageInfo.appName.trim()
              : 'NS Customer');

      final String packageName = packageInfo.packageName.trim().isNotEmpty
          ? packageInfo.packageName.trim()
          : 'com.nsdelivery.customer';

      final String storeUrl = Platform.isIOS
          ? 'https://apps.apple.com/app/id$packageName'
          : 'https://play.google.com/store/apps/details?id=$packageName';

      final String resolvedShareText = (customShareText != null && customShareText.trim().isNotEmpty)
          ? (customShareText.contains('{appName}') || customShareText.contains('{storeUrl}')
              ? customShareText
                  .replaceAll('{appName}', resolvedAppName)
                  .replaceAll('{storeUrl}', storeUrl)
              : customShareText)
          : 'Order fresh vegetables, groceries, and delicious food with $resolvedAppName! 🥦🍎🍕\n\n'
            'Download the app now:\n'
            '$storeUrl';

      final String resolvedSubject = (subject != null && subject.trim().isNotEmpty)
          ? subject
          : 'Download $resolvedAppName App';

      await Share.share(
        resolvedShareText,
        subject: resolvedSubject,
      );
    } catch (e) {
      logger.e('📱 AppShareHelper: Failed to share app - $e');
    }
  }
}

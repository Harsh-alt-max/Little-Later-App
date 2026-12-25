import 'package:flutter/widgets.dart';

/// Where the iPhone web app differs from the Android app. Everything here is
/// off on Android; lib/web_main.dart switches it on.
class Plat {
  /// True only in the iPhone web app (not Android, not the website's preview).
  static bool web = false;

  /// Added to the Home Screen (needed for notifications).
  static bool installed = true;

  /// Keeps a picked photo on the phone and returns its address.
  static Future<String> Function(String path)? keepPhoto;

  /// Other sites' pictures come through the helper, since a browser may not read them.
  static String Function(String url) image = (url) => url;

  /// none, default (not asked yet), granted or denied.
  static String Function() notifications = () => 'none';

  /// Asks to show notifications. iPhones only allow this straight from a tap.
  static Future<String> Function()? askNotifications;

  /// Something is due later and notifications haven't been asked about yet.
  static VoidCallback? onNeedNotifications;
}

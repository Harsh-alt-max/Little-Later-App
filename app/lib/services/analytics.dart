import 'package:firebase_analytics/firebase_analytics.dart';

import '../data/store.dart';
import 'stats.dart';

/// Firebase Analytics for the phone app: active users come from the SDK on
/// its own; [Stats.event] adds the few actions we care about.
Future<void> startAnalytics(AppStore store) async {
  try {
    final fa = FirebaseAnalytics.instance;
    Stats.enabled = true;
    await fa.setAnalyticsCollectionEnabled(true);
    await fa.setConsent(adStorageConsentGranted: false, adUserDataConsentGranted: false, adPersonalizationSignalsConsentGranted: false, analyticsStorageConsentGranted: true);
    Stats.sender = (name, params) => fa.logEvent(name: name, parameters: params);
    String account() => store.signedIn ? 'signed_in' : 'guest';
    var lastAccount = '';
    Future<void> sync() async {
      if (account() != lastAccount) {
        lastAccount = account();
        await fa.setUserProperty(name: 'account', value: lastAccount);
      }
    }
    store.addListener(() => sync().catchError((_) {}));
    await sync();
  } catch (_) {}
}

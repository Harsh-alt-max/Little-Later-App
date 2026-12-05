/// Usage counts (daily/monthly active users, which features get used).
/// The store and screens call [Stats.event]; only the phone app plugs a
/// sender in (see analytics.dart), so the web preview and tests send nothing.
/// Events carry no content: never titles, links or text people saved.
class Stats {
  static void Function(String name, Map<String, Object> params) sender = (_, _) {};
  static bool enabled = true;

  static void event(String name, [Map<String, Object> params = const {}]) {
    if (!enabled) return;
    try {
      sender(name, params);
    } catch (_) {}
  }
}

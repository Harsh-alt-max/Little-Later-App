// Profile: your name, your buddy, settings.
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/store.dart';
import '../widgets/kit.dart' show confirmSheet;
import '../services/plat.dart';
import '../theme/tokens.dart';
import 'kit.dart';
import 'sheets.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});
  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final s = AppScope.of(context);
    final st = s.store;
    final top = MediaQuery.paddingOf(context).top;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final name = st.userName.isEmpty ? 'You' : st.userName;
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, top + 18, 0, 150),
          children: [
            const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 16), child: HomeBack()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(children: [
                Expanded(
                  child: Row(children: [
                    Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(34, FontWeight.w600, ll.ink, ls: -.03))),
                    const SizedBox(width: 8),
                    RoundBtn(icon: 'edit', size: 34, iconSize: 15, label: 'Edit your name', onTap: () => renameSheet(context, RenameWho.me)),
                  ]),
                ),
                const SizedBox(width: 12),
                Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: ll.ink), child: Text(name[0].toUpperCase(), style: t(17, FontWeight.w600, ll.onInk))),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(22, 4, 22, 0), child: Text(st.signedIn ? st.userEmail : 'Saving on this phone only', style: t(15, FontWeight.w400, ll.ink2))),
            if (st.signedIn && !s.app.auth.verified)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Surface(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                  child: Row(children: [
                    Expanded(child: Text('Confirm your email to share folders.', style: t(13, FontWeight.w400, ll.ink2, h: 1.4))),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 110,
                      child: AccentBtn(
                        label: 'Send again',
                        height: 40,
                        onTap: () async {
                          final e = await s.app.auth.resendVerification();
                          s.toast.show(e ?? 'Sent to ${st.userEmail}. Tap the link, then come back.');
                        },
                      ),
                    ),
                  ]),
                ),
              ),
            if (!st.signedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Surface(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                  child: Row(children: [
                    Expanded(child: Text('Sign in to sync and share folders.', style: t(13, FontWeight.w400, ll.ink2, h: 1.4))),
                    const SizedBox(width: 10),
                    SizedBox(width: 96, child: AccentBtn(label: 'Sign in', height: 40, onTap: s.app.startSignIn)),
                  ]),
                ),
              ),
            // Your buddy
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: Tap(
                scale: .98,
                onTap: () => s.app.openLil(),
                child: Surface(
                  radius: 26,
                  padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
                  child: Stack(children: [
                    Row(children: [
                      const Lil(size: 92),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Flexible(child: Text(st.mascotName, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(22, FontWeight.w600, ll.ink, ls: -.02))),
                            const SizedBox(width: 6),
                            Tap(onTap: () => renameSheet(context, RenameWho.lil), child: IconTile('edit', size: 30, radius: 15)),
                          ]),
                          const SizedBox(height: 2),
                          Text('${st.level.name} size · ${kLilOutfitName(st.outfitNow)}', style: t(13, FontWeight.w400, ll.ink2)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, children: [
                            _chip(context, 'flame', '${st.streak}', ll.ember),
                            _chip(context, 'heart', '${st.hearts}', LL.heart),
                            _chip(context, 'snow', '${st.freezes}', null),
                          ]),
                        ]),
                      ),
                    ]),
                    if (st.heartsReady > 0)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: ll.blue, borderRadius: BorderRadius.circular(99)), child: Text('Hearts ready', style: t(11, FontWeight.w600, ll.onAccent))),
                      ),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: SegTabs(options: const [('light', 'Light'), ('dark', 'Dark')], value: st.darkTheme ? 'dark' : 'light', onChanged: (v) => st.setTheme(v == 'dark')),
            ),
            Group(children: [
              if (Plat.web)
                SetRow(
                  icon: 'bell',
                  title: 'Notifications',
                  trailingText: Plat.notifications() == 'granted' ? 'On' : 'Off',
                  onTap: () async {
                    if (Plat.notifications() == 'granted') return s.toast.show('To turn them off, use iPhone Settings');
                    await turnOnNotifications(context);
                    if (context.mounted) (context as Element).markNeedsBuild();
                  },
                ),
              if (!Plat.web) SetRow(icon: 'music', title: 'Reminder sound', trailingText: const ['Lil hello', 'Pop pop', 'Soft chime'][st.tone], onTap: () => toneSheet(context)),
              if (!Plat.web) SetRow(icon: 'vibe', title: 'Strong vibration', trailing: Toggle(on: st.strongVibe, onTap: () => st.setPrefs(vibe: !st.strongVibe)), onTap: () => st.setPrefs(vibe: !st.strongVibe)),
              SetRow(icon: 'quiet', title: 'Quiet hours', sub: st.quietOn ? quietLabel(st) : null, trailing: Toggle(on: st.quietOn, onTap: () => st.setQuiet(on: !st.quietOn)), onTap: () => quietSheet(context)),
            ]),
            Group(children: [
              SetRow(icon: 'chrome', title: 'Chrome extension', onTap: () => launchUrl(Uri.parse(siteUrl), mode: LaunchMode.externalApplication)),
              SetRow(
                icon: 'mail',
                title: 'Send feedback',
                onTap: () => launchUrl(Uri(scheme: 'mailto', path: 'harshksingh100@gmail.com', query: 'subject=${Uri.encodeComponent('Little Later feedback')}'), mode: LaunchMode.externalApplication),
              ),
              SetRow(icon: 'insta', title: 'Connect with us on Instagram', onTap: () => launchUrl(Uri.parse('https://www.instagram.com/littlelater_/'), mode: LaunchMode.externalApplication)),
              SetRow(icon: 'link', title: 'Save from other apps', onTap: () => s.toast.show(Plat.web ? 'Copy a link in any app, then paste it here' : 'In any app, tap Share → Little Later')),
            ]),
            Group(children: [
              if (st.signedIn)
                SetRow(
                  icon: 'user',
                  title: 'Sign out',
                  onTap: () async {
                    if (await confirmSheet(context, title: 'Sign out?', body: 'Your things are backed up. They come back when you sign in again.', yes: 'Sign out')) await s.app.signOut();
                  },
                ),
              SetRow(
                icon: 'trash',
                title: st.signedIn ? 'Delete account' : 'Erase everything',
                onTap: () async {
                  if (await confirmSheet(
                    context,
                    title: st.signedIn ? 'Delete your account?' : 'Erase everything?',
                    body: st.signedIn ? 'This removes your account and everything you saved, your folders and streak. It can’t be undone.' : 'Everything saved, your folders and streak on this phone will be gone. It can’t be undone.',
                    yes: st.signedIn ? 'Delete account' : 'Erase',
                  )) {
                    await s.app.signOut(delete: true);
                  }
                },
              ),
            ]),
            const SizedBox(height: 20),
            Center(child: Mono('Little Later 3.0.6', color: ll.ink3)),
          ],
        );
      },
    );
  }

  Widget _chip(BuildContext context, String icon, String v, Color? c) {
    final ll = LL.of(context);
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [LLIcon(icon, size: 13, color: c ?? ll.ink), const SizedBox(width: 4), Text(v, style: t(13, FontWeight.w500, ll.ink))]),
    );
  }
}

String kLilOutfitName(int i) => const ['Everyday', 'Cozy scarf', 'Headphones', 'Star crown'][i.clamp(0, 3)];

String quietLabel(AppStore st) {
  String hm(int m) => fmtT(DateTime(2000, 1, 1, m ~/ 60, m % 60));
  return '${hm(st.quietFromMin)} to ${hm(st.quietToMin)}${st.quietDays == 'wk' ? ' · weekdays' : st.quietDays == 'we' ? ' · weekends' : ''}';
}


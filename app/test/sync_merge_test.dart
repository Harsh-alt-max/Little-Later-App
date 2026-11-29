import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_later/data/models.dart';
import 'package:little_later/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Item link(String id, String title, int at) => Item(id: id, kind: ItemKind.link, title: title, url: 'https://x.com/$id', folder: 'Random', savedAt: at, updatedAt: at);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a link from the Chrome extension survives a save in the Share window', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await AppStore.load();
    app.addItem(link('old', 'Old save', 1000));

    // The Share window starts from what's on disk now (no Chrome link yet).
    final share = await AppStore.load();

    // Meanwhile the app hears about a link saved from Chrome.
    final cloud = app.toJson();
    cloud['items'] = [...(cloud['items'] as List), link('chrome1', 'From Chrome', 2000).toJson()];
    expect(app.mergeRemote(jsonDecode(jsonEncode(cloud)) as Map<String, dynamic>), isTrue);
    app.savedFromRemote();

    // The Share window saves a reel and writes the disk.
    await Future<void>.delayed(const Duration(milliseconds: 5));
    share.addItem(link('reel1', 'Reel from Instagram', 3000));

    // The app comes back to the front and reads the disk.
    await app.reloadFromDisk();
    final ids = app.items.map((i) => i.id).toSet();
    expect(ids, containsAll(['old', 'chrome1', 'reel1']));
  });

  test('cloud copy with a Chrome link merges into the phone without losing phone saves', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await AppStore.load();
    app.addItem(link('reel1', 'Reel', 3000));
    final cloud = {
      'items': [link('chrome1', 'From Chrome', 2000).toJson()],
      'folders': [],
      'deletedIds': [],
      'updatedAt': 1,
    };
    app.mergeRemote(cloud);
    expect(app.items.map((i) => i.id).toSet(), {'reel1', 'chrome1'});
    // What the phone uploads next has both.
    final up = app.toJson();
    expect((up['items'] as List).map((e) => e['id']).toSet(), containsAll(['reel1', 'chrome1']));
  });
}

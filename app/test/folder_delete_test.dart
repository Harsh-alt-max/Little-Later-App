import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_later/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> roundTrip(Map<String, dynamic> j) => jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a deleted folder stays deleted after sync, reload and restart', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await AppStore.load();
    final shoes = app.addFolder('shoes', 'sparkle');
    final cloudBefore = roundTrip(app.toJson()); // the cloud still has "shoes" and "Random"
    await Future<void>.delayed(const Duration(milliseconds: 5));

    app.deleteFolder(shoes);
    app.deleteFolder(app.folderNamed('Random')!);
    expect(app.folderNamed('shoes'), isNull);

    // An older copy from the cloud (or the Chrome extension) must not bring them back.
    app.mergeRemote(cloudBefore);
    expect(app.folderNamed('shoes'), isNull);
    expect(app.folderNamed('Random'), isNull);

    // Nor a restart.
    final again = await AppStore.load();
    expect(again.folderNamed('shoes'), isNull);
    expect(again.folderNamed('Random'), isNull, reason: 'default folders are not re-added once deleted');

    // Another phone that still had them learns about the delete.
    SharedPreferences.setMockInitialValues({});
    final other = await AppStore.load();
    other.mergeRemote(cloudBefore);
    expect(other.folderNamed('shoes'), isNotNull);
    other.mergeRemote(roundTrip(app.toJson()));
    expect(other.folderNamed('shoes'), isNull);
  });

  test('a folder made again after deleting it stays', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await AppStore.load();
    final f = app.addFolder('Trips', 'plane');
    final old = roundTrip(app.toJson());
    await Future<void>.delayed(const Duration(milliseconds: 5));
    app.deleteFolder(f);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    app.addFolder('Trips', 'plane');
    app.mergeRemote(old);
    expect(app.folders.where((x) => x.name == 'Trips').length, 1);
  });

  test('undo brings a deleted folder back for good', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await AppStore.load();
    final f = app.addFolder('hairs', 'sparkle');
    final undo = app.deleteFolder(f);
    undo();
    app.mergeRemote(roundTrip(app.toJson()));
    expect(app.folderNamed('hairs'), isNotNull);
  });
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_game/models/user_profile.dart';
import 'package:habit_game/services/database_service.dart';
import 'package:habit_game/services/people.dart';
import 'package:habit_game/services/usage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// What the server keeps: for each key its days.
  late Map<String, Map<String, dynamic>> server;
  late bool online;
  late int asked;
  var now = DateTime(2027, 1, 2, 12);
  late Usage usage;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DatabaseService.resetForTesting(path: inMemoryDatabasePath);
    SharedPreferences.setMockInitialValues({'app_locale': 'ar'});
    server = {};
    online = true;
    asked = 0;
    now = DateTime(2027, 1, 2, 12);
    usage = Usage(clock: () => now);
    People.instance = People(
      endpoint: 'https://x',
      client: MockClient((request) async {
        asked++;
        if (!online) throw const SocketException('offline');
        final key = request.headers['Authorization']!;
        final ask = jsonDecode(request.body) as Map<String, dynamic>;
        if (ask['do'] == 'forget') {
          server.remove(key);
        } else {
          expect(ask.keys, {'do', 'day', 'counts', 'version', 'language'});
          (server[key] ??= {})[ask['day'] as String] = ask['counts'];
        }
        return http.Response('{}', 200);
      }),
    );
  });
  tearDown(() => People.instance = People());

  test('nothing is counted or sent before a yes, or after a no', () async {
    await usage.count(Used.recipes);
    await usage.send();
    await usage.allow(false);
    await usage.count(Used.recipes);
    await usage.send();
    expect(asked, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'app_locale', 'usage_allowed'});
  });

  test('a day is sent whole, and only when something changed', () async {
    await usage.allow(true);
    await usage.count(Used.recipes);
    await usage.count(Used.recipes);
    await usage.send();
    await usage.send();
    expect(asked, 2);
    expect(server.values.single, {
      '2027-01-02': {'app': 1, 'recipes': 2},
    });
  });

  test('under 16 a yes sends nothing and does not stay', () async {
    await DatabaseService().updateUserProfile(UserProfile(age: 15));
    await usage.allow(true);
    expect(server, isEmpty);
    expect(await usage.allowed, false);
  });

  test('an age under 16 after the yes erases what was sent', () async {
    await usage.allow(true);
    expect(server, hasLength(1));
    await DatabaseService().updateUserProfile(UserProfile(age: 15));
    await usage.count(Used.food);
    await usage.send();
    expect(server, isEmpty);
    expect(await usage.allowed, false);
  });

  test('days without internet are sent later, for a week', () async {
    await usage.allow(true);
    online = false;
    for (final day in [3, 9, 14]) {
      now = DateTime(2027, 1, day, 12);
      await usage.count(Used.food);
      await usage.send();
    }
    online = true;
    await usage.send();
    expect(server.values.single.keys, {
      '2027-01-02',
      '2027-01-09',
      '2027-01-14',
    });
  });

  test(
    'a no erases what was sent, without internet as soon as it is back',
    () async {
      await usage.allow(true);
      expect(server, hasLength(1));
      online = false;
      await usage.allow(false);
      await usage.allow(true); // somebody else from here on
      expect(server.values.single, {
        '2027-01-02': {'app': 1},
      });
      final before = server.keys.single;
      online = true;
      await usage.send();
      expect(server, hasLength(1));
      expect(server.keys.single, isNot(before));
    },
  );

  test('a no wins over a day that is on its way', () async {
    await usage.allow(true);
    await usage.count(Used.food);
    await Future.wait([usage.send(), usage.allow(false)]);
    expect(server, isEmpty);
    await usage.allow(true);
    await Future.wait([usage.allow(false), usage.allow(true)]);
    await usage.count(Used.food);
    await usage.send();
    expect(server.values.single['2027-01-02'], containsPair('food', 1));
  });

  test('deleting fails when the server can not be told', () async {
    await usage.allow(true);
    online = false;
    await expectLater(usage.forget(), throwsA(isA<PeopleException>()));
    online = true;
    await usage.forget();
    expect(server, isEmpty);
  });
}

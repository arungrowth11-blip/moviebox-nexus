import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'load deletes legacy health entries that stored raw provider URLs',
    () async {
      const privateUrl =
          'https://provider.example/get.php?username=private&password=secret';
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        'moviebox_live_tv_health_v1',
        jsonEncode(<String, Object>{
          privateUrl: <String, Object>{
            'untilMs': DateTime.now()
                .add(const Duration(minutes: 10))
                .millisecondsSinceEpoch,
            'channel': <String, String>{
              'name': 'Private provider channel',
              'url': privateUrl,
            },
          },
        }),
      );

      final registry = LiveTvHealthRegistry();
      await registry.load();

      expect(preferences.getString('moviebox_live_tv_health_v1'), isNull);
      expect(registry.isQuarantined(privateUrl), isFalse);
    },
  );

  test(
    'new quarantine records remain in memory and never reach preferences',
    () async {
      const privateUrl =
          'https://provider.example/live/private-user/private-pass/100.ts';
      final preferences = await SharedPreferences.getInstance();
      final registry = LiveTvHealthRegistry();
      await registry.load();

      await registry.quarantine(<Map<String, String>>[
        <String, String>{
          'name': 'Private provider channel',
          'url': privateUrl,
          'userPlaylistId': 'owner-supplied',
        },
      ]);

      expect(registry.isQuarantined(privateUrl), isTrue);
      expect(preferences.getString('moviebox_live_tv_health_v1'), isNull);
      final due = registry.dueForRecheck(
        now: DateTime.now().add(const Duration(minutes: 21)),
      );
      expect(due, hasLength(1));
      expect(due.single['url'], privateUrl);
    },
  );
}

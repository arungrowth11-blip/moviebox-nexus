import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moviebox_nexus/src/platform/keystore_secret_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('moviebox_nexus/secret_vault');
  final calls = <MethodCall>[];
  final values = <String, String>{};

  setUp(() {
    calls.clear();
    values.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          final args = Map<String, Object?>.from(call.arguments as Map);
          final key = args['key']! as String;
          switch (call.method) {
            case 'read':
              return values[key];
            case 'write':
              values[key] = args['value']! as String;
              return true;
            case 'delete':
              values.remove(key);
              return true;
            default:
              throw PlatformException(code: 'NOT_IMPLEMENTED');
          }
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('uses only the native vault channel for read/write/delete', () async {
    final storage = KeystoreSecretStorage(channel: channel);
    await storage.write(key: 'test.secret', value: 'secret-value');
    expect(await storage.read(key: 'test.secret'), 'secret-value');
    await storage.delete(key: 'test.secret');
    expect(await storage.read(key: 'test.secret'), isNull);
    expect(calls.map((c) => c.method), ['write', 'read', 'delete', 'read']);
  });
}

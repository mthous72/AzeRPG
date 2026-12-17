import 'package:azerpg_client/services/device_capacity.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_device_capacity.dart';

const _gb = 1024 * 1024 * 1024;
const _mb = 1024 * 1024;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the Android reply', () {
    final calls = <MethodCall>[];

    void reply(Object? Function(MethodCall call) answer) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(deviceCapacityChannel, (call) async {
            calls.add(call);
            final value = answer(call);
            if (value is PlatformException) throw value;
            return value;
          });
    }

    setUp(calls.clear);
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(deviceCapacityChannel, null);
    });

    test('reads memory, storage and the metered flag', () async {
      reply((call) {
        return switch (call.method) {
          'totalRam' => 6 * _gb,
          'freeStorage' => 3 * _gb,
          'isMetered' => true,
          _ => null,
        };
      });
      const capacity = AndroidDeviceCapacity();
      expect(await capacity.totalRamBytes(), 6 * _gb);
      expect(await capacity.freeStorageBytes('/data/voices'), 3 * _gb);
      expect(await capacity.isMetered(), isTrue);
      expect(calls.map((c) => c.method), [
        'totalRam',
        'freeStorage',
        'isMetered',
      ]);
      expect(calls[1].arguments, '/data/voices');
    });

    test(
      'a failure, a missing answer or a negative number is unknown',
      () async {
        reply((call) => PlatformException(code: 'capacity'));
        const capacity = AndroidDeviceCapacity();
        expect(await capacity.totalRamBytes(), isNull);
        expect(await capacity.freeStorageBytes('/x'), isNull);
        expect(await capacity.isMetered(), isFalse);

        reply((call) => call.method == 'isMetered' ? null : -5);
        expect(await capacity.totalRamBytes(), isNull);
        expect(await capacity.isMetered(), isFalse);

        reply((call) => 'six');
        expect(await capacity.totalRamBytes(), isNull);
      },
    );
  });

  group('KokoroAvailability', () {
    Future<String?> check(
      FakeDeviceCapacity capacity, {
      bool supported = true,
    }) => KokoroAvailability(
      capacity,
    ).check(supported: supported, folder: '/voices', downloadBytes: 155 * _mb);

    test('a platform without read-aloud is refused', () async {
      expect(
        await check(FakeDeviceCapacity(), supported: false),
        contains('Android and Windows'),
      );
    });

    test('memory just below 4 GB is refused, 4 GB is allowed', () async {
      expect(
        await check(FakeDeviceCapacity(ram: 4 * _gb - 1)),
        contains('4 GB'),
      );
      expect(await check(FakeDeviceCapacity(ram: 4 * _gb)), isNull);
    });

    test('storage just below the download plus 50 MB is refused', () async {
      final need = 155 * _mb + 50 * _mb;
      final low = await check(FakeDeviceCapacity(free: need - 1));
      expect(low, contains('205 MB'));
      expect(await check(FakeDeviceCapacity(free: need)), isNull);
    });

    test(
      'a value that cannot be read is not held against the device',
      () async {
        expect(await check(FakeDeviceCapacity(ram: null, free: null)), isNull);
      },
    );

    test('memory is checked before storage', () async {
      final reason = await check(FakeDeviceCapacity(ram: 2 * _gb, free: 0));
      expect(reason, contains('4 GB'));
    });
  });

  test(
    'this machine reports something, or nothing, without throwing',
    () async {
      final capacity = deviceCapacityForPlatform();
      final ram = await capacity.totalRamBytes();
      final free = await capacity.freeStorageBytes(
        '${Uri.base.toFilePath()}no_such_folder',
      );
      expect(ram == null || ram > 0, isTrue);
      expect(free == null || free >= 0, isTrue);
    },
  );
}

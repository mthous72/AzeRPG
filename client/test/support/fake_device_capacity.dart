import 'package:azerpg_client/services/device_capacity.dart';

/// A device with the capacity a test names. Null means "cannot be read".
class FakeDeviceCapacity implements DeviceCapacity {
  FakeDeviceCapacity({
    this.ram = 8 * 1024 * 1024 * 1024,
    this.free = 10 * 1024 * 1024 * 1024,
    this.metered = false,
  });

  int? ram;
  int? free;
  bool metered;

  @override
  Future<int?> totalRamBytes() async => ram;

  @override
  Future<int?> freeStorageBytes(String path) async => free;

  @override
  Future<bool> isMetered() async => metered;
}

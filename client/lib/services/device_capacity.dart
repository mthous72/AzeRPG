/// What this device has to spare: memory, free storage and whether the
/// connection is metered (#898, Decision 6). No device-info package:
/// Android answers over a small method channel in `MainActivity.kt`, and
/// Windows asks `kernel32` through `dart:ffi` (the Windows runner is
/// generated at build time and has no place for native code).
library;

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

abstract interface class DeviceCapacity {
  /// Total memory in bytes, or null when it cannot be read.
  Future<int?> totalRamBytes();

  /// Free bytes where [path] is (or would be), or null when unknown.
  Future<int?> freeStorageBytes(String path);

  /// Whether the active connection is metered (mobile data). False when
  /// unknown, and always false on Windows.
  Future<bool> isMetered();
}

/// The capacity of this device, by platform. Anything unreadable is null.
DeviceCapacity deviceCapacityForPlatform() {
  if (Platform.isAndroid) return const AndroidDeviceCapacity();
  if (Platform.isWindows) return WindowsDeviceCapacity();
  return const _UnknownCapacity();
}

class _UnknownCapacity implements DeviceCapacity {
  const _UnknownCapacity();
  @override
  Future<int?> totalRamBytes() async => null;
  @override
  Future<int?> freeStorageBytes(String path) async => null;
  @override
  Future<bool> isMetered() async => false;
}

/// The method channel's name; `MainActivity.kt` answers it.
const deviceCapacityChannel = MethodChannel('azerpg/device_capacity');

class AndroidDeviceCapacity implements DeviceCapacity {
  const AndroidDeviceCapacity([this._channel = deviceCapacityChannel]);

  final MethodChannel _channel;

  @override
  Future<int?> totalRamBytes() => _int('totalRam', null);

  @override
  Future<int?> freeStorageBytes(String path) => _int('freeStorage', path);

  @override
  Future<bool> isMetered() async {
    try {
      return await _channel.invokeMethod<bool>('isMetered') ?? false;
    } on Object {
      return false;
    }
  }

  Future<int?> _int(String method, String? path) async {
    try {
      final value = await _channel.invokeMethod<Object>(method, path);
      return value is int && value >= 0 ? value : null;
    } on Object {
      return null;
    }
  }
}

typedef _MemoryStatusC = Int32 Function(Pointer<Uint8>);
typedef _MemoryStatus = int Function(Pointer<Uint8>);
typedef _DiskFreeC = Int32 Function(
  Pointer<Utf16>,
  Pointer<Uint64>,
  Pointer<Uint64>,
  Pointer<Uint64>,
);
typedef _DiskFree = int Function(
  Pointer<Utf16>,
  Pointer<Uint64>,
  Pointer<Uint64>,
  Pointer<Uint64>,
);

class WindowsDeviceCapacity implements DeviceCapacity {
  @override
  Future<int?> totalRamBytes() async {
    // MEMORYSTATUSEX is 64 bytes: dwLength (u32), dwMemoryLoad (u32), then
    // ullTotalPhys (u64) at offset 8.
    final status = calloc<Uint8>(64);
    try {
      status.cast<Uint32>().value = 64;
      final call = DynamicLibrary.open(
        'kernel32.dll',
      ).lookupFunction<_MemoryStatusC, _MemoryStatus>('GlobalMemoryStatusEx');
      if (call(status) == 0) return null;
      return (status + 8).cast<Uint64>().value;
    } on Object {
      return null;
    } finally {
      calloc.free(status);
    }
  }

  @override
  Future<int?> freeStorageBytes(String path) async {
    final dir = _existingAncestor(path);
    final name = dir.toNativeUtf16();
    final free = calloc<Uint64>();
    final total = calloc<Uint64>();
    final totalFree = calloc<Uint64>();
    try {
      final call = DynamicLibrary.open('kernel32.dll')
          .lookupFunction<_DiskFreeC, _DiskFree>('GetDiskFreeSpaceExW');
      if (call(name, free, total, totalFree) == 0) return null;
      return free.value;
    } on Object {
      return null;
    } finally {
      calloc.free(name);
      calloc.free(free);
      calloc.free(total);
      calloc.free(totalFree);
    }
  }

  @override
  Future<bool> isMetered() async => false;
}

/// [path], or the nearest folder above it that exists (the voice folder is
/// not there before the first install).
String _existingAncestor(String path) {
  var dir = Directory(path);
  while (!dir.existsSync() && dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  return dir.path;
}

/// Whether the on-device voice can run here, and why not when it cannot.
class KokoroAvailability {
  const KokoroAvailability(this._capacity);

  final DeviceCapacity _capacity;

  static const minRamBytes = 4 * 1024 * 1024 * 1024;

  /// Room needed beyond the download itself.
  static const spareStorageBytes = 50 * 1024 * 1024;

  /// Null when the voice can be used; otherwise the reason, as text for the
  /// player. [supported] is whether the platform can read aloud at all, and
  /// [downloadBytes] the size of the voice. A value that cannot be read is
  /// not held against the device.
  Future<String?> check({
    required bool supported,
    required String folder,
    required int downloadBytes,
  }) async {
    if (!supported) {
      return 'The on-device voice is only available on Android and Windows.';
    }
    final ram = await _capacity.totalRamBytes();
    if (ram != null && ram < minRamBytes) {
      return 'The on-device voice needs a device with at least 4 GB of '
          'memory.';
    }
    final free = await _capacity.freeStorageBytes(folder);
    final need = downloadBytes + spareStorageBytes;
    if (free != null && free < need) {
      final mb = (need / (1024 * 1024)).ceil();
      return 'The on-device voice needs about $mb MB of free space.';
    }
    return null;
  }
}

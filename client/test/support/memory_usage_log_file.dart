// A usage log file kept in memory, for tests (#967).
import 'package:azerpg_client/services/usage/usage_log.dart';

class MemoryUsageLogFile implements UsageLogFile {
  MemoryUsageLogFile({this.persistent = false});

  final List<String> lines = [];
  int deletes = 0;
  int appends = 0;

  @override
  final bool persistent;

  @override
  Future<void> append(List<String> more) async {
    appends++;
    lines.addAll(more);
  }

  @override
  Future<List<String>> readLines() async => List.of(lines);

  @override
  Future<void> rewrite(List<String> replacement) async {
    lines
      ..clear()
      ..addAll(replacement);
  }

  @override
  Future<void> delete() async {
    deletes++;
    lines.clear();
  }

  @override
  Future<int> length() async =>
      lines.fold<int>(0, (sum, line) => sum + line.length + 1);
}

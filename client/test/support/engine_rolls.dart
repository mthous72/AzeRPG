import 'package:azerpg_client/engine/engine.dart';

/// The damage the engine rolls for the proposal at [index] of the turn
/// [turnId]: harm of [severity] to a character of [level] (#1081).
int harmOf(
  String turnId, {
  String severity = 'minor',
  int index = 0,
  int? level,
}) => rollHarm(severity, seed: checkSeed('$turnId:harm:$index'), level: level);

/// The hit points the engine rolls for healing [using] at [index].
int healingOf(String turnId, {String using = '', int index = 0}) =>
    rollHealing(using, seed: checkSeed('$turnId:heal:$index'));

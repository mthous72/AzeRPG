/// The engine's failures, named as the backend names them
/// (`backend/app/domain/errors.py`, `backend/app/engine/turn_errors.py`).
library;

/// A failure the engine expects. [message] is safe to show the player: it
/// never quotes model output.
abstract class EngineError implements Exception {
  const EngineError(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// A value that is not acceptable: Python's `ValueError`. Code that
/// recovers from bad input catches this, which covers both
/// [InvalidInputError] and [ValidationError].
abstract class EngineValueError extends EngineError {
  const EngineValueError(super.message);
}

/// The request's content is not acceptable.
class InvalidInputError extends EngineValueError {
  const InvalidInputError(super.message);
}

/// The request is valid but clashes with the current state.
class ConflictError extends EngineError {
  const ConflictError(super.message);
}

/// One problem found while validating a value against a model.
class ValidationIssue {
  const ValidationIssue(this.type, this.loc, this.msg);

  /// The kind of problem, such as `missing` or `string_too_long`.
  final String type;

  /// Where it is: field names and list indexes from the model down.
  final List<Object> loc;

  /// The problem in words.
  final String msg;

  Map<String, dynamic> toJson() => {'type': type, 'loc': loc, 'msg': msg};

  @override
  String toString() => '${loc.join('.')}: $msg ($type)';
}

/// A value does not fit a model. [issues] lists every problem, in the order
/// the backend reports them.
class ValidationError extends EngineValueError {
  ValidationError(this.model, this.issues)
      : super('${issues.length} validation error'
            '${issues.length == 1 ? '' : 's'} for $model');

  final String model;
  final List<ValidationIssue> issues;

  @override
  String toString() => '$message\n${issues.join('\n')}';
}

/// A turn cannot be completed. [message] is shown to the player; [code] is
/// a stable identifier for logs.
class TurnGenerationError extends EngineError {
  const TurnGenerationError(super.message, {this.code = 'turn_failed'});

  final String code;
}

/// The campaign's context for a turn cannot be built.
class TurnContextError extends EngineError {
  const TurnContextError(super.message, {required this.code});

  static const characterMissing = 'context_character_missing';
  static const sx5Unavailable = 'context_sx5_unavailable';

  final String code;
}

/// The error for a model proposal that failed validation. The cause can
/// quote model output, so it is never part of the message.
TurnGenerationError invalidUpdate() => const TurnGenerationError(
      'The model proposed a change that could not be applied. Try again.',
      code: 'model_invalid_update',
    );

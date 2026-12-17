import 'dart:convert';
import 'dart:typed_data';

import 'character_card.dart';

/// A card file ready to preview: its format and content in the shape the
/// campaign store expects (Base64 for PNG, text otherwise).
typedef CardUpload = ({String format, String content});

/// Whether a reviewed character can be attached to a campaign slot.
sealed class AttachCheck {
  const AttachCheck();
}

/// The character to save.
final class AttachReady extends AttachCheck {
  const AttachReady(this.character);
  final Map<String, dynamic> character;
}

/// Why the character cannot be attached yet, for the player.
final class AttachBlocked extends AttachCheck {
  const AttachBlocked(this.message);
  final String message;
}

/// Why an imported card cannot be used, in the words the import-only
/// character step shows when Advanced features is off (#433).
enum ImportProblem {
  tooLarge('This file is too large to be a character card (limit 20 MB).'),
  unreadable('This file cannot be read as a character card.'),
  noName('This card has no name, so it cannot be used.'),
  blocked('This card has errors that stop it from being used.');

  const ImportProblem(this.message);

  /// The one sentence the player is shown.
  final String message;
}

/// The rules for importing, reviewing and attaching a character card, kept
/// out of the page so they can be tested on their own.
abstract final class CharacterImportService {
  /// Matches the default `PngCardReader.maxFileBytes`; checked before the
  /// file is decoded.
  static const maxCardFileBytes = 20 * 1024 * 1024;

  /// The sentence that refuses a card whose [name] another of the campaign's
  /// characters already has (#432, #436).
  static String nameTaken(String name) =>
      'Another character is already called $name. Choose a different card.';

  /// The card format for a file [extension]: `png`, `json`, or `markdown`
  /// for anything else.
  static String formatFor(String? extension) =>
      switch (extension?.toLowerCase()) {
        'png' => 'png',
        'json' => 'json',
        _ => 'markdown',
      };

  /// [bytes] encoded for a preview of a file with [extension].
  static CardUpload encode(Uint8List bytes, {String? extension}) {
    final format = formatFor(extension);
    return (
      format: format,
      content: format == 'png' ? base64Encode(bytes) : utf8.decode(bytes),
    );
  }

  /// [text] without a surrounding Markdown code fence, as language models
  /// often wrap JSON in one.
  static String stripCodeFence(String text) => text
      .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
      .replaceFirst(RegExp(r'\s*```$'), '')
      .trim();

  /// Checks a [card] saved in the editor before it is attached to [role].
  ///
  /// The editor has already checked the fields; this is the last gate, and
  /// it also refuses a card whose source could not be read.
  ///
  /// For a [narrative] campaign, an error in the card's mechanics does not
  /// block: the campaign does not use them, and the importer has already
  /// left out what it could not read.
  static AttachCheck checkAttach({
    required CharacterCard card,
    required CharacterRole role,
    bool narrative = false,
  }) {
    if (isUnnamedCharacter(card.name)) {
      return const AttachBlocked('Enter a character name.');
    }
    if (card.hasAmbiguousRole) {
      return const AttachBlocked(
        'Confirm the character role before attaching.',
      );
    }
    if (card.role != role.wire) {
      return AttachBlocked(
        'This slot needs a ${role.label.toLowerCase()}. Change the role or choose another card.',
      );
    }
    if (card.diagnostics.any(
      (d) => d.blocksAttach && !(narrative && d.isMechanical),
    )) {
      return const AttachBlocked(
        'Correct the errors in the source card and import it again.',
      );
    }
    return AttachReady(Map<String, dynamic>.from(card.character));
  }

  /// The problem that stops [card] being attached to [role] as it was
  /// imported, or null when it can be used. [valid] is the editor's verdict
  /// on the unedited card (`CharacterCardEditor.isValid`).
  static ImportProblem? problemWith({
    required CharacterCard card,
    required CharacterRole role,
    required bool narrative,
    required bool valid,
  }) {
    // The parser reports a file it could not read as one error with no
    // field.
    if (card.diagnostics.any((d) => d.isError && d.fieldPath == null)) {
      return ImportProblem.unreadable;
    }
    if (isUnnamedCharacter(card.name)) return ImportProblem.noName;
    if (!valid) return ImportProblem.blocked;
    return switch (checkAttach(card: card, role: role, narrative: narrative)) {
      AttachBlocked() => ImportProblem.blocked,
      AttachReady() => null,
    };
  }
}

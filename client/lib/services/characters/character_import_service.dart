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

/// The rules for importing, reviewing and attaching a character card, kept
/// out of the page so they can be tested on their own.
abstract final class CharacterImportService {
  /// Matches the default `PngCardReader.maxFileBytes`; checked before the
  /// file is decoded.
  static const maxCardFileBytes = 20 * 1024 * 1024;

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

  /// The diagnostics left after a reviewed [name] is applied: a non-empty
  /// name resolves only the missing-name diagnostic. Errors in the source
  /// card (invalid JSON, damaged PNG) still block attaching.
  static List<CardDiagnostic> afterNameReview(
          List<CardDiagnostic> diagnostics, String name) =>
      [
        for (final d in diagnostics)
          if (!(name.trim().isNotEmpty && d.isMissingName)) d,
      ];

  /// Checks a character before it is attached to [role].
  ///
  /// [card] is the imported, generated or randomized card, or null when the
  /// player typed the character in. [name] and [description] are what the
  /// player sees in the form; [roleConfirmed] is the ambiguous-role checkbox.
  static AttachCheck checkAttach({
    required CharacterCard? card,
    required String name,
    required String description,
    required CharacterRole role,
    required bool roleConfirmed,
  }) {
    final trimmedName = name.trim();
    final trimmedDescription = description.trim();
    if (trimmedName.isEmpty || trimmedName == 'Unnamed character') {
      return const AttachBlocked('Enter a character name.');
    }
    final character = card == null
        ? <String, dynamic>{
            'name': trimmedName,
            'role': role.wire,
            'description': trimmedDescription,
          }
        : Map<String, dynamic>.from(card.character);
    if (card != null &&
        (character['name'] != trimmedName ||
            character['description'] != trimmedDescription)) {
      return const AttachBlocked(
          'Apply the reviewed changes before attaching.');
    }
    final diagnostics = card?.diagnostics ?? const <CardDiagnostic>[];
    final ambiguousRole = diagnostics.any((d) => d.isAmbiguousRole);
    if (ambiguousRole && roleConfirmed) {
      character['role'] = role.wire;
    } else if (character['role'] != role.wire ||
        (ambiguousRole && !roleConfirmed)) {
      return AttachBlocked(ambiguousRole
          ? 'Confirm the character role before attaching.'
          : 'This card has a different role. Choose a matching card.');
    }
    if (diagnostics.any((d) => d.blocksAttach)) {
      return const AttachBlocked(
          'Correct the errors in the source card and import it again.');
    }
    character['name'] = trimmedName;
    character['description'] = trimmedDescription;
    return AttachReady(character);
  }
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../services/portable/campaign_bundle.dart';
import '../../services/portable/story_exporter.dart';

/// Saves [bytes] as a file the player chooses, suggesting [fileName].
/// Returns false when the player cancels.
typedef SaveBundle = Future<bool> Function(String fileName, Uint8List bytes);

/// A file name from [title]: letters, digits and dashes, then [extension],
/// a campaign export's by default (a story's is `.md`, #548). An empty slug
/// becomes [fallback].
String fileNameFor(
  String title, {
  String extension = CampaignBundle.fileExtension,
  String fallback = 'campaign',
}) {
  final slug = title
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return '${slug.isEmpty ? fallback : slug}$extension';
}

/// Saves [bytes] as [fileName] with [save] when given, else with the
/// platform save dialog titled [dialogTitle]. Returns false when the player
/// cancels.
Future<bool> saveFile(
  String fileName,
  Uint8List bytes, {
  required String dialogTitle,
  SaveBundle? save,
}) async {
  if (save != null) return save(fileName, bytes);
  // Desktop writes the bytes to the chosen path; Android and iOS write
  // them through the system's document picker.
  final path = await FilePicker.platform.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    bytes: bytes,
  );
  return path != null;
}

/// Exports [campaignId]'s story with [exporter] and saves it as Markdown,
/// named from its title (#548). Returns the message to show, or null when
/// the player cancelled.
Future<String?> exportStory(
  StoryExporter exporter,
  String campaignId, {
  SaveBundle? save,
}) async {
  try {
    final story = await exporter.export(campaignId);
    final saved = await saveFile(
      fileNameFor(story.title, extension: StoryExporter.fileExtension),
      utf8.encode(story.markdown),
      dialogTitle: 'Export story',
      save: save,
    );
    return saved ? 'Exported the story of "${story.title}".' : null;
  } catch (_) {
    return 'Could not export the story. Check where it was being saved '
        'and try again.';
  }
}

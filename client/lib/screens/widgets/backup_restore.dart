import '../../services/picked_file.dart';

import 'package:material_ui/material_ui.dart';

import '../../services/portable/campaign_bundle.dart';
import '../../services/portable/campaign_porter.dart';
import '../../services/portable/safety_copies.dart';
import '../../services/user_messages.dart' show describeFailure;
import '../resume_campaign_page.dart' show ImportConflictDialog;
import '../safety_copies_page.dart' show confirmWithoutSafetyCopy;
import 'messages.dart';
import 'save_file.dart';

/// Chooses a file to import or restore; the platform file picker by
/// default.
typedef PickBundle = Future<PickedFile?> Function();

/// What a restore tells the player last, every time (#560): keys are never
/// in a backup.
const addKeysMessage = 'Add your provider keys on the Providers page.';

/// The file name of a backup made on [day]: `azerpg-backup-2026-12-13`, then
/// the bundle extension.
String backupFileName(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return fileNameFor(
    'azerpg-backup-${day.year}-${two(day.month)}-'
    '${two(day.day)}',
  );
}

/// [count] [noun]s, as "1 campaign" or "3 campaigns".
String _count(int count, String noun) =>
    '$count ${count == 1 ? noun : '${noun}s'}';

/// The message after the backup [export] is saved (#560).
String backedUpMessage(CampaignExport export) => [
  'Backed up ${_count(export.campaigns, 'campaign')}'
      '${export.characters > 0 ? ' and ${_count(export.characters, 'library character')}' : ''}.',
  'Keys are not in the file.',
  if (export.restorePointsLeftOut) CampaignExport.leftOutMessage,
  if (export.portraitsLeftOut) CampaignExport.portraitsLeftOutMessage,
].join(' ');

/// The message after a restore that did [result] (#560). It always ends by
/// asking for the provider keys.
String restoredMessage(ImportResult result) => [
  'Restored ${_count(result.titles.length, 'campaign')}'
      '${result.charactersAdded > 0 ? ' and ${_count(result.charactersAdded, 'library character')}' : ''}.',
  if (result.customProvidersAdded.isNotEmpty)
    'Custom providers added: ${result.customProvidersAdded.join(', ')}.',
  ?result.explicitModeMessage,
  ?result.portraitsRefusedMessage,
  addKeysMessage,
].join(' ');

/// **Back up everything** (#560): saves [CampaignPorter.backupFile] where
/// the player chooses, with [save] when given (tests), and says what it did.
/// A cancelled save shows no message. [now] names the file.
Future<void> backUpEverything(
  BuildContext context,
  CampaignPorter porter, {
  SaveBundle? save,
  DateTime Function() now = DateTime.now,
}) async {
  String? message;
  try {
    // A file too large to restore throws before it is saved (#552).
    final export = await porter.backupFile();
    if (!await saveFile(
      backupFileName(now()),
      export.bytes,
      dialogTitle: 'Back up everything',
      save: save,
    )) {
      return;
    }
    message = backedUpMessage(export);
  } on BundleException catch (error) {
    message = error.message;
  } catch (_) {
    message =
        'Could not back up. Check where it was being saved and try '
        'again.';
  }
  if (context.mounted) context.showMessage(message);
}

/// **Restore from backup** (#560): reads a file the player picks, with
/// [pick] when given (tests), and imports everything in it. A campaign
/// already on this device gets the import's choice (merge, replace, keep
/// both); on a fresh install nothing clashes. Any campaign export restores
/// too. With [safetyCopies], a campaign the restore replaces is copied
/// first (#562). Returns whether anything was restored.
Future<bool> restoreFromBackup(
  BuildContext context,
  CampaignPorter porter, {
  PickBundle? pick,
  SafetyCopies? safetyCopies,
}) async {
  ImportPlan? plan;
  try {
    final file = await (pick ?? _pickFile)();
    if (file == null) return false;
    if (file.size > CampaignBundle.maxBytes) {
      throw const BundleException(
        'This file is too large to be an AzeRPG backup.',
      );
    }
    final bytes =
        file.bytes ??
        (throw const BundleException('This file could not be read.'));
    plan = await porter.plan(CampaignBundle.decode(bytes));
  } on BundleException catch (error) {
    if (context.mounted) context.showMessage(error.message);
    return false;
  } catch (_) {
    if (context.mounted) {
      context.showMessage('This file could not be read. Try again.');
    }
    return false;
  }
  if (!context.mounted) return false;
  final choices = plan.conflicts.isEmpty
      ? const <String, ImportChoice>{}
      : await showDialog<Map<String, ImportChoice>>(
          context: context,
          builder: (_) => ImportConflictDialog(plan: plan!),
        );
  if (choices == null || !context.mounted) return false;
  var copied = false;
  if (safetyCopies != null) {
    try {
      copied = await safetyCopies.keepBeforeImport(plan, choices);
    } on SafetyCopyException catch (error) {
      if (!context.mounted ||
          !await confirmWithoutSafetyCopy(
            context,
            action: 'Restore',
            reason: error.message,
          )) {
        return false;
      }
    } catch (_) {
      if (context.mounted) {
        context.showMessage(
          'The restore failed and nothing was changed. Try again.',
        );
      }
      return false;
    }
    if (!context.mounted) return false;
  }
  try {
    final result = await porter.apply(plan, choices: choices);
    if (context.mounted) {
      context.showMessage(
        [
          restoredMessage(result),
          if (copied) SafetyCopies.whereMessage,
        ].join(' '),
      );
    }
    return true;
  } catch (error) {
    if (context.mounted) {
      context.showMessage(
        describeFailure('The restore failed and nothing was changed', error),
      );
    }
    return false;
  }
}

Future<PickedFile?> _pickFile() async {
  // Any file type: Android does not filter by a custom extension.
  return pickFileWithData();
}

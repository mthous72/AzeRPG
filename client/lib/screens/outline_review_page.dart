import 'package:flutter/material.dart';

class OutlineOutcome {
  const OutlineOutcome({
    required this.label,
    this.playerSummary = '',
    this.directorNotes = '',
  });

  final String label;
  final String playerSummary;
  final String directorNotes;
}

class OutlineBeat {
  OutlineBeat({
    required this.title,
    required this.objective,
    this.playerSummary = '',
    this.directorNotes = '',
    List<OutlineOutcome>? possibleOutcomes,
  }) : possibleOutcomes = possibleOutcomes ?? const [];

  String title;
  String objective;
  String playerSummary;
  String directorNotes;
  final List<OutlineOutcome> possibleOutcomes;
}

class OutlineScene {
  OutlineScene({
    required this.title,
    required this.objective,
    required this.beats,
    this.directorNotes = '',
  });

  String title;
  String objective;
  final List<OutlineBeat> beats;
  String directorNotes;
}

class OutlineAct {
  OutlineAct({
    required this.title,
    required this.purpose,
    required this.scenes,
  });

  String title;
  String purpose;
  final List<OutlineScene> scenes;
}

class OutlineReviewPage extends StatefulWidget {
  const OutlineReviewPage({
    required this.acts,
    required this.onApprove,
    this.onRegenerate,
    this.onSkipReview,
    super.key,
  });

  final List<OutlineAct> acts;
  final VoidCallback onApprove;
  final VoidCallback? onRegenerate;
  /// Called when the player starts without reviewing the generated draft.
  final VoidCallback? onSkipReview;

  @override
  State<OutlineReviewPage> createState() => _OutlineReviewPageState();
}

class _OutlineReviewPageState extends State<OutlineReviewPage> {
  late final List<OutlineAct> _acts = List<OutlineAct>.from(widget.acts);
  bool _showDirectorDetails = false;

  void _editBeat(OutlineBeat beat) {
    final titleController = TextEditingController(text: beat.title);
    final objectiveController = TextEditingController(text: beat.objective);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit beat'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: objectiveController,
              decoration: const InputDecoration(labelText: 'Objective'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                beat.title = titleController.text.trim();
                beat.objective = objectiveController.text.trim();
              });
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review campaign outline'),
        actions: [
          if (widget.onRegenerate != null)
            IconButton(
              onPressed: widget.onRegenerate,
              tooltip: 'Regenerate outline',
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Review the story structure before play begins. '
            'Director details are hidden from the player by default.',
          ),
          SwitchListTile(
            title: const Text('Show director details'),
            subtitle: const Text('Private planning information'),
            value: _showDirectorDetails,
            onChanged: (value) =>
                setState(() => _showDirectorDetails = value),
          ),
          const SizedBox(height: 8),
          for (final act in _acts)
            _ActCard(
              act: act,
              showDirectorDetails: _showDirectorDetails,
              onEditBeat: _editBeat,
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: widget.onApprove,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Approve and start first scene'),
          ),
          if (widget.onSkipReview != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: widget.onSkipReview,
              icon: const Icon(Icons.fast_forward),
              label: const Text('Continue without review'),
            ),
            const SizedBox(height: 4),
            const Text(
              'The outline will be accepted as generated and '
              'you can review it later.',
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _ActCard extends StatelessWidget {
  const _ActCard({
    required this.act,
    required this.showDirectorDetails,
    required this.onEditBeat,
  });

  final OutlineAct act;
  final bool showDirectorDetails;
  final ValueChanged<OutlineBeat> onEditBeat;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(act.title),
        subtitle: Text(act.purpose),
        children: [
          for (final scene in act.scenes)
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
              child: Card(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: ExpansionTile(
                  title: Text(scene.title),
                  subtitle: Text(scene.objective),
                  children: [
                    if (showDirectorDetails && scene.directorNotes.isNotEmpty)
                      ListTile(
                        leading: const Icon(Icons.visibility_off),
                        title: const Text('Director notes'),
                        subtitle: Text(scene.directorNotes),
                      ),
                    for (final beat in scene.beats)
                      Column(
                        children: [
                          ListTile(
                            title: Text(beat.title),
                            subtitle: Text(
                              beat.playerSummary.isEmpty
                                  ? beat.objective
                                  : beat.playerSummary,
                            ),
                            trailing: IconButton(
                              onPressed: () => onEditBeat(beat),
                              tooltip: 'Edit beat',
                              icon: const Icon(Icons.edit),
                            ),
                            isThreeLine: true,
                          ),
                          if (showDirectorDetails &&
                              beat.directorNotes.isNotEmpty)
                            ListTile(
                              leading: const Icon(Icons.visibility_off),
                              title: const Text('Beat director notes'),
                              subtitle: Text(beat.directorNotes),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/turn_stream_client.dart';

class ConversationMessage {
  const ConversationMessage({required this.text, required this.isPlayer});
  final String text;
  final bool isPlayer;
}

class ConversationPage extends StatefulWidget {
  const ConversationPage({
    required this.campaignId,
    required this.streamClient,
    super.key,
  });

  final String campaignId;
  final TurnStreamClient streamClient;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final _inputController = TextEditingController();
  final _messages = <ConversationMessage>[];
  final _stateOutcomes = <String>[];
  bool _isLoading = false;
  String? _errorMessage;
  String? _lastInput;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _retryLast() {
    final input = _lastInput;
    if (input == null || _isLoading) return;
    setState(() {
      while (_messages.isNotEmpty && !_messages.last.isPlayer) {
        _messages.removeLast();
      }
      if (_messages.isNotEmpty &&
          _messages.last.isPlayer &&
          _messages.last.text == input) {
        _messages.removeLast();
      }
      _inputController.text = input;
    });
    _submit();
  }

  Future<void> _submit() async {
    final input = _inputController.text.trim();
    if (input.isEmpty || _isLoading) return;
    _lastInput = input;
    _inputController.clear();
    setState(() {
      _errorMessage = null;
      _isLoading = true;
      _messages.add(ConversationMessage(text: input, isPlayer: true));
      _messages.add(const ConversationMessage(text: '', isPlayer: false));
    });
    try {
      await for (final update in widget.streamClient.streamTurn(
        campaignId: widget.campaignId,
        playerInput: input,
      )) {
        if (!mounted) return;
        setState(() {
          if (update.text != null && update.text!.isNotEmpty) {
            final last = _messages.removeLast();
            _messages.add(ConversationMessage(
              text: last.text + update.text!,
              isPlayer: false,
            ));
          }
          if (update.appliedUpdateIds.isNotEmpty) {
            _stateOutcomes.add(
              'Applied state updates: ${update.appliedUpdateIds.length}',
            );
          }
          if (update.ruleResults.isNotEmpty) {
            _stateOutcomes.add(
              'Resolved deterministic rules: ${update.ruleResults.length}',
            );
          }
        });
      }
    } on TurnStreamException catch (error) {
      if (mounted) {
        setState(() {
          if (_messages.isNotEmpty &&
              !_messages.last.isPlayer &&
              _messages.last.text.isEmpty) {
            _messages.removeLast();
          }
          _errorMessage = error.message;
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Play')),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(child: Text('What do you do?'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return Align(
                        alignment: message.isPlayer
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Card(
                          color: message.isPlayer
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              message.text.isEmpty && _isLoading
                                  ? 'Thinking…'
                                  : message.text,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_stateOutcomes.isNotEmpty)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'State outcomes',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    for (final outcome in _stateOutcomes) Text(outcome),
                  ],
                ),
              ),
            ),
          if (_errorMessage != null)
            MaterialBanner(
              content: Text(_errorMessage!),
              actions: [
                TextButton(
                  onPressed: _lastInput == null ? null : _retryLast,
                  child: const Text('Retry'),
                ),
                TextButton(
                  onPressed: () => setState(() => _errorMessage = null),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      enabled: !_isLoading,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        hintText: 'Describe an action or dialogue',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isLoading ? null : _submit,
                    tooltip: 'Send',
                    icon: const Icon(Icons.send),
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

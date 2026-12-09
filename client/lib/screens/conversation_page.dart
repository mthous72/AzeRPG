import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/turn_stream_client.dart';
import '../services/local_database.dart';

class ConversationMessage {
  const ConversationMessage({required this.text, required this.isPlayer});
  final String text;
  final bool isPlayer;
}

enum TurnStatus {
  ready,
  connecting,
  streaming,
  completed,
  cancelled,
  timedOut,
  failed,
  offline
}

class ConversationPage extends StatefulWidget {
  const ConversationPage(
      {required this.campaignId,
      required this.streamClient,
      this.localDatabase,
      this.storage,
      super.key});
  final String campaignId;
  final TurnStreamClient streamClient;
  final LocalDatabase? localDatabase;
  final FlutterSecureStorage? storage;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final _inputController = TextEditingController();
  late final FlutterSecureStorage _storage;
  final _messages = <ConversationMessage>[];
  TurnStatus _status = TurnStatus.connecting;
  StreamSubscription<TurnEvent>? _subscription;
  String? _errorMessage;
  String? _lastInput;
  String? _turnId;
  String _recap = '';

  /// Set when the recap could not be loaded; play continues without it.
  String? _recapNotice;
  String _partial = '';
  final _stateOutcomes = <String>[];
  bool _cancelRequested = false;
  bool _loadingHistory = false;
  int _runVersion = 0;
  bool get _busy =>
      _loadingHistory ||
      _status == TurnStatus.connecting ||
      _status == TurnStatus.streaming;
  String get _cacheKey => 'campaign_history_${widget.campaignId}';
  String get _pendingKey => 'campaign_pending_${widget.campaignId}';

  Future<String?> _readState(String key) async {
    if (widget.localDatabase != null) {
      return widget.localDatabase!.getSetting<String>(key);
    }
    return _storage.read(key: key);
  }

  Future<void> _writeState(String key, String value) async {
    if (widget.localDatabase != null) {
      await widget.localDatabase!.putSetting(key, value);
      return;
    }
    await _storage.write(key: key, value: value);
  }

  @override
  void initState() {
    super.initState();
    _storage = widget.storage ?? const FlutterSecureStorage();
    _reload();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _inputController.dispose();
    super.dispose();
  }

  Future<bool> _cache() async {
    try {
      await _writeState(
          _cacheKey,
          jsonEncode({
            'messages': _messages
                .map((m) => {'text': m.text, 'player': m.isPlayer})
                .toList(),
            'recap': _recap,
            'pendingInput': _lastInput,
            'pendingTurnId': _turnId,
          }));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _savePending() async {
    try {
      await _writeState(
          _pendingKey,
          jsonEncode({
            'turnId': _turnId,
            'input': _lastInput,
          }));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _reload() async {
    setState(() {
      _status = TurnStatus.connecting;
      _errorMessage = null;
      _loadingHistory = true;
    });
    try {
      final raw = await _readState(_pendingKey);
      if (raw != null && _turnId == null) {
        final pending = jsonDecode(raw) as Map<String, dynamic>;
        _turnId = pending['turnId'] as String?;
        _lastInput = pending['input'] as String?;
      }
    } catch (_) {
      /* Continue with server state if local storage is unavailable. */
    }
    try {
      final turns = await widget.streamClient.loadTurns(widget.campaignId);
      // The recap is a summary only: when it fails, play goes on with the
      // turns, and the last recap stays on screen.
      String? recap;
      try {
        recap = await widget.streamClient.loadRecap(widget.campaignId);
      } catch (_) {
        recap = null;
      }
      if (!mounted) return;
      setState(() {
        _messages.clear();
        for (final turn in turns) {
          final input = turn['player_input'];
          final narration = turn['narration'];
          if (input is String && input.isNotEmpty) {
            _messages.add(ConversationMessage(text: input, isPlayer: true));
          }
          if (narration is String && narration.isNotEmpty) {
            _messages
                .add(ConversationMessage(text: narration, isPlayer: false));
          }
        }
        if (recap != null) _recap = recap;
        _recapNotice = recap == null
            ? 'The recap could not be loaded. You can keep playing.'
            : null;
        if (_turnId != null && turns.any((turn) => turn['id'] == _turnId)) {
          _turnId = null;
          _lastInput = null;
        }
        _status = _turnId == null ? TurnStatus.ready : TurnStatus.failed;
        if (_turnId != null) {
          _errorMessage =
              'A previous turn was interrupted. Retry to recover it.';
        }
      });
      await _cache();
      if (_turnId == null) await _savePending();
      if (mounted) setState(() => _loadingHistory = false);
    } catch (_) {
      try {
        final raw = await _readState(_cacheKey);
        if (raw != null) {
          final cached = jsonDecode(raw) as Map<String, dynamic>;
          _messages.clear();
          for (final item in cached['messages'] as List<dynamic>) {
            _messages.add(ConversationMessage(
                text: item['text'] as String,
                isPlayer: item['player'] as bool));
          }
          _recap = cached['recap'] as String? ?? '';
          _turnId ??= cached['pendingTurnId'] as String?;
          _lastInput ??= cached['pendingInput'] as String?;
        }
      } catch (_) {/* No local copy is available. */}
      if (mounted) {
        setState(() {
          _loadingHistory = false;
          _status = TurnStatus.offline;
          _errorMessage =
              'Unable to reach the campaign server. Showing saved history.';
        });
      }
    }
  }

  String _newTurnId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _submit({bool retry = false}) async {
    final input = retry ? _lastInput : _inputController.text.trim();
    if (input == null ||
        input.isEmpty ||
        _busy ||
        _status == TurnStatus.offline) {
      return;
    }
    if (!retry && _turnId != null) return;
    if (!retry) {
      _turnId = _newTurnId();
      _lastInput = input;
    }
    _inputController.clear();
    setState(() {
      _status = TurnStatus.connecting;
      _errorMessage = null;
    });
    _cancelRequested = false;
    final run = ++_runVersion;
    _partial = '';
    _stateOutcomes.clear();
    final saved = await _savePending();
    if (!mounted || _cancelRequested || run != _runVersion) return;
    if (!saved) {
      setState(() {
        _status = TurnStatus.failed;
        _errorMessage =
            'Unable to save recovery information. Retry after storage is available.';
      });
      return;
    }
    var partial = '';
    var finished = false;
    _subscription = widget.streamClient
        .streamTurnEvents(
            campaignId: widget.campaignId, playerInput: input, turnId: _turnId)
        .timeout(const Duration(seconds: 45))
        .listen((event) {
      if (!mounted || run != _runVersion) return;
      switch (event) {
        case TurnNarration(:final text):
          partial += text;
        case TurnStateOutcome(:final summary):
          _stateOutcomes.add(summary);
      }
      setState(() {
        _status = TurnStatus.streaming;
        _partial = partial;
      });
    }, onError: (Object error) {
      finished = true;
      if (!mounted || run != _runVersion) return;
      final failure = error is TurnStreamException ? error : null;
      setState(() {
        _status =
            error is TimeoutException ? TurnStatus.timedOut : TurnStatus.failed;
        _stateOutcomes.clear();
        _errorMessage = failure?.message ??
            (error is TimeoutException
                ? 'The turn timed out.'
                : 'The turn stream disconnected.');
        final requestId =
            failure?.requestId ?? widget.streamClient.lastRequestId;
        if (requestId != null) {
          _errorMessage = '$_errorMessage (Request $requestId)';
        }
      });
    }, onDone: () async {
      if (finished || !mounted || run != _runVersion) return;
      setState(() => _partial = '');
      await _reload();
      if (mounted && _turnId == null && _status == TurnStatus.ready) {
        setState(() => _status = TurnStatus.completed);
      }
    }, cancelOnError: true);
  }

  Future<void> _cancel() async {
    _cancelRequested = true;
    _runVersion++;
    if (mounted) {
      setState(() {
        _status = TurnStatus.cancelled;
        _errorMessage =
            'Turn cancelled. Retry or reload to check its saved state.';
      });
    }
    await _subscription?.cancel();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Play'), actions: [
          IconButton(
              onPressed: _busy ? null : _reload,
              tooltip: 'Reload campaign',
              icon: const Icon(Icons.refresh))
        ]),
        body: Column(children: [
          if (_recap.isNotEmpty)
            Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Recap: $_recap')),
          if (_recapNotice != null)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(_recapNotice!, key: const Key('recap-notice'))),
          Expanded(
            child: _messages.isEmpty && (_partial.isEmpty || !_busy)
                ? const Center(child: Text('What do you do?'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length +
                        (_partial.isNotEmpty && _busy ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return Card(
                            child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_partial),
                        ));
                      }
                      final message = _messages[index];
                      return Align(
                        alignment: message.isPlayer
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Card(
                            child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(message.text),
                        )),
                      );
                    },
                  ),
          ),
          for (final outcome in _stateOutcomes) Text(outcome),
          Text(
              'Status: ${_status == TurnStatus.timedOut ? 'timed out' : _status.name}'),
          if (_busy && _turnId != null && !_loadingHistory)
            TextButton(onPressed: _cancel, child: const Text('Cancel')),
          if (_errorMessage != null)
            MaterialBanner(content: Text(_errorMessage!), actions: [
              TextButton(
                  onPressed: _status == TurnStatus.offline
                      ? _reload
                      : _lastInput == null
                          ? null
                          : () => _submit(retry: true),
                  child: const Text('Retry')),
              TextButton(
                  onPressed: () => setState(() => _errorMessage = null),
                  child: const Text('Dismiss')),
            ]),
          SafeArea(
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Expanded(
                        child: TextField(
                            controller: _inputController,
                            enabled: !_busy &&
                                _status != TurnStatus.offline &&
                                _turnId == null,
                            minLines: 1,
                            maxLines: 4,
                            onSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                                hintText: 'Describe an action or dialogue',
                                border: OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    IconButton.filled(
                        onPressed: _busy ||
                                _status == TurnStatus.offline ||
                                _turnId != null
                            ? null
                            : _submit,
                        tooltip: 'Send',
                        icon: const Icon(Icons.send)),
                  ]))),
        ]),
      );
}

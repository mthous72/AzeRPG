import 'package:material_ui/material_ui.dart';

import '../../services/campaigns/campaign_fill_failure.dart';

export '../../services/campaigns/campaign_field_text.dart'
    show campaignFieldHasPlayerText;

/// An editable campaign field. The caller supplies the generator and retains
/// ownership of the controller and of persistence.
class CampaignExpandableField extends StatefulWidget {
  const CampaignExpandableField({
    required this.controller,
    required this.label,
    required this.expand,
    required this.id,
    this.enabled = true,
    this.minLines = 1,
    this.maxLines = 5,
    this.hintText,
    this.showExpand = true,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final Future<String> Function(String currentText)? expand;
  final String id;
  final bool enabled;
  final int minLines;
  final int maxLines;

  /// Hint shown while the field is empty.
  final String? hintText;

  /// False hides Expand; Clear and Undo stay (#719).
  final bool showExpand;

  @override
  State<CampaignExpandableField> createState() =>
      _CampaignExpandableFieldState();
}

class _CampaignExpandableFieldState extends State<CampaignExpandableField> {
  TextEditingValue? _undo;
  String? _error;
  bool _busy = false;
  int _request = 0;
  bool _writing = false;
  String _lastWrittenText = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_fieldChanged);
    _lastWrittenText = widget.controller.text;
  }

  void _fieldChanged() {
    if (_writing ||
        _undo == null ||
        !mounted ||
        widget.controller.text == _lastWrittenText) {
      return;
    }
    setState(() => _undo = null);
  }

  @override
  void didUpdateWidget(covariant CampaignExpandableField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_fieldChanged);
      widget.controller.addListener(_fieldChanged);
      _request++;
      _busy = false;
      _undo = null;
      _error = null;
      _lastWrittenText = widget.controller.text;
    } else if (oldWidget.enabled && !widget.enabled) {
      _request++;
      _busy = false;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_fieldChanged);
    super.dispose();
  }

  void _write(TextEditingValue value) {
    _writing = true;
    widget.controller.value = value;
    _lastWrittenText = value.text;
    _writing = false;
  }

  Future<void> _expand() async {
    final generate = widget.expand;
    if (generate == null) return;
    final before = widget.controller.value;
    final request = ++_request;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final text = await generate(before.text);
      if (!mounted || request != _request) return;
      // Preserve edits made while the provider was responding.
      if (widget.controller.value.text != before.text) {
        setState(() {
          _error = 'The field changed while expanding. Try again.';
        });
        return;
      }
      setState(() {
        _undo = before;
        _write(TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ));
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = campaignFillFailureMessage(error,
            action: 'Could not expand ${widget.label}');
      });
    } finally {
      if (mounted && request == _request) {
        setState(() => _busy = false);
      }
    }
  }

  void _clear() {
    _request++;
    if (widget.controller.text.isEmpty) {
      setState(() {
        _busy = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _busy = false;
      _error = null;
      // This widget intentionally keeps one undo step. Clear after Expand
      // restores the expanded value, then the player may expand again.
      _undo = widget.controller.value;
      _write(const TextEditingValue());
    });
  }

  void _restore() {
    final value = _undo;
    if (value == null) return;
    _request++;
    setState(() {
      _busy = false;
      _error = null;
      _undo = null;
      _write(value);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: Key('campaign-field-${widget.id}'),
            controller: widget.controller,
            enabled: widget.enabled && !_busy,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            decoration: InputDecoration(
                labelText: widget.label,
                hintText: widget.hintText,
                errorText: _error),
          ),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.showExpand)
                Semantics(
                  button: true,
                  enabled: widget.enabled && !_busy && widget.expand != null,
                  label: '${_busy ? 'Expanding' : 'Expand'} ${widget.label}',
                  onTap: widget.enabled && !_busy && widget.expand != null
                      ? _expand
                      : null,
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: 'Add detail to your text',
                      excludeFromSemantics: true,
                      child: TextButton(
                        key: Key('campaign-expand-${widget.id}'),
                        onPressed:
                            widget.enabled && !_busy && widget.expand != null
                                ? _expand
                                : null,
                        child: _busy
                            ? Row(mainAxisSize: MainAxisSize.min, children: [
                                const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)),
                                const SizedBox(width: 8),
                                const Text('Expand'),
                              ])
                            : const Text('Expand'),
                      ),
                    ),
                  ),
                ),
              Semantics(
                button: true,
                enabled: widget.enabled,
                label: 'Clear ${widget.label}',
                onTap: widget.enabled ? _clear : null,
                child: ExcludeSemantics(
                  child: Tooltip(
                    message: 'Empty this field. Undo brings it back.',
                    excludeFromSemantics: true,
                    child: TextButton(
                      key: Key('campaign-clear-${widget.id}'),
                      onPressed: widget.enabled ? _clear : null,
                      child: const Text('Clear'),
                    ),
                  ),
                ),
              ),
              if (_undo != null)
                Semantics(
                  button: true,
                  enabled: widget.enabled,
                  label: 'Undo ${widget.label}',
                  onTap: widget.enabled ? _restore : null,
                  child: ExcludeSemantics(
                    child: TextButton(
                      key: Key('campaign-undo-${widget.id}'),
                      onPressed: widget.enabled ? _restore : null,
                      child: const Text('Undo'),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
}

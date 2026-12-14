import 'package:material_ui/material_ui.dart';

import '../../services/inference_client.dart';

export '../../services/campaigns/campaign_field_text.dart'
    show campaignFieldHasPlayerText;

/// An editable campaign field. The caller supplies the generator and retains
/// ownership of the controller and of persistence.
class CampaignExpandableField extends StatefulWidget {
  const CampaignExpandableField({
    required this.controller,
    required this.label,
    required this.expand,
    this.enabled = true,
    this.minLines = 1,
    this.maxLines = 5,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final Future<String> Function(String currentText)? expand;
  final bool enabled;
  final int minLines;
  final int maxLines;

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

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_fieldChanged);
  }

  void _fieldChanged() {
    if (_writing || _undo == null || !mounted) return;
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
        _error = error is InferenceException
            ? error.message
            : 'Could not expand this field. Try again.';
      });
    } finally {
      if (mounted && request == _request) {
        setState(() => _busy = false);
      }
    }
  }

  void _clear() {
    if (widget.controller.text.isEmpty) return;
    _request++;
    setState(() {
      _busy = false;
      _error = null;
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
            key: Key('campaign-field-${widget.label}'),
            controller: widget.controller,
            enabled: widget.enabled,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            decoration:
                InputDecoration(labelText: widget.label, errorText: _error),
          ),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                button: true,
                label: 'Expand ${widget.label}',
                child: TextButton(
                  key: Key('campaign-expand-${widget.label}'),
                  onPressed: widget.enabled && !_busy && widget.expand != null
                      ? _expand
                      : null,
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, semanticsLabel: 'Expanding'))
                      : Text('Expand ${widget.label}'),
                ),
              ),
              Semantics(
                button: true,
                label: 'Clear ${widget.label}',
                child: TextButton(
                  key: Key('campaign-clear-${widget.label}'),
                  onPressed: widget.enabled ? _clear : null,
                  child: Text('Clear ${widget.label}'),
                ),
              ),
              if (_undo != null)
                Semantics(
                  button: true,
                  label: 'Undo ${widget.label}',
                  child: TextButton(
                    key: Key('campaign-undo-${widget.label}'),
                    onPressed: widget.enabled ? _restore : null,
                    child: Text('Undo ${widget.label}'),
                  ),
                ),
            ],
          ),
        ],
      );
}

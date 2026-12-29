import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../services/app_build.dart';
import '../services/ids.dart';
import '../services/portraits/portrait_creator.dart';
import '../services/portraits/portrait_image.dart';
import '../services/portraits/portrait_prompt.dart';
import '../services/portraits/portrait_store.dart';
import '../services/reports/reply_report.dart';
import '../services/reports/reply_report_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';
import 'widgets/report_dialog.dart';

/// Creates a portrait for [character] with an image model (#1395, ADR-030)
/// and returns it, ready to keep, or null when the player leaves.
///
/// The player sees the whole prompt, who gets it and the price first.
/// Each picture takes one tap and is one paid request.
class CreatePortraitPage extends StatefulWidget {
  const CreatePortraitPage({
    required this.creator,
    required this.store,
    required this.character,
    this.current,
    this.reports,
    this.currentScene,
    super.key,
  });

  final PortraitCreator creator;
  final PortraitStore store;

  /// The card as the editor holds it.
  final Map<String, dynamic> character;

  /// The character's portrait now, which can be sent as a reference.
  final Uint8List? current;

  /// Where a picture is reported; null hides the button.
  final ReplyReportService? reports;

  /// Works out from the last turns of the story what the character is doing
  /// and where, or null when they do not say; null outside a campaign.
  final Future<String?> Function(Map<String, dynamic> character)? currentScene;

  @override
  State<CreatePortraitPage> createState() => _CreatePortraitPageState();
}

/// A created picture: the file as it came, and what is shown of it.
typedef _Picture = ({
  Uint8List file,
  Uint8List shown,
  double aspect,
  double? cost,
  PortraitModel model,
  String prompt,
});

class _CreatePortraitPageState extends State<CreatePortraitPage> {
  late final _prompt = TextEditingController(
    text: portraitPrompt(widget.character),
  );
  final _view = TransformationController();
  final _resultKey = GlobalKey();
  PortraitModel _model = portraitModels.first;
  bool _useCurrent = false;

  /// The scene in the prompt, or null for a plain portrait.
  String? _scene;
  bool _readingScene = false;

  /// Why there is no scene.
  String? _sceneNote;

  /// Whether an OpenRouter key is saved; null until it is read.
  bool? _hasKey;

  /// The price of each model asked about; null when there is none to show.
  final _prices = <PortraitModel, double?>{};
  bool _pricing = false;
  bool _creating = false;
  String? _error;

  /// Why the picture shown could not be kept, said beside its button.
  String? _useError;
  _Picture? _picture;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  @override
  void dispose() {
    _prompt.dispose();
    _view.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    var hasKey = false;
    try {
      hasKey = await widget.creator.hasKey();
    } catch (_) {
      // An unreadable key store has no key to use.
    }
    if (!mounted) return;
    setState(() => _hasKey = hasKey);
    if (!hasKey) return;
    if (_scene == null) unawaited(_readScene());
    await _loadPrice();
  }

  /// Puts what the story shows now in the prompt. Without a scene the
  /// prompt stays a plain portrait.
  Future<void> _readScene() async {
    final read = widget.currentScene;
    if (read == null || _readingScene) return;
    setState(() {
      _readingScene = true;
      _sceneNote = null;
    });
    String? scene;
    String? note;
    try {
      scene = await read(widget.character);
      if (scene == null) {
        note =
            'The last two turns do not name this character, so this is a '
            'plain portrait.';
      }
    } catch (error) {
      note = describeFailure('The story could not be read', error);
    }
    if (!mounted) return;
    setState(() {
      _readingScene = false;
      _sceneNote = note;
      if (scene != null) _putScene(scene);
    });
  }

  void _putScene(String? scene) {
    _prompt.text = withScene(
      _prompt.text,
      widget.character,
      from: _scene,
      to: scene,
    );
    _scene = scene;
  }

  void _setScene(bool use) {
    if (use) {
      unawaited(_readScene());
    } else {
      setState(() => _putScene(null));
    }
  }

  Future<void> _loadPrice() async {
    final model = _model;
    if (_prices[model] != null) return;
    setState(() => _pricing = true);
    double? price;
    try {
      price = await widget.creator.price(model);
    } catch (_) {
      // Shown as a price that could not be read, with a button to try again.
    }
    if (!mounted) return;
    setState(() {
      _prices[model] = price;
      if (model == _model) _pricing = false;
    });
  }

  void _choose(PortraitModel? model) {
    if (model == null) return;
    setState(() {
      _model = model;
      _pricing = false;
    });
    unawaited(_loadPrice());
  }

  void _setReference(bool use) => setState(() {
    _useCurrent = use;
    _prompt.text = withReferenceLine(_prompt.text, reference: use);
  });

  Future<void> _create() async {
    if (_creating) return;
    final prompt = _prompt.text.trim();
    final model = _model;
    final reference = _useCurrent ? widget.current : null;
    final problem = prompt.isEmpty
        ? 'Describe the picture first.'
        : portraitPromptProblem(prompt, widget.character);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _creating = true;
      _error = null;
      _useError = null;
    });
    String? failure;
    _Picture? made;
    try {
      // One kept by a build without the check may not be sent either.
      if (reference != null) await widget.store.ensureAllowed(reference);
      final image = await widget.creator.create(
        model,
        prompt,
        reference: reference,
      );
      try {
        final shown = await preparePortrait(image.bytes);
        if (shown == null) {
          throw const PortraitException('The picture came back blank.');
        }
        await widget.store.ensureAllowed(shown);
        made = (
          file: image.bytes,
          shown: shown,
          aspect: await pictureAspect(shown),
          cost: image.cost,
          model: model,
          prompt: prompt,
        );
      } on PortraitException catch (error) {
        failure = '${error.message} You were still charged for it.';
      }
    } on PortraitException catch (error) {
      failure = error.message;
    } catch (error) {
      failure = playerMessage(error) ?? 'Could not create a picture.';
    }
    if (!mounted) return;
    setState(() {
      _creating = false;
      _error = failure;
      if (made != null) {
        _picture = made;
        _view.value = Matrix4.identity();
      }
    });
    if (made == null) return;
    // On a phone the picture is below the prompt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_resultKey.currentContext case final shown?) {
        unawaited(
          Scrollable.ensureVisible(
            shown,
            duration: const Duration(milliseconds: 300),
          ),
        );
      }
    });
  }

  /// The part of the picture in the frame, as shares of its size.
  Rect _crop(Size frame) {
    final corner = _view.toScene(Offset.zero);
    final opposite = _view.toScene(frame.bottomRight(Offset.zero));
    return Rect.fromLTRB(
      (corner.dx / frame.width).clamp(0, 1),
      (corner.dy / frame.height).clamp(0, 1),
      (opposite.dx / frame.width).clamp(0, 1),
      (opposite.dy / frame.height).clamp(0, 1),
    );
  }

  Size _frame = Size.zero;

  double get _zoom => _view.value.getMaxScaleOnAxis();

  /// Zooms to [zoom] about the middle of the frame, keeping the picture
  /// over all of it.
  void _setZoom(double zoom) {
    final middle = _view.toScene(_frame.center(Offset.zero));
    double place(double at, double size) =>
        (size / 2 - at * zoom).clamp(size - size * zoom, 0);
    _view.value = Matrix4.identity()
      ..translateByDouble(
        place(middle.dx, _frame.width),
        place(middle.dy, _frame.height),
        0,
        1,
      )
      ..scaleByDouble(zoom, zoom, 1, 1);
  }

  Future<void> _use(_Picture picture) async {
    setState(() {
      _creating = true;
      _useError = null;
    });
    try {
      final portrait = await preparePortrait(picture.file, crop: _crop(_frame));
      if (portrait == null) {
        throw const PortraitException('This part of the picture is blank.');
      }
      await widget.store.ensureAllowed(portrait);
      if (mounted) Navigator.of(context).pop(portrait);
    } on PortraitException catch (error) {
      if (mounted) {
        setState(() {
          _creating = false;
          _useError = error.message;
        });
      }
    }
  }

  Future<void> _report(ReplyReportService reports, _Picture picture) async {
    final form = await showReportDialog(
      context,
      hasReply: true,
      sends: reports.canSend,
      picture: true,
    );
    if (form == null || !mounted) return;
    final outcome = await reports.submit(
      ReplyReport.of(
        id: newUuid(),
        time: DateTime.now(),
        reason: form.reason,
        note: form.note,
        reply: form.includeReply ? 'Picture prompt: ${picture.prompt}' : null,
        app: appVersionLabel(),
        platform: defaultTargetPlatform.name,
        provider: 'OpenRouter',
        model: picture.model.id,
      ),
    );
    if (mounted) context.showMessage(reportOutcomeMessage(outcome));
  }

  static String _dollars(double price) =>
      '\$${price.toStringAsFixed(price < 0.1 ? 3 : 2)}';

  @override
  Widget build(BuildContext context) => OpenBook.pages(
    title: 'Create portrait',
    left: _request(context),
    right: _result(context),
  );

  List<Widget> _request(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    final price = _prices[_model];
    final current = widget.current;
    return [
      if (_hasKey == false) ...[
        const Text(
          'Creating a portrait needs your own OpenRouter key. It costs about '
          'one cent a picture.',
          key: Key('portrait-no-key'),
        ),
        const SizedBox(height: StorybookSpacing.small),
        OutlinedButton(
          key: const Key('portrait-add-key'),
          onPressed: () async {
            await Navigator.of(context).pushNamed('/providers');
            if (mounted) await _prepare();
          },
          child: const Text('Add a key'),
        ),
        const SizedBox(height: StorybookSpacing.medium),
      ],
      if (widget.currentScene != null && _hasKey == true) ...[
        SwitchListTile(
          key: const Key('portrait-use-scene'),
          contentPadding: EdgeInsets.zero,
          value: _scene != null || _readingScene,
          onChanged: _creating || _readingScene ? null : _setScene,
          title: const Text('Show what is happening now'),
          subtitle: Text(
            _readingScene
                ? 'Reading the last two turns…'
                : _sceneNote ??
                      'Your story model picks the pose and place from the '
                          'last two turns.',
            key: const Key('portrait-scene-note'),
          ),
        ),
        const SizedBox(height: StorybookSpacing.small),
      ],
      TextField(
        key: const Key('portrait-prompt'),
        controller: _prompt,
        enabled: !_creating && !_readingScene,
        minLines: 6,
        maxLines: 14,
        maxLength: maxPortraitPrompt,
        decoration: InputDecoration(
          labelText: 'Prompt',
          helperText: _scene == null
              ? 'Written from the card. Change anything you like.'
              : 'Written from the story and card. Change anything.',
          helperMaxLines: 2,
        ),
      ),
      if (current != null)
        SwitchListTile(
          key: const Key('portrait-use-current'),
          contentPadding: EdgeInsets.zero,
          value: _useCurrent,
          onChanged: _creating ? null : _setReference,
          title: const Text('Use the current portrait as a guide'),
          subtitle: const Text(
            'Keeps the character looking the same. The portrait is sent '
            'with the prompt. Do not send a photo of a real person.',
          ),
          secondary: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(
              current,
              width: 40,
              height: 56,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
        ),
      const SizedBox(height: StorybookSpacing.small),
      RadioGroup<PortraitModel>(
        groupValue: _model,
        onChanged: _creating ? (_) {} : _choose,
        child: Column(
          children: [
            for (final model in portraitModels)
              RadioListTile<PortraitModel>(
                key: Key('portrait-model-${model.id}'),
                contentPadding: EdgeInsets.zero,
                value: model,
                enabled: !_creating,
                title: Text(model.name),
                subtitle: Text('By ${model.maker}'),
              ),
          ],
        ),
      ),
      Text(
        'The prompt${_useCurrent ? ' and the current portrait go' : ' goes'} '
        'to OpenRouter and ${_model.maker}, with your own key. '
        '${_useCurrent ? 'They do' : 'It does'} not go to AzeRPG\'s '
        'developer.',
        key: const Key('portrait-privacy'),
        style: small,
      ),
      const SizedBox(height: StorybookSpacing.medium),
      if (_hasKey ?? false) ...[
        if (!_pricing && price == null) ...[
          const Text(
            'The price could not be read, so nothing can be created.',
            key: Key('portrait-no-price'),
          ),
          TextButton(
            key: const Key('portrait-retry-price'),
            onPressed: _loadPrice,
            child: const Text('Read the price again'),
          ),
        ] else
          Text(
            price == null
                ? 'Reading the price…'
                : 'One picture costs about ${_dollars(price)}, charged to '
                      'your OpenRouter account.',
            key: const Key('portrait-price'),
          ),
        const SizedBox(height: StorybookSpacing.small),
      ],
      if (_error case final message?) ...[
        ErrorText(message),
        const SizedBox(height: StorybookSpacing.small),
      ],
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton(
          key: const Key('portrait-create'),
          onPressed:
              _creating || _readingScene || price == null || _hasKey != true
              ? null
              : _create,
          child: Text(
            [
              _picture == null ? 'Create picture' : 'Try again',
              if (price != null) '(${_dollars(price)})',
            ].join(' '),
          ),
        ),
      ),
      if (_creating) ...[
        const SizedBox(height: StorybookSpacing.small),
        const LinearProgressIndicator(semanticsLabel: 'Working on the picture'),
        const SizedBox(height: StorybookSpacing.small),
        Text(
          'This takes from a few seconds to a minute. You are charged even '
          'if you leave.',
          style: small,
        ),
      ],
      const SizedBox(height: StorybookSpacing.page),
    ];
  }

  List<Widget> _result(BuildContext context) {
    final picture = _picture;
    if (picture == null) return const [];
    final reports = widget.reports;
    return [
      Center(
        key: _resultKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: AspectRatio(
            aspectRatio: picture.aspect,
            child: LayoutBuilder(
              builder: (context, limits) {
                _frame = limits.biggest;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ValueListenableBuilder(
                    valueListenable: _view,
                    builder: (context, _, image) => InteractiveViewer(
                      key: const Key('portrait-crop'),
                      transformationController: _view,
                      minScale: 1,
                      maxScale: 4,
                      // Not zoomed in, a drag scrolls the page.
                      panEnabled: _zoom > 1.01,
                      child: image!,
                    ),
                    child: Image.memory(
                      picture.shown,
                      width: _frame.width,
                      height: _frame.height,
                      fit: BoxFit.fill,
                      gaplessPlayback: true,
                      semanticLabel: 'The created portrait',
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
      ValueListenableBuilder(
        valueListenable: _view,
        builder: (context, _, _) => Row(
          children: [
            const ExcludeSemantics(child: Text('Zoom')),
            Expanded(
              child: Slider(
                key: const Key('portrait-zoom'),
                min: 1,
                max: 4,
                value: _zoom.clamp(1, 4),
                onChanged: _creating ? null : _setZoom,
                semanticFormatterCallback: (value) =>
                    'Zoom ${(value * 100).round()} percent',
              ),
            ),
          ],
        ),
      ),
      Text(
        [
          'Zoom in and drag to choose the part to keep.',
          if (picture.cost case final cost?)
            'This picture cost '
                '${_dollars(cost)}.',
        ].join(' '),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: StorybookSpacing.small),
      if (_useError case final message?) ...[
        ErrorText(message),
        const SizedBox(height: StorybookSpacing.small),
      ],
      Wrap(
        spacing: StorybookSpacing.small,
        runSpacing: StorybookSpacing.small,
        children: [
          FilledButton(
            key: const Key('portrait-use'),
            onPressed: _creating ? null : () => _use(picture),
            child: const Text('Use this picture'),
          ),
          if (reports != null)
            TextButton.icon(
              key: const Key('portrait-report'),
              onPressed: _creating ? null : () => _report(reports, picture),
              icon: const Icon(Icons.outlined_flag),
              label: const Text('Report'),
            ),
        ],
      ),
    ];
  }
}

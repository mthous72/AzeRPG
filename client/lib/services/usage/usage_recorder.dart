import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'usage_log.dart';

/// The one place inputs are recorded (#967): a navigator observer for screens
/// and dialogs, and one pointer listener for taps. No screen or control calls
/// it, so a new control is recorded without anyone remembering to.
///
/// It records the kind of thing used, never what it shows: a control's type,
/// its string key and its icon, and a screen's type. Text is never read.
class UsageRecorder {
  UsageRecorder(this.log);

  final UsageLogStore log;

  late final NavigatorObserver observer = _UsageObserver(this);

  /// The most a press may move and still be a tap, in logical pixels.
  static const tapSlop = 18.0;

  /// The longest a press may last and still be a tap.
  static const tapTime = Duration(milliseconds: 600);

  /// The screens opened and not yet left, innermost last.
  final List<(Route<dynamic>, String)> _screens = [];
  final Map<int, _Press> _presses = {};
  bool _installed = false;

  /// Starts listening for taps. Safe to call twice.
  void start() {
    if (_installed) return;
    _installed = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  /// Stops listening for taps.
  void stop() {
    if (!_installed) return;
    _installed = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _presses.clear();
  }

  String get _screen => _screens.isEmpty ? 'Home' : _screens.last.$2;

  void _onPointer(PointerEvent event) {
    if (!log.enabled) return;
    if (event is PointerDownEvent) {
      // The widget under the finger is looked up now, before the tap changes
      // the screen.
      _presses[event.pointer] = _Press(
        event.position,
        event.timeStamp,
        _describe(event),
      );
    } else if (event is PointerMoveEvent) {
      final press = _presses[event.pointer];
      if (press != null && (event.position - press.start).distance > tapSlop) {
        press.moved = true;
      }
    } else if (event is PointerCancelEvent) {
      _presses.remove(event.pointer);
    } else if (event is PointerUpEvent) {
      final press = _presses.remove(event.pointer);
      if (press == null || press.moved) return;
      if (event.timeStamp - press.time > tapTime) return;
      final tapped = press.target;
      if (tapped == null) return;
      log.record(
        log.event(
          UsageEvent.tap,
          tapped.screen ?? _screen,
          control: tapped.control,
          key: tapped.key,
          icon: tapped.icon,
          within: tapped.within,
        ),
      );
    }
  }

  _Target? _describe(PointerDownEvent event) {
    try {
      final result = HitTestResult();
      WidgetsBinding.instance.hitTestInView(
        result,
        event.position,
        event.viewId,
      );
      final hit = <RenderObject>{
        for (final entry in result.path)
          if (entry.target is RenderObject) entry.target as RenderObject,
      };
      final root = WidgetsBinding.instance.rootElement;
      if (root == null || hit.isEmpty) return null;
      final chain = <Element>[];
      _deepestHit(root, hit, chain);
      return chain.isEmpty ? null : _target(chain);
    } catch (_) {
      // Recording is a convenience: it must never get in the way of a tap.
      return null;
    }
  }

  /// Fills [chain] with the path from [element] down to the element whose
  /// render object was hit and is painted last. Returns whether this subtree
  /// holds one.
  bool _deepestHit(
    Element element,
    Set<RenderObject> hit,
    List<Element> chain,
  ) {
    List<Element>? best;
    element.visitChildren((child) {
      // A later child is painted over an earlier one, so it wins.
      final branch = <Element>[];
      if (_deepestHit(child, hit, branch)) best = branch;
    });
    chain.add(element);
    if (best != null) {
      chain.addAll(best!);
      return true;
    }
    if (element is RenderObjectElement && hit.contains(element.renderObject)) {
      return true;
    }
    chain.removeLast();
    return false;
  }

  /// The control tapped and where it is, from the chain from the root down.
  _Target? _target(List<Element> chain) {
    var index = -1;
    String? control;
    for (var i = chain.length - 1; i >= 0 && control == null; i--) {
      control = _controlName(chain[i].widget);
      if (control != null) index = i;
    }
    if (control == null) {
      // A plain tap area, when no named control is under the finger.
      for (var i = chain.length - 1; i >= 0 && control == null; i--) {
        final widget = chain[i].widget;
        if ((widget is InkResponse && widget.onTap != null) ||
            (widget is GestureDetector && widget.onTap != null)) {
          control = 'Tap';
          index = i;
        }
      }
    }
    if (control == null) return null;
    var named = control;
    // A control built from another (an IconButton from a button, a switch
    // tile from a list tile) is named for the outer one.
    for (var i = index - 1; i >= 0 && i >= index - 3; i--) {
      final outer = _wrapperName(chain[i].widget);
      if (outer != null) {
        named = outer;
        index = i;
        break;
      }
    }
    // The key may sit on a widget just above the one that took the tap (a
    // SwitchListTile around its ListTile).
    String? key;
    var keyAt = index;
    for (var i = index; i >= 0 && i >= index - 3; i--) {
      key = _stringKey(chain[i].widget);
      if (key != null) {
        keyAt = i;
        break;
      }
    }
    String? within;
    for (var i = keyAt - 1; i >= 0 && within == null; i--) {
      within = _stringKey(chain[i].widget);
    }
    String? screen;
    for (var i = chain.length - 1; i >= 0 && screen == null; i--) {
      final widget = chain[i].widget;
      if (_isScreen(widget.runtimeType.toString())) {
        // An AlertDialog builds a Dialog, which is met first from below.
        final outer = i > 0 ? chain[i - 1].widget : null;
        screen = _screenName(outer is AlertDialog ? outer : widget);
      }
    }
    return _Target(named, key, _iconOf(chain[index].widget), within, screen);
  }

  static String? _wrapperName(Widget widget) => switch (widget) {
    IconButton() => 'IconButton',
    FloatingActionButton() => 'FloatingActionButton',
    SwitchListTile() => 'Switch',
    CheckboxListTile() => 'Checkbox',
    RadioListTile() => 'Radio',
    PopupMenuButton() => 'Menu',
    _ => null,
  };

  static String? _stringKey(Widget widget) {
    final key = widget.key;
    return key is ValueKey<String> ? key.value : null;
  }

  static String? _controlName(Widget widget) => switch (widget) {
    IconButton() => 'IconButton',
    ButtonStyleButton() => 'Button',
    FloatingActionButton() => 'FloatingActionButton',
    ListTile(enabled: true, onTap: != null) => 'ListTile',
    Switch() => 'Switch',
    SwitchListTile() => 'Switch',
    Checkbox() => 'Checkbox',
    CheckboxListTile() => 'Checkbox',
    Radio() => 'Radio',
    RadioListTile() => 'Radio',
    Slider() => 'Slider',
    TextField() => 'TextField',
    TextFormField() => 'TextField',
    PopupMenuButton() => 'Menu',
    PopupMenuItem() => 'MenuItem',
    DropdownMenuItem() => 'DropdownItem',
    DropdownButton() => 'Dropdown',
    ChoiceChip() => 'Chip',
    FilterChip() => 'Chip',
    ActionChip() => 'Chip',
    Tab() => 'Tab',
    SegmentedButton() => 'SegmentedButton',
    _ => null,
  };

  static int? _iconOf(Widget widget) {
    final icon = switch (widget) {
      IconButton(icon: final Icon i) => i,
      FloatingActionButton(child: final Icon i) => i,
      _ => null,
    };
    return icon?.icon?.codePoint;
  }

  /// Whether [name] reads as a page, a dialog or a sheet.
  static bool _isScreen(String name) =>
      !name.startsWith('_') &&
      (name.endsWith('Page') ||
          name.endsWith('Dialog') ||
          name.endsWith('Sheet'));

  /// Records a screen opened or left, naming it once it has been built. A
  /// route that shows no screen, dialog or sheet (a menu) is not recorded.
  void _route(String kind, Route<dynamic>? route) {
    if (route == null || !log.enabled) return;
    // Both wait for the next frame, so the tap that caused them (recorded
    // when the finger lifts, after its handler ran) comes first.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (kind == UsageEvent.back) {
        final at = _screens.indexWhere((entry) => entry.$1 == route);
        if (at < 0) return;
        final name = _screens.removeAt(at).$2;
        if (log.enabled) log.record(log.event(kind, name));
        return;
      }
      final name = _nameOf(route);
      if (name == null) return;
      _screens.add((route, name));
      if (log.enabled) log.record(log.event(kind, name));
    });
  }

  /// The name a screen is logged under: its type, and for a dialog built
  /// inline or by `confirm()` (all just an `AlertDialog`) the string key the
  /// caller gave it, as "AlertDialog #undo-turn". Only the key is read, never
  /// the title, which can hold a campaign or character name.
  static String _screenName(Widget widget) {
    final type = widget.runtimeType.toString();
    final key = widget is AlertDialog ? _stringKey(widget) : null;
    return key == null ? type : '$type #$key';
  }

  /// The type name of the page, dialog or sheet [route] shows.
  String? _nameOf(Route<dynamic> route) {
    final context = route is ModalRoute ? route.subtreeContext : null;
    if (context == null) return null;
    String? found;
    void walk(Element element, int depth) {
      if (found != null || depth > 40) return;
      if (_isScreen(element.widget.runtimeType.toString())) {
        found = _screenName(element.widget);
        return;
      }
      element.visitChildren((child) => walk(child, depth + 1));
    }

    (context as Element).visitChildren((child) => walk(child, 0));
    return found;
  }
}

class _Press {
  _Press(this.start, this.time, this.target);

  final Offset start;
  final Duration time;
  final _Target? target;
  bool moved = false;
}

class _Target {
  const _Target(this.control, this.key, this.icon, this.within, this.screen);

  final String control;
  final String? key;
  final int? icon;
  final String? within;
  final String? screen;
}

class _UsageObserver extends NavigatorObserver {
  _UsageObserver(this._recorder);

  final UsageRecorder _recorder;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _recorder._route(UsageEvent.open, route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _recorder._route(UsageEvent.open, newRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _recorder._route(UsageEvent.back, route);
}

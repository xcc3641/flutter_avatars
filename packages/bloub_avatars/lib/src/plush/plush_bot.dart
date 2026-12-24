import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/colors.dart';
import '../core/engine.dart';
import '../core/expressions.dart';
import '../core/gaze.dart';
import '../core/shapes.dart';
import '../core/states.dart';
import '../flat/avatar_host.dart';
import '../flat/player.dart';
import 'assets.dart';
import 'catalogue.dart';
import 'motion.dart';
import 'plush_layer.dart';
import 'transition.dart';

/// A textured, plush avatar: a preset [character], or a custom [shape] tinted
/// with [color].
///
/// ```dart
/// PlushBot(character: PlushCharacter.nexo, size: 96, state: PlushState.thinking)
/// PlushBot(shape: BloubShape.triangle, color: Color(0xFFFFAB31), state: PlushState.wide)
/// ```
class PlushBot extends StatefulWidget {
  const PlushBot({
    super.key,
    this.character,
    this.shape = BloubShape.circle,
    this.color = const Color(0xFF0A0A0C),
    this.state = PlushState.idle,
    this.expression,
    this.transition = PlushTransition.flip,
    this.eyeScale = 1,
    this.size = 320,
    this.fps,
    this.paused = false,
    this.frozenAt,
    this.follow = false,
    this.initialPhase,
    this.semanticLabel,
  });

  /// Preset that overrides [shape] and [color] and supplies the default face.
  final PlushCharacter? character;

  /// Body shape when no [character] is selected.
  final BloubShape shape;

  /// Tint for a custom shape. Only RGB is used.
  final Color color;

  /// Plush animation to display.
  final PlushState state;

  /// Face for idle and thinking. Other states supply their own expressions.
  final BloubExpression? expression;

  /// How to switch characters, shapes or colours.
  final PlushTransition transition;

  /// Multiplier for eye size and spacing. Set to 0 to hide the eyes.
  final double eyeScale;

  /// Width and height in logical pixels. Defaults to 320.
  final double size;

  /// Maximum frames per second. `null` or 0 follows the display.
  final double? fps;

  /// Stop at rest after transitions settle.
  final bool paused;

  /// Show a fixed pose at this many seconds. Body changes skip their
  /// transition while frozen.
  final double? frozenAt;

  /// Follow a mouse or pen while idle.
  final bool follow;

  /// Starting offset in seconds, read once on mount.
  final double? initialPhase;

  /// Accessible description. Defaults to "Animated plush Bloub avatar".
  final String? semanticLabel;

  @override
  State<PlushBot> createState() => _PlushBotState();
}

final Map<PlushState, GazeScript> _frozenGazes = {
  for (final s in PlushState.values) s: (double _) => lookOf(s),
};

DotsTrack _track(bool on) => on
    ? DotsTrack(
        phase: noDots.phase, at: noDots.at, from: 1, on: true, exit: noDots.exit)
    : noDots;

class _PlushBotState extends State<PlushBot> with AvatarHost<PlushBot> {
  final PlushScene _scene = PlushScene();
  final ValueNotifier<int> _repaint = ValueNotifier(0);
  late final Listenable _listenable = Listenable.merge([player, _repaint]);

  // Textures that failed to load. They are not retried.
  static final Set<String> _broken = {};
  PlushState? _previous;
  late Look _lastLook;
  late GazeScript _gaze;
  bool _initialized = false;

  bool get _frozen => widget.frozenAt != null;

  int get _rgb => widget.color.toARGB32() & 0xFFFFFF;

  Color get _requestedInk =>
      widget.character?.ink ?? Color(0xFF000000 | _rgb);

  BloubShape get _requestedShape => widget.character?.shape ?? widget.shape;

  String get _bodyFile =>
      widget.character?.body ?? shapeBody(_requestedShape);

  List<PlushPad> get _requestedPads => widget.character?.pads ?? genericPads;

  bool get _showEyes =>
      widget.state != PlushState.asleep && widget.eyeScale != 0;

  // ---- Resolution of the requested body -----------------------------------

  String get _bodyKey =>
      widget.character != null ? _bodyFile : '$_rgb $_bodyFile';

  ui.Image? _requestedImage() {
    if (_broken.contains(_bodyKey)) return null;
    final character = widget.character;
    if (character != null) {
      final image = PlushAssets.peek(_bodyFile);
      if (image == null) _await(PlushAssets.load(_bodyFile), _bodyKey);
      return image;
    }
    final image = PlushAssets.peekTinted(_bodyFile, _rgb);
    if (image == null) _await(PlushAssets.tinted(_bodyFile, _rgb), _bodyKey);
    return image;
  }

  BodySpec _requested() {
    final ink = _requestedInk;
    final shape = _requestedShape;
    return BodySpec(
      key: '${hexOf(ink)}|$_bodyFile',
      ink: ink,
      file: _bodyFile,
      image: _requestedImage(),
      radii: shape.radii,
      shapeIndex: shape.index,
      pads: _requestedPads,
      face: widget.character?.face,
      character: widget.character,
    );
  }

  final Set<Future<Object?>> _awaiting = {};

  void _await(Future<Object?> future, String key) {
    if (!_awaiting.add(future)) return;
    future.then((_) {
      _awaiting.remove(future);
      if (mounted) _reconcile();
    }, onError: (Object _) {
      _awaiting.remove(future);
      _broken.add(key);
      if (mounted) _reconcile();
    });
  }

  Map<String, ui.Image>? _eyeImages() {
    if (!_showEyes) return null;
    final out = <String, ui.Image>{};
    var complete = true;
    for (final pad in _requestedPads) {
      for (final file in [pad.x, pad.y]) {
        final image = PlushAssets.peek(file);
        if (image == null) {
          complete = false;
          if (_broken.contains(file)) return null;
          _await(PlushAssets.load(file), file);
        } else {
          out[file] = image;
        }
      }
    }
    return complete ? out : null;
  }

  ui.Image? _ballTint(int rgb) {
    final image = PlushAssets.peekTinted(ballFile, rgb);
    if (image == null && !_broken.contains('$rgb $ballFile')) {
      _await(PlushAssets.tinted(ballFile, rgb), '$rgb $ballFile');
    }
    return image;
  }

  // ---- Derived values -------------------------------------------------------

  BodySpec get _body => _scene.change.body;

  // Without any loaded body, draw the flat avatar instead.
  bool get _fallback =>
      _scene.change.after.image == null && _broken.contains(_bodyKey);

  BloubExpression get _base =>
      (_body.face as BloubExpression?) ?? BloubExpression.neutral;

  BloubExpression get _face =>
      faceOf(widget.state, _base) ?? widget.expression ?? _base;

  List<PlushPad> get _pads => widget.state == PlushState.failed
      ? failedPads(_body.pads, _base)
      : _body.pads;

  @override
  bool get hostFollows =>
      widget.follow && widget.state == PlushState.idle && !_frozen;

  @override
  BotSettings get hostSettings {
    if (!_initialized) _initialize();
    final fallback = _fallback;
    final state = widget.state;
    return BotSettings(
      shape: fallback
          ? _requestedShape
          : BloubShape.values[_body.shapeIndex],
      expression: _face,
      state: fallback && state == PlushState.thinking
          ? BloubState.thinking
          : engineState(state),
      follow: widget.follow && state == PlushState.idle,
      gaze: _frozen ? _frozenGazes[state] : _gaze,
      paused: widget.paused,
      frozenAt: widget.frozenAt,
      initialPhase: widget.initialPhase,
      fps: widget.fps,
      cut: _scene.change.transition == PlushTransition.cut ? _body.key : null,
    );
  }

  void _initialize() {
    _initialized = true;
    final state = widget.state;
    _scene.change =
        BodyChange.settled(_requested(), widget.transition);
    _previous = state == PlushState.failed && !_frozen ? null : state;
    _lastLook = lookOf(state);
    _gaze = (_) => lookOf(state);
    _scene.dots = _track(state == PlushState.thinking);
    _scene.zs = _track(state == PlushState.asleep);
  }

  @override
  void initState() {
    super.initState();
    if (_previous != widget.state) _enterState();
    _reconcile();
  }

  // Port of the state effect: gaze script, dot fades and pad fades.
  void _enterState() {
    final state = widget.state;
    final before = _previous;
    final t = player.clock;
    final frozen = _frozen;
    final script = frozen ? _frozenGazes[state]! : enter(_lastLook, state);
    _gaze = (time) => _lastLook = script(time);
    if (frozen) {
      _lastLook = lookOf(state);
      _scene.padFade = noPadFade;
    } else if (before != null &&
        (before == PlushState.failed) != (state == PlushState.failed)) {
      final from = before == PlushState.failed
          ? failedPads(_body.pads, _base)
          : _body.pads;
      _scene.padFade = padFadeToggle(_scene.padFade, from, t);
    }
    DotsTrack toggle(DotsTrack current, bool on) =>
        frozen ? _track(on) : dotsToggle(current, on, t, state);
    _scene.dots = toggle(_scene.dots, state == PlushState.thinking);
    _scene.zs = toggle(_scene.zs, state == PlushState.asleep);
    _previous = state;
    player.hold(math.max(
        math.max(morphOf(state), state == PlushState.failed ? shakeTime : 0),
        math.max(emerge, BotEngine.shapeMorph)));
  }

  @override
  void didUpdateWidget(PlushBot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != _previous || widget.frozenAt != oldWidget.frozenAt) {
      if (widget.state != _previous) _enterState();
    }
    _reconcile(update: false);
    hostUpdate();
  }

  // Port of the body-change effect: start, restart or settle transitions.
  void _reconcile({bool update = true}) {
    final change = _scene.change;
    final requested = _requested();
    final eyes = _eyeImages();
    final waitingForEyes = _showEyes && eyes == null;
    final fallback = _fallback;
    final mode = _frozen || fallback || change.after.image == null
        ? PlushTransition.cut
        : widget.transition;
    final replacing = requested.key != change.after.key ||
        !identical(requested.image, change.after.image);
    final prepared = replacing && requested.image != null && !waitingForEyes;
    final restart = !change.switched && !replacing && waitingForEyes;

    if (restart) {
      _scene.change = BodyChange.settled(change.before, change.transition);
    } else if (prepared) {
      if (mode == PlushTransition.cut) {
        _scene.change = BodyChange.settled(requested, mode);
      } else if (change.startTime == double.negativeInfinity) {
        player.hold(transitionDuration(mode));
        _scene.change = BodyChange(
          before: change.after,
          after: requested,
          transition: mode,
          startTime: player.clock,
          switched: transitionFrame(mode, 0).switched,
        );
      }
    }
    if (eyes != null) _scene.eyeImages = eyes;
    _syncScene();
    if (update) hostUpdate();
    _repaint.value++;
  }

  void _syncScene() {
    final s = _scene;
    s.frozen = _frozen;
    s.fallback = _fallback;
    s.pads = _pads;
    s.eyeScale = widget.eyeScale;
    s.ink = _fallback ? _requestedInk : _body.ink;
    final state = widget.state;
    s.dot = !_fallback && state == PlushState.thinking
        ? _ballTint(_body.ink.toARGB32() & 0xFFFFFF)
        : s.dot;
    s.notif = !_fallback && state == PlushState.notify
        ? _ballTint(bloubNotifBlue.toARGB32() & 0xFFFFFF)
        : s.notif;
  }

  @override
  void afterHostTick() {
    final change = _scene.change;
    if (change.startTime == double.negativeInfinity) return;
    final step = _frozen
        ? finalFrame
        : transitionFrame(change.transition, player.clock - change.startTime);
    if (step.finished) {
      _scene.change = BodyChange.settled(change.after, change.transition);
      _reconcile();
    } else if (step.switched != change.switched) {
      change.switched = step.switched;
      _syncScene();
      hostUpdate();
    }
  }

  @override
  void dispose() {
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.semanticLabel ?? 'Animated plush Bloub avatar',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _PlushPainter(this, _listenable),
        ),
      ),
    );
  }
}

class _PlushPainter extends CustomPainter {
  _PlushPainter(this.state, Listenable repaint) : super(repaint: repaint);

  final _PlushBotState state;

  @override
  void paint(Canvas canvas, Size size) {
    final player = state.player;
    paintPlush(canvas, size, player.frame, player.time, player.clock,
        state._scene, state.widget.eyeScale == 0);
  }

  @override
  bool shouldRepaint(_PlushPainter old) => true;
}

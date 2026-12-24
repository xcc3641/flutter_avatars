import 'dart:async';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart';

import '../core/cycles.dart';
import '../core/engine.dart';
import '../core/expressions.dart';
import '../core/gaze.dart';
import '../core/geometry.dart';
import '../core/math.dart';
import '../core/shapes.dart';
import '../core/states.dart';

/// Widget configuration read by [BotPlayer].
@immutable
class BotSettings {
  const BotSettings({
    this.shape = BloubShape.circle,
    this.expression,
    this.state,
    this.cycle,
    this.playing = false,
    this.block,
    this.elapsed,
    this.follow = false,
    this.gaze,
    this.paused = false,
    this.frozenAt,
    this.initialPhase,
    this.fps,
    this.cut,
    this.onBlockChange,
    this.onStateChange,
    this.onElapsedChange,
  });

  final BloubShape shape;
  final BloubExpression? expression;
  final BloubState? state;
  final List<Block>? cycle;
  final bool playing;
  final int? block;
  final double? elapsed;
  final bool follow;
  final GazeScript? gaze;
  final bool paused;
  final double? frozenAt;
  final double? initialPhase;
  final double? fps;

  /// Changing this key applies shape and face changes without morphing.
  final Object? cut;
  final ValueChanged<int>? onBlockChange;
  final ValueChanged<BloubState>? onStateChange;
  final ValueChanged<double>? onElapsedChange;

  bool get standalone => cycle == null && !playing && block == null;
  List<Block> get blocks => cycle ?? _defaultBlocks;
  List<double> get radii => shape.radii;
  BloubExpression get face => expression ?? BloubExpression.neutral;
}

final List<Block> _defaultBlocks = List.unmodifiable(defaultCycle());

void _enterBlock(BotEngine engine, BloubState state, double start) {
  if (state == engine.state) {
    engine.reset(state, start);
  } else {
    engine.setState(state, start);
  }
}

/// Owns a [BotEngine] and its clock for the lifetime of one avatar. A Dart
/// port of upstream `createPlayer`, without the DOM.
///
/// The host calls [tick] with frame timestamps while [live] is true, feeds
/// pointer positions to [pointerMoved], and listens for new frames.
class BotPlayer extends ChangeNotifier {
  BotPlayer(BotSettings initial,
      {required this.box, required this.viewport, required this.onLive})
      : _props = initial {
    final props = _props;
    final initialPhase =
        props.frozenAt == null ? (props.initialPhase ?? 0.0) : 0.0;
    final start = props.standalone
        ? (index: 0, elapsed: initialPhase)
        : blockAt(props.blocks, initialPhase);
    final blocks = props.blocks;
    _index = props.block != null &&
            props.block! >= 0 &&
            props.block! < blocks.length
        ? props.block!
        : start.index;
    _elapsed = blocks.isNotEmpty
        ? (props.elapsed ?? (props.block == null ? start.elapsed : 0.0))
        : 0.0;
    final firstState = props.state ??
        (_index < blocks.length ? blocks[_index].state : BloubState.idle);
    final fromCycle = !props.standalone &&
        blocks.isNotEmpty &&
        props.state == null &&
        props.block == null &&
        props.elapsed == null;
    _phase = fromCycle ? offsetOf(blocks, _index) + _elapsed : initialPhase;
    _engine = _engineAt(firstState, fromCycle ? _index : null);
    if (!fromCycle) _engine.reset(firstState, _phase - _elapsed);
    _gazeSince = fromCycle ? 0 : _phase;
    if (props.frozenAt == null && props.gaze != null && !props.follow) {
      _engine.setLook(props.gaze!(_phase - _gazeSince), _phase, 0);
    }
    _frameAt = props.frozenAt ?? _phase;
    _frame = props.frozenAt == null
        ? _engine.sample(_phase)
        : _snapshot(firstState, _frameAt);
    _clock = _phase;
    _blockStart = _clock - _elapsed;
    _liveGaze = props.gaze;
  }

  /// Global rectangle of the avatar, or `null` when it has no size.
  final Rect? Function() box;

  /// Size of the viewport for normalizing pointer offsets.
  final Size Function() viewport;

  /// Called when [live] may have changed.
  final VoidCallback onLive;

  BotSettings _props;
  late int _index;
  late double _elapsed;
  late double _phase;
  late BotEngine _engine;
  late double _gazeSince;
  late double _frameAt;
  late BotFrame _frame;
  late double _clock;
  late double _blockStart;
  GazeScript? _liveGaze;

  int _lastRenderedBlock = -1;
  BloubState? _manualState;
  bool _stirring = true;
  double _heldUntil = double.negativeInfinity;
  bool _mounted = false;
  bool _running = false;
  double? _last;
  double _next = double.negativeInfinity;

  Offset? _pointer;
  bool _aiming = false;
  double _releaseUntil = double.negativeInfinity;
  double _turnSince = 0;

  /// The engine, for state queries.
  BotEngine get engine => _engine;

  /// Current settings.
  BotSettings get settings => _props;

  /// The most recent frame.
  BotFrame get frame => _frame;

  /// Live playback clock in seconds.
  double get clock => _clock;

  /// Sampled time of [frame] in seconds.
  double get time => _frameAt;

  /// Whether the host should deliver frames.
  bool get live =>
      _mounted &&
      _props.frozenAt == null &&
      (!_props.paused || _tracking() || _stirring);

  BotEngine _engineAt(BloubState state, [int? block]) {
    final blocks = _props.blocks;
    final first = block == null ? state : blocks[0].state;
    final sample = BotEngine(
      scale: bodyRadius,
      initial: first,
      shape: _props.radii,
      expression: _props.face,
    );
    if (block != null) {
      var at = 0.0;
      for (var i = 1; i <= block; i++) {
        at += blocks[i - 1].duration;
        _enterBlock(sample, blocks[i].state, at);
      }
    }
    return sample;
  }

  // Still frames never change the running transition or clock.
  BotFrame _snapshot(BloubState state, double seconds, [int? block]) {
    final sample = _engineAt(state, block);
    final gaze = _props.gaze;
    if (gaze != null) sample.setLook(gaze(seconds), seconds, 0);
    return sample.sample(seconds);
  }

  void _draw(double seconds, [BotFrame? still]) {
    _frameAt = seconds;
    final next = still ?? _engine.sample(seconds);
    if (still == null) {
      _manualState = null;
      _lastRenderedBlock = -1;
    }
    _frame = next;
    notifyListeners();
  }

  void _sync() {
    final isLive = live;
    if (isLive != _running) {
      _running = isLive;
      _last = null;
      _next = double.negativeInfinity;
      onLive();
    }
  }

  /// Delay pausing by [seconds] of playback time so transitions can finish.
  void hold(double seconds) {
    if (_clock + seconds > _heldUntil) _heldUntil = _clock + seconds;
    _stirring = true;
    _sync();
  }

  bool _inUpdate = false;

  // Defer callbacks raised while the framework is building.
  void _emit(VoidCallback call) =>
      _inUpdate ? scheduleMicrotask(call) : call();

  void _apply(int i, [double from = 0, bool notify = false]) {
    final blocks = _props.blocks;
    if (i < 0 || i >= blocks.length || !from.isFinite) return;
    final block = blocks[i];
    final moved = _index != i;
    _index = i;
    _elapsed = from < 0 ? 0 : from;
    _blockStart = _clock - _elapsed;
    _manualState = null;
    _lastRenderedBlock = -1;
    _enterBlock(_engine, block.state, _blockStart);
    final p = _props;
    final elapsed = _elapsed;
    _emit(() {
      if (notify && moved) p.onBlockChange?.call(i);
      p.onElapsedChange?.call(elapsed);
      p.onStateChange?.call(block.state);
    });
    hold(0);
  }

  /// Move live playback to block [index] and an optional [offset] in seconds.
  void seek(int index, [double offset = 0]) => _apply(index, offset, true);

  /// Draw a frame at [seconds] into the cycle without moving the clock.
  void renderAt(double seconds) {
    final blocks = _props.blocks;
    if (blocks.isEmpty || !seconds.isFinite) return;
    final position = blockAt(blocks, seconds);
    final state = blocks[position.index].state;
    final time = offsetOf(blocks, position.index) + position.elapsed;
    final frame = _snapshot(state, time, position.index);
    if (position.index != _lastRenderedBlock) {
      _lastRenderedBlock = position.index;
      _manualState = state;
      final p = _props;
      _emit(() => p.onStateChange?.call(state));
    }
    _draw(seconds, frame);
  }

  /// Report a non-touch pointer position in global coordinates, or `null`
  /// when it leaves.
  void pointerMoved(Offset? position) => _pointer = position;

  void _release() {
    if (!_aiming) return;
    _releaseUntil = _clock + turnTime;
    if (_props.gaze == null) _engine.setLook(null, _clock, turnTime);
    hold(turnTime);
    _aiming = false;
  }

  bool _tracking() => _props.follow && _engine.state.def.baseFace;

  void _aim() {
    final rect = box();
    if (rect == null || rect.width == 0 || rect.height == 0) return;
    if (!_aiming) {
      // Continue an active gaze or release from its current pose.
      _turnSince = _clock < _releaseUntil ||
              (_props.gaze != null && _clock > _phase)
          ? double.negativeInfinity
          : _clock;
    }
    final view = viewport();
    final halfWidth = view.width / 2 < 1 ? 1.0 : view.width / 2;
    final halfHeight = view.height / 2 < 1 ? 1.0 : view.height / 2;
    final p = _pointer;
    _engine.setLook(
      lookTarget(
        nx: p != null ? clamp((p.dx - rect.center.dx) / halfWidth, -1, 1) : 0,
        ny: p != null ? clamp((p.dy - rect.center.dy) / halfHeight, -1, 1) : 0,
        turnProgress: easeOutQuint(clamp((_clock - _turnSince) / turnTime)),
        pointer: p != null,
      ),
      _clock,
      // The first 360° target already faces forward. Only smooth subsequent
      // samples.
      _clock == _turnSince ? 0 : BotEngine.lookMorph,
    );
    _aiming = true;
  }

  /// Advance to the frame timestamp [ms] (milliseconds, monotonic).
  void tick(double ms) {
    final fps = _props.fps;
    final budgetMs = fps != null && fps > 0 ? 1000 / fps : 0.0;
    if (budgetMs > 0) {
      // Keep fractional frame intervals, but skip missed frames after a stall.
      if (_next - ms > 0.25) return;
      _next = (ms - _next >= budgetMs ? ms : _next) + budgetMs;
    }

    final budget = budgetMs / 1000;
    final dt = _last != null
        ? ((ms - _last!) / 1000).clamp(double.negativeInfinity, 0.064 + budget)
        : 0.0;
    _last = ms;
    _clock += dt;

    final blocks = _props.blocks;
    final current = _index < blocks.length ? blocks[_index] : null;
    if (_props.playing &&
        !_props.paused &&
        current != null &&
        current.duration > 0) {
      _elapsed = _clock - _blockStart;
      if (_elapsed + timeEpsilon >= current.duration) {
        final position =
            blockAt(blocks, offsetOf(blocks, _index) + _elapsed);
        // Count boundaries by time, even across laps. Bound the work for tiny
        // durations.
        final end = _clock - position.elapsed;
        final limit = blocks.length > 256 ? blocks.length : 256;
        var at = _blockStart + current.duration;
        for (var step = 1;
            step <= limit && at < end - timeEpsilon;
            step++) {
          final block = blocks[(_index + step) % blocks.length];
          _enterBlock(_engine, block.state, at);
          at += block.duration;
        }
        seek(position.index, position.elapsed);
      } else {
        _props.onElapsedChange?.call(_elapsed);
      }
    }

    if (_tracking()) {
      _aim();
    } else {
      _release();
      final gaze = _props.gaze;
      if (gaze != null) {
        final remaining =
            _releaseUntil - _clock > 0 ? _releaseUntil - _clock : 0.0;
        _engine.setLook(gaze(_clock - _gazeSince), _clock,
            remaining < BotEngine.lookMorph ? remaining : BotEngine.lookMorph);
      }
    }

    _draw(_clock);

    if (_props.paused &&
        !_tracking() &&
        _clock >= _heldUntil &&
        _engine.quiet(_clock)) {
      _stirring = false;
      _sync();
    }
  }

  void _updateFollow() {
    if (!(_props.follow && _props.frozenAt == null)) {
      _release();
    }
  }

  void _updateGaze() {
    if (_props.gaze != null) {
      _gazeSince = _clock;
      hold(0);
    } else {
      _engine.setLook(null, _clock);
      hold(BotEngine.lookMorph);
    }
  }

  /// Apply new widget settings.
  void update(BotSettings next) {
    _inUpdate = true;
    try {
      _update(next);
    } finally {
      _inUpdate = false;
    }
  }

  void _update(BotSettings next) {
    final previous = _props;
    _props = next;
    final props = next;

    if (props.fps != previous.fps) {
      _next = double.negativeInfinity;
    }

    if (props.frozenAt == null && props.gaze != _liveGaze) {
      _liveGaze = props.gaze;
      _updateGaze();
    }

    if (props.follow != previous.follow ||
        props.frozenAt != previous.frozenAt) {
      _updateFollow();
    }

    // A seek can be echoed back through controlled props. Keep its fractional
    // offset.
    final blocks = props.blocks;
    final block = props.block != null &&
            props.block! >= 0 &&
            props.block! < blocks.length
        ? props.block
        : null;
    final moved =
        block != null && block != _index && block != previous.block;
    final changedCycle = !listEquals(blocks, previous.blocks);
    final leavingCycle = changedCycle && (props.standalone || blocks.isEmpty);
    final refilled =
        previous.blocks.isEmpty && blocks.isNotEmpty && !props.standalone;

    if (leavingCycle) {
      _index = 0;
      _elapsed = 0;
      _blockStart = _clock;
    }

    final current = _index < blocks.length ? blocks[_index] : null;
    final selected = props.state ?? current?.state ?? BloubState.idle;
    final echoed = _manualState != null &&
        props.state == _manualState &&
        props.frozenAt == previous.frozenAt;
    final changedState =
        leavingCycle || (props.state != previous.state && !echoed);
    _manualState = null;

    if (changedCycle) _lastRenderedBlock = -1;

    // The current pose keeps animating while the cycle is stopped.
    final resuming = props.playing &&
        !props.paused &&
        (!previous.playing || previous.paused);
    final offset = props.elapsed ?? _elapsed;

    if (refilled || moved) {
      _apply(block ?? 0);
    } else if (changedCycle && blocks.isNotEmpty && _index >= blocks.length) {
      seek(blocks.length - 1);
    } else if (resuming &&
        current != null &&
        (offset != _elapsed ||
            (!previous.playing && current.state != _engine.state))) {
      _apply(_index, offset);
    } else if (changedCycle &&
        !props.standalone &&
        current != null &&
        current.state != _engine.state) {
      final duration = current.duration;
      _apply(_index, duration > 0 ? _phase % duration : 0);
    } else if (changedState && _engine.state != selected) {
      if (props.frozenAt == null) {
        _engine.setState(selected, _clock);
      } else {
        _engine.reset(selected, _clock);
      }
      hold(0);
    }

    if (leavingCycle && blocks.isEmpty && props.frozenAt == null) {
      _emit(() {
        props.onElapsedChange?.call(0);
        props.onStateChange?.call(selected);
      });
    }

    // The clock keeps advancing while transitions settle, but block time
    // stays put.
    if (resuming &&
        current != null &&
        (_clock - _blockStart - _elapsed).abs() > timeEpsilon) {
      _blockStart = _clock - _elapsed;
      _engine.setPoseTime(_elapsed, _clock);
    }

    // Swap the face with its texture, even when the next frame is far away.
    final cut = props.cut != null && props.cut != previous.cut;
    final morphAt = cut || props.frozenAt != null
        ? _clock - BotEngine.shapeMorph
        : _clock;
    final changedShape = props.shape != previous.shape;
    final changedFace = props.face != previous.face;

    if (changedShape) _engine.setShape(props.radii, morphAt);
    if (changedFace) _engine.setExpression(props.face, morphAt);

    if ((!cut && (changedShape || changedFace)) ||
        (props.paused && !previous.paused) ||
        (props.frozenAt == null && previous.frozenAt != null)) {
      hold(0);
    }

    if (props.frozenAt != null &&
        (props.frozenAt != previous.frozenAt ||
            changedState ||
            props.gaze != previous.gaze ||
            changedFace ||
            changedShape ||
            moved ||
            changedCycle)) {
      _lastRenderedBlock = -1;
      _draw(props.frozenAt!,
          _snapshot(props.state ?? _engine.state, props.frozenAt!));
    } else if (cut && props.frozenAt == null) {
      _draw(_clock);
    }

    _sync();
  }

  /// Start delivering frames once attached.
  void mount() {
    _inUpdate = true;
    try {
      _mount();
    } finally {
      _inUpdate = false;
    }
  }

  void _mount() {
    _mounted = true;
    _updateFollow();
    final p = _props;
    if (p.frozenAt == null &&
        (p.cycle != null || p.playing || p.state == null)) {
      final elapsed = _elapsed;
      final state = _engine.state;
      _emit(() {
        p.onElapsedChange?.call(elapsed);
        p.onStateChange?.call(state);
      });
    }
    _sync();
  }

  /// Stop delivering frames.
  void unmount() {
    _mounted = false;
    _sync();
  }
}

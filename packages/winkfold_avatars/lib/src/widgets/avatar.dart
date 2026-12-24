import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../css/stylesheet.dart';
import '../data/data.dart';
import '../engine/engine.dart';
import '../model.dart';
import '../render/scene.dart';
import '../render/scene_factory.dart';

/// Converts a [Color] to the `#RRGGBB` form Winkfold's engine expects.
/// Alpha is dropped: avatar colors are always opaque.
String colorToHex(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Corner radius of a photo or frame for [shape] at [size], as upstream's
/// `shapeBorderRadius`.
BorderRadius avatarBorderRadius(AvatarShape shape, double size) => switch (shape) {
      AvatarShape.square => BorderRadius.zero,
      AvatarShape.squircle => BorderRadius.circular((size * 0.24).roundToDouble()),
      _ => BorderRadius.circular(size / 2),
    };

/// An animated, interactive Winkfold avatar.
///
/// The character is picked deterministically from [name] (or pinned with
/// [avatar]) and drawn natively, including the idle animation, pointer
/// tracking, tap "pop" and profile reactions.
class WinkfoldAvatar extends StatefulWidget {
  const WinkfoldAvatar({
    super.key,
    this.name,
    this.variant,
    this.avatar,
    this.size = 40,
    this.colors,
    this.shape,
    this.square,
    this.motion = AvatarMotion.auto,
    this.interactive = false,
    this.reaction,
    this.background,
    this.title,
    this.src,
    this.image,
    this.active = false,
    this.onTap,
    this.onReaction,
    this.focusNode,
    this.autofocus = false,
    this.pool,
  });

  /// Seed for picking the character and palette color. Blank means
  /// `"Winkfold"`, like upstream.
  final String? name;

  /// Which packs a name-seeded avatar is drawn from. Defaults to
  /// [AvatarVariant.all] (doodles, blocks and profiles).
  final AvatarVariant? variant;

  /// Pins a character by id (`"blocks/sunny-grin"`) or slug.
  final String? avatar;

  /// Width and height in logical pixels.
  final double size;

  /// A palette; one color is picked per name. See `WinkfoldPalettes`.
  final List<Color>? colors;

  /// Frame shape; defaults to [AvatarShape.auto] (or follows [square]).
  final AvatarShape? shape;

  /// boring-avatars compatibility: `true` = square, `false` = circle.
  final bool? square;

  /// When the idle animation plays.
  final AvatarMotion motion;

  /// Enables eye tracking / face tilt, tap pop, profile reactions and
  /// keyboard activation.
  final bool interactive;

  /// Plays a profile reaction (controlled). When set, taps do not cycle
  /// reactions on their own.
  final ProfileReaction? reaction;

  /// Backdrop color behind the character.
  final Color? background;

  /// Accessible label. Interactive avatars fall back to the character name.
  final String? title;

  /// Photo URL. Shown instead of the avatar until it fails to load.
  final String? src;

  /// Photo provider; takes precedence over [src].
  final ImageProvider? image;

  /// With [AvatarMotion.hover], forces the animation on (upstream's
  /// `data-wf-active`).
  final bool active;

  final VoidCallback? onTap;

  /// Called when a profile reaction starts.
  final ValueChanged<ProfileReaction>? onReaction;

  final FocusNode? focusNode;
  final bool autofocus;

  /// Character pool; defaults to all 86 avatars.
  final List<CompiledAvatar>? pool;

  @override
  State<WinkfoldAvatar> createState() => _WinkfoldAvatarState();
}

class _WinkfoldAvatarState extends State<WinkfoldAvatar> with SingleTickerProviderStateMixin {
  late final Duration _origin = SchedulerBinding.instance.currentSystemFrameTimeStamp;
  final _repaint = _Repaint();
  late final Ticker _ticker = createTicker((_) => _onTick());

  BuiltAvatar? _built;
  AvatarScene? _scene;
  String? _sceneKey;

  ProfileReaction? _localReaction;
  int _cycleIndex = 0;
  Timer? _reactionTimer;
  Timer? _popTimer;

  bool _hovered = false;
  bool _pressed = false;
  bool _focusVisible = false;
  bool _tracking = false;
  Map<String, String> _vars = const {};
  ImageProvider? _failedImage;

  /// Milliseconds on the frame clock, so every avatar on screen shares one
  /// timeline and tests can drive it with `pump`.
  double get _now => (SchedulerBinding.instance.currentSystemFrameTimeStamp - _origin).inMicroseconds / 1000;

  bool get _tracksPointer =>
      widget.interactive && _built != null && _built!.resolved.pack != AvatarPack.profiles;

  bool get _isProfiles => _built?.resolved.pack == AvatarPack.profiles;

  ImageProvider? get _imageProvider =>
      widget.image ?? (widget.src == null || widget.src!.isEmpty ? null : NetworkImage(widget.src!));

  @override
  void dispose() {
    _reactionTimer?.cancel();
    _popTimer?.cancel();
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _onTick() {
    final scene = _scene;
    if (scene == null) return;
    _repaint.notify();
    if (!scene.wantsFrames) _ticker.stop();
  }

  void _kick() {
    _repaint.notify();
    if (!_ticker.isActive) _ticker.start();
  }

  void _ensureScene(bool reducedMotion) {
    final w = widget;
    final pool = w.pool ?? allAvatars;
    final colors = w.colors?.map(colorToHex).toList();
    final bg = w.background == null ? null : colorToHex(w.background!);
    final includeReaction = w.interactive || w.reaction != null;
    final key = Object.hash(
      identityHashCode(pool),
      w.name,
      w.variant,
      w.avatar,
      colors == null ? null : Object.hashAll(colors),
      w.shape,
      w.square,
      bg,
      w.motion,
      w.interactive,
      includeReaction,
    ).toString();
    if (key != _sceneKey) {
      _sceneKey = key;
      _built = buildAvatar(
        pool,
        name: w.name,
        variant: w.variant,
        avatar: w.avatar,
        colors: colors,
        shape: w.shape,
        square: w.square,
        background: bg,
      );
      _scene = createAvatarScene(
        _built!,
        motion: w.motion,
        interactive: w.interactive,
        includeReactionCss: includeReaction,
        reducedMotion: reducedMotion,
        now: _now,
      );
      _localReaction = null;
      _tracking = false;
      _vars = const {};
    }
    _scene!.environment = MediaEnvironment(reducedMotion: reducedMotion);
    _sync();
  }

  /// Pushes widget state onto the scene's root, like upstream sets data
  /// attributes and inline custom properties on the `<svg>`.
  void _sync() {
    final scene = _scene;
    if (scene == null) return;
    scene.now = _now;
    final activeReaction = widget.reaction ?? _localReaction;
    scene
      ..setRootAttribute('data-pa-reaction', _isProfiles ? activeReaction?.name : null)
      ..setRootAttribute('data-wf-active', widget.active ? 'true' : null)
      ..setRootAttribute('data-wf-tracking', _tracking ? 'true' : null)
      ..setPseudoClass('hover', _hovered || _pressed)
      ..setPseudoClass('focus-visible', _focusVisible);
    for (final name in const ['--wf-eye-x', '--wf-eye-y', '--wf-shift-x', '--wf-shift-y', '--wf-tilt']) {
      scene.setVariable(name, _vars[name]);
    }
    scene.commit();
    _kick();
  }

  void _track(Offset local) {
    if (!_tracksPointer) return;
    final size = widget.size;
    if (size <= 0) return;
    final nx = ((local.dx / size - 0.5) * 2).clamp(-1.0, 1.0);
    final ny = ((local.dy / size - 0.5) * 2).clamp(-1.0, 1.0);
    _tracking = true;
    _vars = _built!.resolved.pack == AvatarPack.blocks
        ? {
            '--wf-eye-x': '${(nx * 7.5).toStringAsFixed(2)}px',
            '--wf-eye-y': '${(ny * 6.5).toStringAsFixed(2)}px',
          }
        : {
            '--wf-shift-x': '${(nx * 2.4).toStringAsFixed(2)}px',
            '--wf-shift-y': '${(ny * 2.0).toStringAsFixed(2)}px',
            '--wf-tilt': '${(nx * 5.5).toStringAsFixed(2)}deg',
          };
    _sync();
  }

  void _resetTracking() {
    if (!_tracksPointer || !_tracking) return;
    _tracking = false;
    _vars = _built!.resolved.pack == AvatarPack.blocks
        ? const {'--wf-eye-x': '0px', '--wf-eye-y': '0px'}
        : const {'--wf-shift-x': '0px', '--wf-shift-y': '0px', '--wf-tilt': '0deg'};
    _sync();
  }

  void _triggerReaction(ProfileReaction next) {
    _reactionTimer?.cancel();
    // Clear first so the same reaction restarts from its first frame.
    _localReaction = null;
    _sync();
    _localReaction = next;
    _sync();
    widget.onReaction?.call(next);
    _reactionTimer = Timer(reactionDurations[next]!, () {
      if (!mounted) return;
      _localReaction = null;
      _sync();
    });
  }

  void _triggerPop() {
    final scene = _scene;
    if (scene == null) return;
    _popTimer?.cancel();
    scene
      ..now = _now
      ..setRootAttribute('data-wf-pop', null)
      ..commit()
      ..setRootAttribute('data-wf-pop', 'true')
      ..commit();
    _kick();
    _popTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      scene
        ..now = _now
        ..setRootAttribute('data-wf-pop', null)
        ..commit();
      _kick();
    });
  }

  void _activate() {
    if (widget.interactive) {
      if (_isProfiles && widget.reaction == null) {
        _triggerReaction(reactionCycle[_cycleIndex++ % reactionCycle.length]);
      } else if (_tracksPointer) {
        _triggerPop();
      }
    }
    widget.onTap?.call();
  }

  void _onEnter(PointerEnterEvent e) {
    _hovered = true;
    if (widget.interactive &&
        _isProfiles &&
        widget.reaction == null &&
        e.kind == PointerDeviceKind.mouse &&
        _localReaction == null) {
      _triggerReaction(ProfileReaction.delight);
    } else {
      _sync();
    }
  }

  void _onExit(PointerExitEvent e) {
    _hovered = false;
    _sync();
    _resetTracking();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final provider = _imageProvider;
    final shape = resolveShape(widget.shape, widget.square);
    if (provider != null && provider != _failedImage) {
      return _photo(context, provider, shape, reducedMotion);
    }
    return _avatar(context, reducedMotion);
  }

  Widget _photo(BuildContext context, ImageProvider provider, AvatarShape shape, bool reducedMotion) {
    final size = widget.size;
    Widget child = ClipRRect(
      borderRadius: avatarBorderRadius(shape, size),
      child: Image(
        image: provider,
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: widget.title ?? widget.name,
        errorBuilder: (context, error, stack) {
          // Remember the failure so later rebuilds go straight to the art.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _imageProvider == provider) setState(() => _failedImage = provider);
          });
          return _avatar(context, reducedMotion);
        },
      ),
    );
    if (widget.onTap != null) {
      child = GestureDetector(onTap: widget.onTap, child: child);
    }
    return child;
  }

  Widget _avatar(BuildContext context, bool reducedMotion) {
    _ensureScene(reducedMotion);
    final size = widget.size;
    final built = _built!;
    Widget child = SizedBox.square(
      dimension: size,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _AvatarPainter(this, MediaQuery.maybeDevicePixelRatioOf(context) ?? 1),
        ),
      ),
    );

    final interactive = widget.interactive;
    final hoverMotion = widget.motion == AvatarMotion.hover;
    if (interactive || hoverMotion || widget.onTap != null) {
      child = Listener(
        onPointerDown: (e) {
          _pressed = true;
          if (e.kind != PointerDeviceKind.mouse) _track(e.localPosition);
          _sync();
        },
        onPointerMove: (e) {
          if (e.kind != PointerDeviceKind.mouse) _track(e.localPosition);
        },
        onPointerUp: (e) {
          _pressed = false;
          _sync();
          if (e.kind != PointerDeviceKind.mouse) _resetTracking();
        },
        onPointerCancel: (e) {
          _pressed = false;
          _sync();
          _resetTracking();
        },
        child: MouseRegion(
          cursor: interactive || widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
          onEnter: _onEnter,
          onExit: _onExit,
          onHover: (e) => _track(e.localPosition),
          child: GestureDetector(
            onTap: interactive || widget.onTap != null ? _activate : null,
            behavior: HitTestBehavior.opaque,
            child: child,
          ),
        ),
      );
    }
    if (interactive) {
      child = FocusableActionDetector(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onShowFocusHighlight: (v) {
          _focusVisible = v;
          _sync();
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _activate();
            return null;
          }),
        },
        child: child,
      );
      if (_focusVisible) {
        // Upstream: `outline: 2px solid currentColor; outline-offset: 3px`.
        final ink = DefaultTextStyle.of(context).style.color ?? const Color(0xFF000000);
        child = Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            Positioned(
              left: -5,
              top: -5,
              right: -5,
              bottom: -5,
              child: IgnorePointer(
                child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: ink, width: 2))),
              ),
            ),
          ],
        );
      }
    }

    final label = widget.title ?? (interactive ? built.resolved.name : null);
    return Semantics(
      container: true,
      button: interactive,
      image: !interactive && label != null,
      label: label,
      excludeSemantics: true,
      onTap: interactive ? _activate : null,
      child: child,
    );
  }
}

class _Repaint extends ChangeNotifier {
  void notify() => notifyListeners();
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.state, this.devicePixelRatio) : super(repaint: state._repaint);

  final _WinkfoldAvatarState state;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = state._scene;
    if (scene == null) return;
    scene.now = state._now;
    scene.paint(canvas, size, devicePixelRatio: devicePixelRatio);
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => true;
}

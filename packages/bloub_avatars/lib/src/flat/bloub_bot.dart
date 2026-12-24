
import 'package:flutter/widgets.dart';

import '../core/colors.dart';
import '../core/cycles.dart';
import '../core/expressions.dart';
import '../core/gaze.dart';
import '../core/shapes.dart';
import '../core/states.dart';
import 'avatar_host.dart';
import 'flat_painter.dart';
import 'player.dart';

/// Imperative playback controls for a [BloubBot].
class BloubBotController {
  BotPlayer? _player;

  /// Move live playback to the block at zero-based [index], [offset] seconds
  /// in.
  void seek(int index, [double offset = 0]) => _player?.seek(index, offset);

  /// Draw the frame at [seconds] into the cycle without advancing the clock.
  /// The next live frame replaces it.
  void renderAt(double seconds) => _player?.renderAt(seconds);

  /// Live playback clock in seconds, or 0 when detached.
  double get clock => _player?.clock ?? 0;
}

/// An animated flat avatar: a morphing silhouette with eye cutouts.
///
/// Set [state] for one animation, or pass [cycle] with [playing] for a
/// repeating sequence.
///
/// ```dart
/// BloubBot(
///   size: 96,
///   shape: BloubShape.ghost,
///   color: BloubColor.purple.color,
///   expression: BloubExpression.curious,
///   state: isThinking ? BloubState.thinking : BloubState.idle,
///   follow: true,
/// )
/// ```
class BloubBot extends StatefulWidget {
  const BloubBot({
    super.key,
    this.size = 320,
    this.shape = BloubShape.circle,
    this.color = const Color(0xFF0A0A0C),
    this.expression,
    this.paper = bloubPaper,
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
    this.controller,
    this.onBlockChange,
    this.onStateChange,
    this.onElapsedChange,
    this.semanticLabel,
  });

  /// Width and height in logical pixels. Defaults to 320.
  final double size;

  /// Resting body shape for states that use the base body.
  final BloubShape shape;

  /// Body colour. See [BloubColor] for the palette.
  final Color color;

  /// Face for [BloubState.idle] and [BloubState.swirl]. Defaults to
  /// [BloubExpression.neutral].
  final BloubExpression? expression;

  /// Colour behind the eye cutouts and distant particles. Match it to the
  /// background to make the eyes look like holes.
  final Color paper;

  /// Animation to display independently of a cycle. Defaults to idle.
  final BloubState? state;

  /// Ordered playback blocks. Defaults to [defaultCycle]. An empty cycle
  /// shows [state].
  final List<Block>? cycle;

  /// Advance through the cycle on repeat. The current state animates either
  /// way.
  final bool playing;

  /// Zero-based cycle index. Changing it selects the new block from its start.
  final int? block;

  /// Seconds into the block on mount or when playback resumes.
  final double? elapsed;

  /// Track a mouse or pen in idle and swirl.
  final bool follow;

  /// Compute a [Look] from seconds since the script started, such as
  /// [spinLook]. Pointer tracking takes priority.
  final GazeScript? gaze;

  /// Pause the cycle and stop drawing once transitions settle. Pointer
  /// tracking stays active.
  final bool paused;

  /// Show a fixed pose at this many seconds into [state] and stop the clock.
  /// [BloubState.pose] suggests a time for each state.
  final double? frozenAt;

  /// Starting offset in seconds, read once on mount.
  final double? initialPhase;

  /// Maximum frames per second. `null` or 0 follows the display.
  final double? fps;

  /// Imperative [BloubBotController.seek] and [BloubBotController.renderAt].
  final BloubBotController? controller;

  /// The new block index after a seek or automatic advance.
  final ValueChanged<int>? onBlockChange;

  /// The state of each applied block.
  final ValueChanged<BloubState>? onStateChange;

  /// Elapsed seconds within the block, on apply and every playback tick.
  final ValueChanged<double>? onElapsedChange;

  /// Accessible description. Defaults to "Animated Bloub avatar".
  final String? semanticLabel;

  @override
  State<BloubBot> createState() => _BloubBotState();
}

class _BloubBotState extends State<BloubBot>
    with AvatarHost<BloubBot> {
  @override
  BotSettings get hostSettings => BotSettings(
        shape: widget.shape,
        expression: widget.expression,
        state: widget.state,
        cycle: widget.cycle,
        playing: widget.playing,
        block: widget.block,
        elapsed: widget.elapsed,
        follow: widget.follow,
        gaze: widget.gaze,
        paused: widget.paused,
        frozenAt: widget.frozenAt,
        initialPhase: widget.initialPhase,
        fps: widget.fps,
        onBlockChange: widget.onBlockChange,
        onStateChange: widget.onStateChange,
        onElapsedChange: widget.onElapsedChange,
      );

  @override
  bool get hostFollows => widget.follow && widget.frozenAt == null;

  @override
  void initState() {
    super.initState();
    widget.controller?._player = player;
  }

  @override
  void didUpdateWidget(BloubBot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._player = null;
      widget.controller?._player = player;
    }
    hostUpdate();
  }

  @override
  void dispose() {
    widget.controller?._player = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.semanticLabel ?? 'Animated Bloub avatar',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _FlatPainter(player, widget.color, widget.paper),
        ),
      ),
    );
  }
}

class _FlatPainter extends CustomPainter {
  _FlatPainter(this.player, this.ink, this.paper) : super(repaint: player);

  final BotPlayer player;
  final Color ink;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) =>
      paintFlatFrame(canvas, size, player.frame, ink, paper);

  @override
  bool shouldRepaint(_FlatPainter old) =>
      old.player != player || old.ink != ink || old.paper != paper;
}


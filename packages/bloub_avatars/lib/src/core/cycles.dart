import 'states.dart';

/// One timed state in a playback cycle.
class Block {
  const Block(this.state, this.duration);

  /// Block with the default duration of [state].
  Block.of(this.state) : duration = state.def.duration;

  /// State displayed during this block.
  final BloubState state;

  /// Positive length in seconds, including the entry transition.
  final double duration;

  @override
  bool operator ==(Object other) =>
      other is Block && other.state == state && other.duration == duration;

  @override
  int get hashCode => Object.hash(state, duration);

  @override
  String toString() => 'Block(${state.name}, $duration)';
}

// Keep decimal block boundaries stable after wrapping or accumulating frame
// deltas.
const double timeEpsilon = 1e-9;

/// One block per state in the default sequence.
List<Block> defaultCycle() => [for (final s in sequence) Block.of(s)];

/// Combined duration of all blocks in seconds.
double totalDuration(List<Block> blocks) =>
    blocks.fold(0.0, (sum, b) => sum + b.duration);

/// Start time of the block at [index], in seconds. Pass `blocks.length` to get
/// the total duration.
double offsetOf(List<Block> blocks, int index) {
  var acc = 0.0;
  for (var i = 0; i < index && i < blocks.length; i++) {
    acc += blocks[i].duration;
  }
  return acc;
}

/// Locate a time in a repeating cycle. Positive and negative times wrap
/// around the cycle. Returns the zero-based block index and elapsed seconds
/// within that block; both are zero if the cycle is empty.
({int index, double elapsed}) blockAt(List<Block> blocks, double t) {
  final total = totalDuration(blocks);
  if (blocks.isEmpty || total <= 0) return (index: 0, elapsed: 0);
  final wrapped =
      t >= 0 && t < total ? t : ((t.remainder(total)) + total).remainder(total);
  var acc = 0.0;
  for (var i = 0; i < blocks.length; i++) {
    final end = acc + blocks[i].duration;
    if (wrapped < end - timeEpsilon) {
      final elapsed = wrapped - acc;
      return (index: i, elapsed: elapsed < timeEpsilon ? 0 : elapsed);
    }
    acc = end;
  }
  return (index: 0, elapsed: 0);
}

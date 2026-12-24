import 'dart:ui';

import 'package:bloub_avatars/bloub_avatars.dart';
import 'package:bloub_avatars/src/flat/player.dart';
import 'package:flutter_test/flutter_test.dart';

BotPlayer _player(BotSettings settings, {VoidCallback? onLive}) => BotPlayer(
      settings,
      box: () => const Rect.fromLTWH(0, 0, 100, 100),
      viewport: () => const Size(1000, 1000),
      onLive: onLive ?? () {},
    );

// Feed 60 Hz frames for [seconds], continuing from [from] milliseconds.
double _run(BotPlayer player, double seconds, [double from = 0]) {
  var ms = from;
  final end = from + seconds * 1000;
  while (ms < end) {
    ms += 1000 / 60;
    player.tick(ms);
  }
  return ms;
}

void main() {
  const cycle = [
    Block(BloubState.idle, 1),
    Block(BloubState.thinking, 0.5),
    Block(BloubState.wink, 0.5),
  ];

  test('a playing cycle advances through blocks and wraps', () {
    final blocks = <int>[];
    final states = <BloubState>[];
    final player = _player(BotSettings(
      cycle: cycle,
      playing: true,
      onBlockChange: blocks.add,
      onStateChange: states.add,
    ))
      ..mount();
    player.tick(0);
    _run(player, 2.25);
    expect(blocks, [1, 2, 0]);
    expect(states, [BloubState.thinking, BloubState.wink, BloubState.idle]);
    expect(player.clock, closeTo(2.25, 0.02));
  });

  test('a stopped cycle keeps the current block', () {
    final blocks = <int>[];
    final player = _player(
        BotSettings(cycle: cycle, onBlockChange: blocks.add))
      ..mount();
    player.tick(0);
    _run(player, 3);
    expect(blocks, isEmpty);
  });

  test('initialPhase starts inside the matching block', () {
    final states = <BloubState>[];
    final player = _player(BotSettings(
      cycle: cycle,
      playing: true,
      initialPhase: 1.2,
      onStateChange: states.add,
    ))
      ..mount();
    expect(player.clock, closeTo(1.2, 1e-9));
    player.tick(0);
    // 0.3 s left in thinking, then wink.
    _run(player, 0.35);
    expect(states, [BloubState.wink]);
  });

  test('seek moves to a block with an offset', () {
    final blocks = <int>[];
    final elapsed = <double>[];
    final player = _player(BotSettings(
      cycle: cycle,
      playing: true,
      onBlockChange: blocks.add,
      onElapsedChange: elapsed.add,
    ))
      ..mount();
    player.tick(0);
    player.seek(2, 0.25);
    expect(blocks, [2]);
    expect(elapsed.last, 0.25);
    _run(player, 0.3);
    expect(blocks, [2, 0]);
  });

  test('a paused avatar stops delivering frames once it settles', () {
    var changes = 0;
    final player = _player(const BotSettings(paused: true),
        onLive: () => changes++);
    player.mount();
    expect(player.live, isTrue, reason: 'mounting holds for one settle');
    var ms = _run(player, 0.1);
    player.update(const BotSettings(paused: true, state: BloubState.wink));
    expect(player.live, isTrue);
    ms = _run(player, 6, ms);
    expect(player.live, isFalse);
    expect(changes, greaterThanOrEqualTo(2));
  });

  test('a frozen avatar is never live', () {
    final player = _player(
        const BotSettings(state: BloubState.notify, frozenAt: 0.8))
      ..mount();
    expect(player.live, isFalse);
    expect(player.time, 0.8);
  });

  test('switching fps caps does not keep the previous cadence', () {
    const long = [Block(BloubState.idle, 100)];
    var calls = 0;
    void count(double _) => calls++;
    final player = _player(
        BotSettings(cycle: long, playing: true, fps: 60, onElapsedChange: count))
      ..mount();
    for (final (second, fps) in [(0, 60.0), (1, 30.0), (2, 15.0), (3, 0.0)]) {
      final start = second * 1000.0;
      player.update(BotSettings(
          cycle: long, playing: true, fps: fps, onElapsedChange: count));
      player.tick(start);
      calls = 0;
      // 60 Hz frames on a 0.1 ms grid, as browsers report them.
      for (var frame = 1; frame <= 60; frame++) {
        player.tick(start + (frame * 10000 / 60).round() / 10);
      }
      expect(calls, fps == 0 ? 60 : fps.toInt(), reason: 'fps $fps');
    }
  });

  test('fps caps how often the clock advances', () {
    var frames = 0;
    final player = _player(const BotSettings(fps: 10))..mount();
    player.addListener(() => frames++);
    player.tick(0);
    _run(player, 1);
    expect(frames, inInclusiveRange(10, 12));
  });
}

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'player.dart';

/// Drives a [BotPlayer] with a ticker and global pointer events.
mixin AvatarHost<T extends StatefulWidget> on State<T>
    implements TickerProvider {
  late final BotPlayer player;
  Ticker? _ticker;
  bool _routed = false;
  Size _viewport = Size.zero;

  /// Settings derived from the widget.
  BotSettings get hostSettings;

  /// Whether the pointer should be tracked.
  bool get hostFollows;

  /// Called on every frame tick, before the player advances.
  void onHostTick(double ms) {}

  /// Called on every frame tick, after the player advances.
  void afterHostTick() {}

  @override
  Ticker createTicker(TickerCallback onTick) =>
      Ticker(onTick, debugLabel: 'BloubAvatar');

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    player = BotPlayer(
      hostSettings,
      box: _box,
      viewport: () => _viewport,
      onLive: _syncTicker,
    );
    player.mount();
    _syncRoute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewport = MediaQuery.maybeSizeOf(context) ?? Size.zero;
    _ticker?.muted = !TickerMode.valuesOf(context).enabled;
  }

  /// Push new settings to the player after a widget update.
  void hostUpdate() {
    player.update(hostSettings);
    _syncRoute();
  }

  Rect? _box() {
    final object = context.findRenderObject();
    if (object is! RenderBox || !object.hasSize || !object.attached) {
      return null;
    }
    return object.localToGlobal(Offset.zero) & object.size;
  }

  void _onTick(Duration elapsed) {
    final ms = elapsed.inMicroseconds / 1000;
    onHostTick(ms);
    player.tick(ms);
    afterHostTick();
  }

  void _syncTicker() {
    final ticker = _ticker;
    if (ticker == null) return;
    if (player.live && !ticker.isActive) {
      ticker.start();
    } else if (!player.live && ticker.isActive) {
      ticker.stop();
    }
  }

  void _syncRoute() {
    final want = hostFollows;
    if (want == _routed) return;
    _routed = want;
    final router = GestureBinding.instance.pointerRouter;
    if (want) {
      router.addGlobalRoute(_onPointer);
    } else {
      router.removeGlobalRoute(_onPointer);
      player.pointerMoved(null);
    }
  }

  void _onPointer(PointerEvent event) {
    if (event.kind == PointerDeviceKind.touch) return;
    if (event is PointerRemovedEvent) {
      player.pointerMoved(null);
    } else if (event is PointerHoverEvent ||
        event is PointerMoveEvent ||
        event is PointerAddedEvent ||
        event is PointerDownEvent) {
      player.pointerMoved(event.position);
    }
  }

  @override
  void dispose() {
    if (_routed) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    }
    player.unmount();
    _ticker?.dispose();
    _ticker = null;
    player.dispose();
    super.dispose();
  }
}

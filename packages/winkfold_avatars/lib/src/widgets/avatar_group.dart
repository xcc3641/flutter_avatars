import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../data/data.dart';
import '../engine/engine.dart';
import '../model.dart';
import 'avatar.dart';

/// One member of a [WinkfoldAvatarGroup].
class AvatarGroupMember {
  const AvatarGroupMember(
    this.name, {
    this.avatar,
    this.variant,
    this.colors,
    this.src,
    this.image,
    this.title,
  });

  final String name;
  final String? avatar;
  final AvatarVariant? variant;
  final List<Color>? colors;
  final String? src;
  final ImageProvider? image;
  final String? title;
}

/// A row of overlapping avatars with a `+N` overflow badge.
class WinkfoldAvatarGroup extends StatefulWidget {
  const WinkfoldAvatarGroup({
    super.key,
    required this.members,
    this.max = 5,
    this.size = 36,
    this.overlap,
    this.variant,
    this.colors,
    this.shape = AvatarShape.circle,
    this.motion = AvatarMotion.hover,
    this.background,
    this.interactive = false,
    this.onMemberTap,
    this.ringColor,
    this.ringWidth = 2,
    this.badgeColor,
    this.badgeTextColor,
  });

  /// Shorthand for members that are just names.
  WinkfoldAvatarGroup.names(
    List<String> names, {
    Key? key,
    int max = 5,
    double size = 36,
    double? overlap,
    AvatarVariant? variant,
    List<Color>? colors,
    AvatarShape shape = AvatarShape.circle,
    AvatarMotion motion = AvatarMotion.hover,
    Color? background,
    bool interactive = false,
    void Function(AvatarGroupMember member, int index)? onMemberTap,
    Color? ringColor,
    double ringWidth = 2,
  }) : this(
          key: key,
          members: [for (final n in names) AvatarGroupMember(n)],
          max: max,
          size: size,
          overlap: overlap,
          variant: variant,
          colors: colors,
          shape: shape,
          motion: motion,
          background: background,
          interactive: interactive,
          onMemberTap: onMemberTap,
          ringColor: ringColor,
          ringWidth: ringWidth,
        );

  final List<AvatarGroupMember> members;

  /// Visible avatars (at least 1); the rest collapse into `+N`.
  final int max;
  final double size;

  /// Horizontal overlap; defaults to 20% of [size].
  final double? overlap;
  final AvatarVariant? variant;
  final List<Color>? colors;
  final AvatarShape shape;
  final AvatarMotion motion;
  final Color? background;

  /// Interactive members react to pointer/taps and lift on hover; the
  /// overflow badge opens a list of the hidden names.
  final bool interactive;
  final void Function(AvatarGroupMember member, int index)? onMemberTap;

  /// Ring between avatars; defaults to the ambient background (white when
  /// unknown), like upstream's `Canvas`.
  final Color? ringColor;
  final double ringWidth;
  final Color? badgeColor;
  final Color? badgeTextColor;

  @override
  State<WinkfoldAvatarGroup> createState() => _WinkfoldAvatarGroupState();
}

class _WinkfoldAvatarGroupState extends State<WinkfoldAvatarGroup> {
  int? _hovered;
  final _overflowController = OverlayPortalController();
  final _badgeLink = LayerLink();

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final visible = w.members.take(math.max(1, w.max)).toList();
    final overflow = math.max(0, w.members.length - visible.length);
    final size = w.size;
    final overlap = w.overlap ?? (size * 0.2).roundToDouble();
    final step = size - overlap;
    final ink = DefaultTextStyle.of(context).style.color ?? const Color(0xFF1B1B1F);
    final canvas = w.ringColor ?? _ambientBackground(context);
    final radius = avatarBorderRadius(w.shape, size);

    Widget member(int index) {
      final m = visible[index];
      final lift = w.interactive && w.motion != AvatarMotion.off && _hovered == index;
      Widget avatar = WinkfoldAvatar(
        name: m.name,
        variant: m.variant ?? w.variant,
        avatar: m.avatar,
        colors: m.colors ?? w.colors,
        size: size,
        shape: w.shape,
        motion: w.motion,
        background: w.background,
        src: m.src,
        image: m.image,
        interactive: w.interactive,
        title: m.title ?? m.name,
        onTap: w.onMemberTap == null ? null : () => w.onMemberTap!(m, index),
      );
      if (w.shape != AvatarShape.auto) {
        avatar = ClipRRect(borderRadius: radius, child: avatar);
      }
      avatar = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: w.ringWidth > 0 ? [BoxShadow(color: canvas, spreadRadius: w.ringWidth)] : null,
        ),
        child: avatar,
      );
      if (w.interactive) {
        avatar = MouseRegion(
          onEnter: (_) => setState(() => _hovered = index),
          onExit: (_) => setState(() => _hovered = _hovered == index ? null : _hovered),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: lift ? -2 : 0),
            duration: const Duration(milliseconds: 160),
            curve: const Cubic(.23, 1, .32, 1),
            builder: (context, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
            child: avatar,
          ),
        );
      }
      return Positioned(left: index * step, top: 0, width: size, height: size, child: avatar);
    }

    // Later members paint on top; the hovered one is raised above all.
    final order = [for (var i = 0; i < visible.length; i++) if (i != _hovered) i];
    if (_hovered != null && _hovered! < visible.length) order.add(_hovered!);
    final rowWidth = size + (visible.length - 1) * step;

    final children = <Widget>[
      SizedBox(
        width: rowWidth,
        height: size,
        child: Stack(clipBehavior: Clip.none, children: [for (final i in order) member(i)]),
      ),
    ];
    if (overflow > 0) {
      children
        ..add(SizedBox(width: math.max(4, (size * 0.12).roundToDouble())))
        ..add(_badge(context, overflow, visible.length, ink, canvas));
    }
    return Semantics(
      container: true,
      label: '${w.members.length} avatars',
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  Color _ambientBackground(BuildContext context) {
    // Without Material, the closest thing to CSS `Canvas` is white.
    return const Color(0xFFFFFFFF);
  }

  Widget _badge(BuildContext context, int count, int visibleCount, Color ink, Color canvas) {
    final w = widget;
    final size = w.size;
    final bg = w.badgeColor ?? Color.alphaBlend(ink.withValues(alpha: .07), canvas);
    final fg = w.badgeTextColor ?? ink;
    final fontSize = math.max(11, (size * 0.27).roundToDouble()).toDouble();
    final pill = Container(
      height: math.max(24, (size * 0.59).roundToDouble()),
      constraints: BoxConstraints(minWidth: math.max(26, (size * 0.72).roundToDouble())),
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.48),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: .12)),
      ),
      child: Text(
        '+$count',
        maxLines: 1,
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.02 * fontSize,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
    if (!w.interactive) {
      return Semantics(label: '$count more members', child: ExcludeSemantics(child: pill));
    }
    final hidden = w.members.skip(visibleCount).map((m) => m.name).toList();
    return CompositedTransformTarget(
      link: _badgeLink,
      child: OverlayPortal(
        controller: _overflowController,
        overlayChildBuilder: (context) => _OverflowPanel(
          link: _badgeLink,
          names: hidden,
          ink: ink,
          canvas: canvas,
          onDismiss: _overflowController.hide,
        ),
        child: Semantics(
          button: true,
          label: '$count more members',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _overflowController.toggle,
            child: MouseRegion(cursor: SystemMouseCursors.click, child: pill),
          ),
        ),
      ),
    );
  }
}

class _OverflowPanel extends StatelessWidget {
  const _OverflowPanel({
    required this.link,
    required this.names,
    required this.ink,
    required this.canvas,
    required this.onDismiss,
  });

  final LayerLink link;
  final List<String> names;
  final Color ink;
  final Color canvas;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: onDismiss),
        ),
        CompositedTransformFollower(
          link: link,
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: const Offset(0, 8),
          child: Align(
            alignment: Alignment.topRight,
            widthFactor: 1,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 256, maxHeight: 160),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ink.withValues(alpha: .16)),
                  boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 16, offset: Offset(0, 4))],
                ),
                child: SingleChildScrollView(
                  child: DefaultTextStyle(
                    style: TextStyle(color: ink, fontSize: 13, height: 1.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final n in names)
                          Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(n)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Resolves which character and colors a name maps to, without drawing.
ResolvedAvatar resolveWinkfoldAvatar({
  String? name,
  AvatarVariant? variant,
  String? avatar,
  List<Color>? colors,
  AvatarShape? shape,
  bool? square,
  Color? background,
  List<CompiledAvatar>? pool,
}) =>
    resolveFromPool(
      pool ?? allAvatars,
      name: name,
      variant: variant,
      avatar: avatar,
      colors: colors?.map(colorToHex).toList(),
      shape: shape,
      square: square,
      background: background == null ? null : colorToHex(background),
    );

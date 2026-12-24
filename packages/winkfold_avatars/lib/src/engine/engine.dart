import '../model.dart';
import 'palettes.dart';

/// FNV-1a over UTF-16 code units, identical to Winkfold's `hashSeed`.
int hashSeed(String input) {
  var hash = 2166136261;
  for (var i = 0; i < input.length; i++) {
    hash = (hash ^ input.codeUnitAt(i)) & 0xFFFFFFFF;
    final lo = hash & 0xFFFF;
    final hi = hash >> 16;
    hash = (lo * 16777619 + ((hi * 16777619) & 0xFFFF) * 65536) & 0xFFFFFFFF;
  }
  return hash;
}

const reactionCycle = [
  ProfileReaction.delight,
  ProfileReaction.curious,
  ProfileReaction.sleepy,
];

const reactionDurations = {
  ProfileReaction.delight: Duration(milliseconds: 1020),
  ProfileReaction.curious: Duration(milliseconds: 1140),
  ProfileReaction.sleepy: Duration(milliseconds: 1560),
};

AvatarShape resolveShape(AvatarShape? shape, bool? square) =>
    shape ??
    (square == true
        ? AvatarShape.square
        : square == false
            ? AvatarShape.circle
            : AvatarShape.auto);

final _safeColor = RegExp(
  r'''^(?:#[0-9a-fA-F]{3,8}|(?:rgb|rgba|hsl|hsla|oklch|oklab|lab|lch|color-mix)\([^<>;"']+\)|[a-zA-Z]{3,24})$''',
);

String? sanitizeCssColor(String? color) {
  if (color == null || color.isEmpty) return null;
  final n = normalizeColor(color);
  if (RegExp(r'^#[0-9A-F]{6}$').hasMatch(n)) return n;
  return _safeColor.hasMatch(n) ? n : null;
}

/// A resolved character plus the colors it will be drawn with.
class ResolvedAvatar {
  const ResolvedAvatar({
    required this.item,
    required this.seed,
    required this.shape,
    required this.color,
    required this.viewBox,
    this.inkColor,
    this.backdropColor,
  });

  final CompiledAvatar item;
  final String seed;
  final AvatarShape shape;
  final String color;
  final String? inkColor;
  final String? backdropColor;
  final String viewBox;

  String get id => item.id;
  String get slug => item.slug;
  AvatarPack get pack => item.pack;
  String get name => item.name;
}

class _PoolIndex {
  _PoolIndex(List<CompiledAvatar> pool) {
    final buckets = {for (final v in AvatarVariant.values) v: <CompiledAvatar>[]};
    for (final entry in pool) {
      byId[entry.id.toLowerCase()] = entry;
      bySlug.putIfAbsent(entry.slug.toLowerCase(), () => entry);
      buckets[AvatarVariant.values.byName(entry.pack.name)]!.add(entry);
      if (entry.pack != AvatarPack.bloom) buckets[AvatarVariant.all]!.add(entry);
    }
    for (final v in AvatarVariant.values) {
      byVariant[v] = buckets[v]!.isEmpty ? pool : buckets[v]!;
    }
  }

  final byId = <String, CompiledAvatar>{};
  final bySlug = <String, CompiledAvatar>{};
  final byVariant = <AvatarVariant, List<CompiledAvatar>>{};
}

final _poolIndexes = Expando<_PoolIndex>();

ResolvedAvatar resolveFromPool(
  List<CompiledAvatar> pool, {
  String? name,
  AvatarVariant? variant,
  String? avatar,
  List<String>? colors,
  AvatarShape? shape,
  bool? square,
  String? background,
}) {
  if (pool.isEmpty) throw StateError('Winkfold avatar pool is empty.');
  final index = _poolIndexes[pool] ??= _PoolIndex(pool);
  final trimmed = name?.trim() ?? '';
  final seed = trimmed.isEmpty ? 'Winkfold' : trimmed;
  final resolvedShape = resolveShape(shape, square);

  CompiledAvatar? item;
  if (avatar != null && avatar.isNotEmpty) {
    item = index.byId[avatar] ?? index.bySlug[avatar];
    if (item == null) {
      final q = avatar.trim().toLowerCase();
      item = index.byId[q] ?? index.bySlug[q];
    }
  }
  if (item == null) {
    final list = index.byVariant[variant ?? AvatarVariant.all]!;
    item = list[hashSeed(seed) % list.length];
  }

  final palette = resolvePalette(colors);
  final paletteColor = sanitizeCssColor(
    palette == null ? null : palette[hashSeed('$seed::wf-color') % palette.length],
  );
  final backdropColor = sanitizeCssColor(background);

  var color = paletteColor ?? item.defaultBg;
  var inkColor = item.defaultInk;
  switch (item.pack) {
    case AvatarPack.doodles:
      inkColor = paletteColor != null
          ? pickContrastInk(paletteColor, item.defaultInk ?? '#22204F')
          : (item.defaultInk ?? '#22204F');
    case AvatarPack.profiles:
      if (paletteColor != null) {
        final lum = relativeLuminance(paletteColor);
        color = lum != null && lum < 0.16 ? tintColor(paletteColor, 0.42) : paletteColor;
      }
    case AvatarPack.bloom:
      inkColor = paletteColor != null
          ? pickContrastInk(paletteColor, item.defaultInk ?? '#22204F')
          : null;
    case AvatarPack.blocks:
      break;
  }

  final viewBox = resolvedShape == AvatarShape.auto
      ? item.viewBox
      : switch (item.pack) {
          AvatarPack.profiles => '8 8 104 104',
          AvatarPack.bloom => '10 10 108 108',
          _ => item.viewBox,
        };

  return ResolvedAvatar(
    item: item,
    seed: seed,
    shape: resolvedShape,
    color: color,
    inkColor: inkColor,
    backdropColor: backdropColor,
    viewBox: viewBox,
  );
}

/// The SVG body of one avatar, ready to parse.
class BuiltAvatar {
  const BuiltAvatar({
    required this.resolved,
    required this.innerMarkup,
    this.titleText,
  });

  final ResolvedAvatar resolved;
  final String innerMarkup;
  final String? titleText;

  String get viewBox => resolved.viewBox;
  String? get rootClass => resolved.item.rootClass;
}

String jsNumber(num value) {
  if (value == value.truncateToDouble()) return value.toInt().toString();
  return value.toString();
}

String _fixed(num value, int digits) =>
    jsNumber(double.parse(value.toStringAsFixed(digits)));

final _bloomStop = RegExp(
  r'stop-color="(#[\da-f]{6})"(?: stop-opacity="([\d.]+)")?',
  caseSensitive: false,
);

String _recolorBloomStops(String markup) => markup.replaceAllMapped(_bloomStop, (m) {
      final lightness = relativeLuminance(m[1]!) ?? 0.42;
      final stopOpacity =
          double.parse(m[2] ?? '1') * (0.12 + 0.35 * (lightness - 0.42).abs());
      final ink = lightness >= 0.42 ? '#FFFFFF' : '#000000';
      return 'stop-color="$ink" stop-opacity="${_fixed(stopOpacity, 3)}"';
    });

final _token = RegExp('__(BLOB|BG|SKIN|INK|RX|CLIP|CLIP_SHAPE|ART_ID|FRAMED_FILL)__');
final _headwear = RegExp(r'<g data-layer="headwear">[\s\S]*?</g>');
final _hair = RegExp(r'<g data-layer="hair">[\s\S]*?</g>');
final _idUnsafe = RegExp('[^a-zA-Z0-9_-]');

String _wrapClip(String id, String shapeEl, String inner) =>
    '<defs><clipPath id="$id">$shapeEl</clipPath></defs><g clip-path="url(#$id)">$inner</g>';

String _bodySource(CompiledAvatar item, AvatarShape shape, String? inkColor) {
  if (item.pack == AvatarPack.profiles && shape != AvatarShape.auto) {
    final isBox = shape == AvatarShape.squircle || shape == AvatarShape.square;
    if (!item.hideHeadwearOnFramed && item.framedHair == null) return item.body;
    final circleSrc = item.hideHeadwearOnFramed
        ? item.body.replaceFirst(_headwear, '')
        : item.body;
    if (!isBox) return circleSrc;
    final hair = item.framedHair;
    return hair == null
        ? circleSrc
        : circleSrc.replaceFirst(_hair, '<g data-layer="hair">$hair</g>');
  }
  if (item.pack == AvatarPack.bloom && inkColor != null) {
    return _recolorBloomStops(item.body);
  }
  return item.body;
}

BuiltAvatar buildAvatar(
  List<CompiledAvatar> pool, {
  String? name,
  AvatarVariant? variant,
  String? avatar,
  List<String>? colors,
  AvatarShape? shape,
  bool? square,
  String? background,
  Object? title,
  String? idPrefix,
}) {
  final resolved = resolveFromPool(
    pool,
    name: name,
    variant: variant,
    avatar: avatar,
    colors: colors,
    shape: shape,
    square: square,
    background: background,
  );
  final item = resolved.item;
  final resolvedShape = resolved.shape;
  final color = resolved.color;
  final inkColor = resolved.inkColor;
  final backdropColor = resolved.backdropColor;
  final isBoxFramed =
      resolvedShape == AvatarShape.squircle || resolvedShape == AvatarShape.square;

  final uniqueToken = idPrefix != null
      ? idPrefix.replaceAll(_idUnsafe, '')
      : 'wf-${hashSeed('${item.id}:${resolved.seed}:${resolvedShape.name}:$color').toRadixString(36)}';
  final frameClipId = '$uniqueToken-frame';

  final blobMarkup = item.pack == AvatarPack.doodles &&
          resolvedShape == AvatarShape.auto &&
          item.blobPath != null
      ? '<path fill="$color" d="${item.blobPath}"/>'
      : '';

  var clipShape = item.defaultClip ?? '<circle cx="60" cy="60" r="52"/>';
  if (item.pack == AvatarPack.profiles && resolvedShape != AvatarShape.auto) {
    final clipTopY = item.clipTopY;
    if (clipTopY != null) {
      if (isBoxFramed) {
        clipShape =
            '<rect x="8" y="${jsNumber(clipTopY)}" width="104" height="${_fixed(112 - clipTopY, 2)}"/>';
      }
    } else if (resolvedShape == AvatarShape.squircle) {
      clipShape = '<rect x="8" y="8" width="104" height="104" rx="25"/>';
    } else if (resolvedShape == AvatarShape.square) {
      clipShape = '<rect x="8" y="8" width="104" height="104"/>';
    }
  } else if (item.pack == AvatarPack.bloom) {
    clipShape = switch (resolvedShape) {
      AvatarShape.circle => '<circle cx="64" cy="64" r="54"/>',
      AvatarShape.squircle => '<rect x="10" y="10" width="108" height="108" rx="26"/>',
      AvatarShape.square => '<rect x="10" y="10" width="108" height="108"/>',
      AvatarShape.auto => item.defaultClip ?? '<circle cx="64" cy="64" r="54"/>',
    };
  }

  final values = {
    'BLOB': blobMarkup,
    'BG': color,
    'SKIN': color,
    'INK': inkColor ?? item.defaultInk ?? '#22204F',
    'RX': resolvedShape == AvatarShape.auto ? '26' : '0',
    'CLIP': '$uniqueToken-head',
    'CLIP_SHAPE': clipShape,
    'ART_ID': uniqueToken,
    'FRAMED_FILL': isBoxFramed && item.framedFill != null ? item.framedFill! : '',
  };
  final body = _bodySource(item, resolvedShape, inkColor)
      .replaceAllMapped(_token, (m) => values[m[1]]!);

  var inner = body;
  switch (item.pack) {
    case AvatarPack.doodles:
      if (resolvedShape == AvatarShape.auto) {
        if (backdropColor != null) {
          inner =
              '<circle cx="50" cy="50" r="50" fill="$backdropColor"/><g transform="translate(7 7) scale(0.86)">$body</g>';
        }
      } else {
        final shapeEl = switch (resolvedShape) {
          AvatarShape.circle => '<circle cx="50" cy="50" r="50"/>',
          AvatarShape.squircle => '<rect x="0" y="0" width="100" height="100" rx="24"/>',
          _ => '<rect x="0" y="0" width="100" height="100"/>',
        };
        inner = _wrapClip(
          frameClipId,
          shapeEl,
          '<rect x="0" y="0" width="100" height="100" fill="$color"/><g transform="translate(-5 -5) scale(1.1)">$body</g>',
        );
      }
    case AvatarPack.blocks:
      if (resolvedShape == AvatarShape.circle || resolvedShape == AvatarShape.squircle) {
        inner = _wrapClip(
          frameClipId,
          resolvedShape == AvatarShape.circle
              ? '<circle cx="100" cy="100" r="100"/>'
              : '<rect x="0" y="0" width="200" height="200" rx="48"/>',
          body,
        );
      }
    case AvatarPack.profiles:
      if (resolvedShape == AvatarShape.auto) {
        if (backdropColor != null) {
          inner = '<circle cx="60" cy="60" r="56" fill="$backdropColor"/>$body';
        }
      } else {
        final shapeEl = switch (resolvedShape) {
          AvatarShape.circle => '<circle cx="60" cy="60" r="52"/>',
          AvatarShape.squircle => '<rect x="8" y="8" width="104" height="104" rx="25"/>',
          _ => '<rect x="8" y="8" width="104" height="104"/>',
        };
        final fill = backdropColor ?? item.topFill;
        final backdrop = fill != null && fill.isNotEmpty
            ? '<rect x="8" y="8" width="104" height="104" fill="$fill"/>'
            : '';
        inner = _wrapClip(frameClipId, shapeEl, '$backdrop$body${item.framedOverlay ?? ''}');
      }
    case AvatarPack.bloom:
      if (backdropColor != null) {
        inner = resolvedShape == AvatarShape.auto
            ? '<circle cx="64" cy="64" r="64" fill="$backdropColor"/>$body'
            : _wrapClip(
                frameClipId,
                clipShape,
                '<rect x="10" y="10" width="108" height="108" fill="$backdropColor"/>$body',
              );
      }
  }

  final titleText = switch (title) {
    final String s => s.trim().isEmpty ? null : s.trim(),
    true => (name?.trim().isNotEmpty ?? false) ? name!.trim() : item.name,
    _ => null,
  };

  return BuiltAvatar(resolved: resolved, innerMarkup: inner, titleText: titleText);
}

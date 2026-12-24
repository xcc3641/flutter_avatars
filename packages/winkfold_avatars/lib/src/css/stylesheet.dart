import 'selector.dart';
import 'values.dart';

class Declaration {
  const Declaration(this.property, this.value, {this.important = false});

  final String property;
  final String value;
  final bool important;

  @override
  String toString() => '$property:$value${important ? '!important' : ''}';
}

/// The media features the engine evaluates.
class MediaEnvironment {
  const MediaEnvironment({this.reducedMotion = false});

  final bool reducedMotion;
}

/// A parsed `@media` prelude: a conjunction of `(feature:value)` tests.
class CssMediaQuery {
  const CssMediaQuery(this.features);

  final Map<String, String> features;

  static final _feature = RegExp(r'\(\s*([a-z-]+)\s*(?::\s*([a-z-]+)\s*)?\)');

  static CssMediaQuery parse(String prelude) => CssMediaQuery({
        for (final m in _feature.allMatches(prelude)) m[1]!: m[2] ?? '',
      });

  bool matches(MediaEnvironment env) {
    for (final e in features.entries) {
      switch (e.key) {
        case 'prefers-reduced-motion':
          final want = e.value.isEmpty ? 'reduce' : e.value;
          if ((want == 'reduce') != env.reducedMotion) return false;
        case 'hover':
          // Treated as a fine-pointer device: hover works where available.
          if (e.value == 'none') return false;
        case 'pointer':
          if (e.value == 'none') return false;
        default:
          return false;
      }
    }
    return true;
  }
}

class StyleRule {
  StyleRule(this.selectors, this.declarations, this.order, this.media);

  final List<ComplexSelector> selectors;
  final List<Declaration> declarations;
  final int order;
  final List<CssMediaQuery> media;

  bool appliesIn(MediaEnvironment env) => media.every((m) => m.matches(env));
}

class KeyframeBlock {
  const KeyframeBlock(this.offsets, this.declarations);

  /// Offsets in 0..1.
  final List<double> offsets;
  final List<Declaration> declarations;
}

class KeyframesRule {
  KeyframesRule(this.name, this.blocks, this.media);

  final String name;
  final List<KeyframeBlock> blocks;
  final List<CssMediaQuery> media;
}

class Stylesheet {
  Stylesheet(this.rules, this.keyframes);

  final List<StyleRule> rules;
  final List<KeyframesRule> keyframes;

  /// The last `@keyframes` with [name] whose media matches, as in CSS.
  KeyframesRule? keyframesNamed(String name, MediaEnvironment env) {
    for (var i = keyframes.length - 1; i >= 0; i--) {
      final k = keyframes[i];
      if (k.name == name && k.media.every((m) => m.matches(env))) return k;
    }
    return null;
  }

  static final _cache = <String, Stylesheet>{};

  static Stylesheet parse(String source) =>
      _cache[source] ??= _StylesheetParser(source).parse();
}

class _StylesheetParser {
  _StylesheetParser(this.s);

  final String s;
  int i = 0;
  int order = 0;
  final rules = <StyleRule>[];
  final keyframes = <KeyframesRule>[];

  Stylesheet parse() {
    _parseBlockContents(const []);
    return Stylesheet(rules, keyframes);
  }

  void _skipWsAndComments() {
    while (i < s.length) {
      final ch = s[i];
      if (ch == ' ' || ch == '\n' || ch == '\t' || ch == '\r') {
        i++;
      } else if (s.startsWith('/*', i)) {
        final end = s.indexOf('*/', i + 2);
        i = end < 0 ? s.length : end + 2;
      } else {
        break;
      }
    }
  }

  /// Index of the `}` closing the block whose `{` is just before [from].
  int _matchingBrace(int from) {
    var depth = 1;
    var j = from;
    String? quote;
    while (j < s.length) {
      final ch = s[j];
      if (quote != null) {
        if (ch == quote) quote = null;
      } else if (ch == '"' || ch == "'") {
        quote = ch;
      } else if (ch == '{') {
        depth++;
      } else if (ch == '}') {
        depth--;
        if (depth == 0) return j;
      }
      j++;
    }
    return s.length;
  }

  int _preludeEnd(int from) {
    var j = from;
    String? quote;
    while (j < s.length) {
      final ch = s[j];
      if (quote != null) {
        if (ch == quote) quote = null;
      } else if (ch == '"' || ch == "'") {
        quote = ch;
      } else if (ch == '{' || ch == ';' || ch == '}') {
        return j;
      }
      j++;
    }
    return s.length;
  }

  /// Parses rules until the end of input or an unmatched `}`.
  void _parseBlockContents(List<CssMediaQuery> media) {
    while (true) {
      _skipWsAndComments();
      if (i >= s.length) return;
      if (s[i] == '}') {
        i++;
        return;
      }
      if (s[i] == '@') {
        _parseAtRule(media);
        continue;
      }
      final end = _preludeEnd(i);
      if (end >= s.length || s[end] != '{') {
        i = end + 1;
        continue;
      }
      final prelude = s.substring(i, end).trim();
      final close = _matchingBrace(end + 1);
      final body = s.substring(end + 1, close);
      i = close + 1;
      final selectors = parseSelectorList(prelude);
      if (selectors == null) continue;
      rules.add(StyleRule(selectors, parseDeclarations(body), order++, media));
    }
  }

  void _parseAtRule(List<CssMediaQuery> media) {
    final end = _preludeEnd(i);
    final prelude = s.substring(i, end).trim();
    if (end >= s.length || s[end] != '{') {
      i = end + 1;
      return;
    }
    final close = _matchingBrace(end + 1);
    if (prelude.startsWith('@media')) {
      i = end + 1;
      final query = CssMediaQuery.parse(prelude.substring(6));
      final sub = _StylesheetParser(s.substring(end + 1, close))..order = order;
      sub._parseBlockContents([...media, query]);
      order = sub.order;
      rules.addAll(sub.rules);
      keyframes.addAll(sub.keyframes);
      i = close + 1;
    } else if (prelude.startsWith('@keyframes')) {
      final name = prelude.substring(10).trim();
      keyframes.add(KeyframesRule(name, _parseKeyframeBlocks(s.substring(end + 1, close)), media));
      i = close + 1;
    } else {
      i = close + 1;
    }
  }

  List<KeyframeBlock> _parseKeyframeBlocks(String body) {
    final out = <KeyframeBlock>[];
    var j = 0;
    while (j < body.length) {
      final open = body.indexOf('{', j);
      if (open < 0) break;
      final close = body.indexOf('}', open);
      if (close < 0) break;
      final offsets = <double>[];
      for (final raw in body.substring(j, open).split(',')) {
        final t = raw.trim();
        if (t == 'from') {
          offsets.add(0);
        } else if (t == 'to') {
          offsets.add(1);
        } else if (t.endsWith('%')) {
          final n = double.tryParse(t.substring(0, t.length - 1));
          if (n != null && n >= 0 && n <= 100) offsets.add(n / 100);
        }
      }
      if (offsets.isNotEmpty) {
        out.add(KeyframeBlock(offsets, parseDeclarations(body.substring(open + 1, close))));
      }
      j = close + 1;
    }
    return out;
  }
}

final _importantRe = RegExp(r'!\s*important\s*$', caseSensitive: false);

/// Parses a declaration block, expanding the `animation` and `transition`
/// shorthands into longhands so the cascade can mix them.
List<Declaration> parseDeclarations(String body) {
  final out = <Declaration>[];
  for (final raw in splitTopLevel(body, ';')) {
    final colon = raw.indexOf(':');
    if (colon < 0) continue;
    final prop = raw.substring(0, colon).trim();
    var value = raw.substring(colon + 1).trim();
    if (prop.isEmpty || value.isEmpty) continue;
    var important = false;
    final imp = _importantRe.firstMatch(value);
    if (imp != null) {
      important = true;
      value = value.substring(0, imp.start).trim();
    }
    final name = prop.startsWith('--') ? prop : prop.toLowerCase();
    switch (name) {
      case 'animation':
        out.addAll(expandAnimationShorthand(value, important));
      case 'transition':
        out.addAll(expandTransitionShorthand(value, important));
      default:
        out.add(Declaration(name, value, important: important));
    }
  }
  return out;
}

const _directions = {'normal', 'reverse', 'alternate', 'alternate-reverse'};
const _fillModes = {'none', 'forwards', 'backwards', 'both'};
const _playStates = {'running', 'paused'};

bool _isTimingToken(String t) =>
    parseTimingFunction(t) != null;

List<Declaration> expandAnimationShorthand(String value, bool important) {
  final names = <String>[],
      durations = <String>[],
      timings = <String>[],
      delays = <String>[],
      counts = <String>[],
      directions = <String>[],
      fills = <String>[],
      states = <String>[];
  for (final layer in splitTopLevel(value, ',')) {
    String? name, duration, timing, delay, count, direction, fill, state;
    for (final t in tokenize(layer.trim())) {
      if (parseTime(t) != null) {
        if (duration == null) {
          duration = t;
        } else {
          delay ??= t;
        }
      } else if (timing == null && _isTimingToken(t)) {
        timing = t;
      } else if (count == null && (t == 'infinite' || double.tryParse(t) != null)) {
        count = t;
      } else if (direction == null && _directions.contains(t)) {
        direction = t;
      } else if (fill == null && _fillModes.contains(t)) {
        fill = t;
      } else if (state == null && _playStates.contains(t)) {
        state = t;
      } else {
        name ??= t;
      }
    }
    names.add(name ?? 'none');
    durations.add(duration ?? '0s');
    timings.add(timing ?? 'ease');
    delays.add(delay ?? '0s');
    counts.add(count ?? '1');
    directions.add(direction ?? 'normal');
    fills.add(fill ?? 'none');
    states.add(state ?? 'running');
  }
  Declaration d(String p, List<String> v) => Declaration(p, v.join(', '), important: important);
  return [
    d('animation-name', names),
    d('animation-duration', durations),
    d('animation-timing-function', timings),
    d('animation-delay', delays),
    d('animation-iteration-count', counts),
    d('animation-direction', directions),
    d('animation-fill-mode', fills),
    d('animation-play-state', states),
  ];
}

List<Declaration> expandTransitionShorthand(String value, bool important) {
  final props = <String>[], durations = <String>[], timings = <String>[], delays = <String>[];
  for (final layer in splitTopLevel(value, ',')) {
    String? prop, duration, timing, delay;
    for (final t in tokenize(layer.trim())) {
      if (parseTime(t) != null) {
        if (duration == null) {
          duration = t;
        } else {
          delay ??= t;
        }
      } else if (timing == null && _isTimingToken(t)) {
        timing = t;
      } else {
        prop ??= t;
      }
    }
    props.add(prop ?? 'all');
    durations.add(duration ?? '0s');
    timings.add(timing ?? 'ease');
    delays.add(delay ?? '0s');
  }
  Declaration d(String p, List<String> v) => Declaration(p, v.join(', '), important: important);
  return [
    d('transition-property', props),
    d('transition-duration', durations),
    d('transition-timing-function', timings),
    d('transition-delay', delays),
  ];
}

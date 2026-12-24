/// What selector matching needs to know about an element.
abstract class StyleElement {
  String get tag;
  StyleElement? get parentElement;
  String? attr(String name);
  bool hasClass(String name);
  bool matchesPseudo(String name);
}

sealed class SimpleSelector {
  const SimpleSelector();

  bool matches(StyleElement e);

  /// `(ids, classes/attributes/pseudo-classes, types)` packed as one int.
  int get specificity;
}

class UniversalSelector extends SimpleSelector {
  const UniversalSelector();

  @override
  bool matches(StyleElement e) => true;

  @override
  int get specificity => 0;
}

class TypeSelector extends SimpleSelector {
  const TypeSelector(this.name);

  final String name;

  @override
  bool matches(StyleElement e) => e.tag == name;

  @override
  int get specificity => 1;
}

class IdSelector extends SimpleSelector {
  const IdSelector(this.name);

  final String name;

  @override
  bool matches(StyleElement e) => e.attr('id') == name;

  @override
  int get specificity => 1000000;
}

class ClassSelector extends SimpleSelector {
  const ClassSelector(this.name);

  final String name;

  @override
  bool matches(StyleElement e) => e.hasClass(name);

  @override
  int get specificity => 1000;
}

class AttributeSelector extends SimpleSelector {
  const AttributeSelector(this.name, [this.value]);

  final String name;
  final String? value;

  @override
  bool matches(StyleElement e) {
    final v = e.attr(name);
    return v != null && (value == null || v == value);
  }

  @override
  int get specificity => 1000;
}

class PseudoClassSelector extends SimpleSelector {
  const PseudoClassSelector(this.name);

  final String name;

  @override
  bool matches(StyleElement e) => e.matchesPseudo(name);

  @override
  int get specificity => 1000;
}

/// `:is(...)` / `:where(...)`.
class IsSelector extends SimpleSelector {
  const IsSelector(this.list, {this.zeroSpecificity = false});

  final List<ComplexSelector> list;
  final bool zeroSpecificity;

  @override
  bool matches(StyleElement e) => list.any((s) => s.matches(e));

  @override
  int get specificity {
    if (zeroSpecificity) return 0;
    var best = 0;
    for (final s in list) {
      if (s.specificity > best) best = s.specificity;
    }
    return best;
  }
}

class CompoundSelector {
  const CompoundSelector(this.parts);

  final List<SimpleSelector> parts;

  bool matches(StyleElement e) {
    for (final p in parts) {
      if (!p.matches(e)) return false;
    }
    return true;
  }

  int get specificity => parts.fold(0, (sum, p) => sum + p.specificity);
}

enum Combinator { descendant, child }

class ComplexSelector {
  const ComplexSelector(this.compounds, this.combinators);

  /// Left to right; `combinators[i]` sits between `compounds[i]` and
  /// `compounds[i + 1]`.
  final List<CompoundSelector> compounds;
  final List<Combinator> combinators;

  int get specificity => compounds.fold(0, (sum, c) => sum + c.specificity);

  bool matches(StyleElement e) => _matchFrom(compounds.length - 1, e);

  bool _matchFrom(int index, StyleElement e) {
    if (!compounds[index].matches(e)) return false;
    if (index == 0) return true;
    final comb = combinators[index - 1];
    var p = e.parentElement;
    if (comb == Combinator.child) return p != null && _matchFrom(index - 1, p);
    while (p != null) {
      if (_matchFrom(index - 1, p)) return true;
      p = p.parentElement;
    }
    return false;
  }
}

/// Parses a selector list; returns null on syntax the engine does not know,
/// so the whole rule is dropped like a browser would.
List<ComplexSelector>? parseSelectorList(String source) {
  final p = _SelectorParser(source);
  final list = p.parseList();
  if (list == null || !p.atEnd) return null;
  return list;
}

class _SelectorParser {
  _SelectorParser(this.s);

  final String s;
  int i = 0;

  bool get atEnd {
    _ws();
    return i >= s.length;
  }

  void _ws() {
    while (i < s.length && ' \t\n\r'.contains(s[i])) {
      i++;
    }
  }

  List<ComplexSelector>? parseList() {
    final out = <ComplexSelector>[];
    while (true) {
      _ws();
      final c = parseComplex();
      if (c == null) return null;
      out.add(c);
      _ws();
      if (i < s.length && s[i] == ',') {
        i++;
        continue;
      }
      return out;
    }
  }

  ComplexSelector? parseComplex() {
    final compounds = <CompoundSelector>[];
    final combinators = <Combinator>[];
    final first = parseCompound();
    if (first == null) return null;
    compounds.add(first);
    while (true) {
      final before = i;
      _ws();
      final sawSpace = i > before;
      if (i >= s.length || s[i] == ',' || s[i] == ')') {
        return ComplexSelector(compounds, combinators);
      }
      Combinator comb;
      if (s[i] == '>') {
        i++;
        _ws();
        comb = Combinator.child;
      } else if (sawSpace) {
        comb = Combinator.descendant;
      } else {
        return null;
      }
      final next = parseCompound();
      if (next == null) return null;
      combinators.add(comb);
      compounds.add(next);
    }
  }

  static final _ident = RegExp(r'-?[_a-zA-Z][_a-zA-Z0-9-]*');

  String? _readIdent() {
    final m = _ident.matchAsPrefix(s, i);
    if (m == null) return null;
    i = m.end;
    return m[0];
  }

  CompoundSelector? parseCompound() {
    final parts = <SimpleSelector>[];
    while (i < s.length) {
      final ch = s[i];
      if (ch == '*') {
        i++;
        parts.add(const UniversalSelector());
      } else if (ch == '.') {
        i++;
        final name = _readIdent();
        if (name == null) return null;
        parts.add(ClassSelector(name));
      } else if (ch == '#') {
        i++;
        final name = _readIdent();
        if (name == null) return null;
        parts.add(IdSelector(name));
      } else if (ch == '[') {
        i++;
        _ws();
        final name = _readIdent();
        if (name == null) return null;
        _ws();
        String? value;
        if (i < s.length && s[i] == '=') {
          i++;
          _ws();
          if (i < s.length && (s[i] == '"' || s[i] == "'")) {
            final q = s[i];
            final end = s.indexOf(q, i + 1);
            if (end < 0) return null;
            value = s.substring(i + 1, end);
            i = end + 1;
          } else {
            value = _readIdent();
            if (value == null) return null;
          }
          _ws();
        }
        if (i >= s.length || s[i] != ']') return null;
        i++;
        parts.add(AttributeSelector(name, value));
      } else if (ch == ':') {
        i++;
        if (i < s.length && s[i] == ':') return null; // pseudo-elements unsupported
        final name = _readIdent();
        if (name == null) return null;
        if (i < s.length && s[i] == '(') {
          i++;
          if (name != 'is' && name != 'where') return null;
          final list = parseList();
          _ws();
          if (list == null || i >= s.length || s[i] != ')') return null;
          i++;
          parts.add(IsSelector(list, zeroSpecificity: name == 'where'));
        } else {
          parts.add(PseudoClassSelector(name));
        }
      } else {
        final name = _readIdent();
        if (name == null) break;
        parts.add(TypeSelector(name));
      }
    }
    return parts.isEmpty ? null : CompoundSelector(parts);
  }
}

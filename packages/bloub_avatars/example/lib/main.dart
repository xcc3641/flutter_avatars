import 'package:bloub_avatars/bloub_avatars.dart';
import 'package:flutter/material.dart';

import 'compare.dart';

void main() {
  final query = Uri.base.queryParameters;
  runApp(query.containsKey('compare')
      ? ComparePage(query: query)
      : PlaygroundApp(query: query));
}

final BloubExpression _headerFace = BloubExpression.curious;

String label(String id) => id[0].toUpperCase() + id.substring(1);

class Palette {
  const Palette(this.dark);

  final bool dark;

  Color get page => dark ? const Color(0xFF181921) : const Color(0xFFF7F8FB);
  Color get panel => dark ? const Color(0xFF242530) : Colors.white;
  Color get ink => dark ? const Color(0xFFF2F1FE) : const Color(0xFF212235);
  Color get muted => dark ? const Color(0xFFB1B1C2) : const Color(0xFF696B80);
  Color get line => dark ? const Color(0xFF3B3C4D) : const Color(0xFFE4E5EE);
  Color get accent => dark ? const Color(0xFFB6A6FF) : const Color(0xFF6751DA);
  Color get focus => dark ? const Color(0xFF403960) : const Color(0xFFF0EDFF);
  Color get flat => dark ? const Color(0xFF222431) : const Color(0xFFF1F3FE);
  Color get plush => dark ? const Color(0xFF30273C) : const Color(0xFFF6EFFB);
  Color get dots => dark ? const Color(0x21C2B7EE) : const Color(0x1C5A5595);
  Color get thumbnail =>
      dark ? const Color(0xFF242530) : const Color(0xFFFFFFFF);
}

class PlaygroundApp extends StatefulWidget {
  const PlaygroundApp({super.key, required this.query});

  final Map<String, String> query;

  @override
  State<PlaygroundApp> createState() => _PlaygroundAppState();
}

class _PlaygroundAppState extends State<PlaygroundApp> {
  late bool _dark = widget.query['dark'] == '1';
  int _reset = 0;

  @override
  Widget build(BuildContext context) {
    final p = Palette(_dark);
    return MaterialApp(
      title: 'Bloub avatars',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: p.accent,
        brightness: _dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: p.page,
      ),
      home: Scaffold(
        body: Column(
          children: [
            Container(
              color: p.panel,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Row(
                children: [
                  BloubBot(
                    shape: BloubShape.ghost,
                    color: Color(0xFF6954EC),
                    expression: _headerFace,
                    state: BloubState.idle,
                    frozenAt: 1,
                    size: 48,
                    paper: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text('Bloub',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: p.ink)),
                  const SizedBox(width: 16),
                  Text('Playground', style: TextStyle(color: p.muted)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(() => _reset++),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('Reset'),
                  ),
                  IconButton(
                    tooltip: _dark ? 'Switch to light mode' : 'Switch to dark mode',
                    onPressed: () => setState(() => _dark = !_dark),
                    icon: Icon(_dark ? Icons.light_mode : Icons.dark_mode),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Preview(
                  key: ValueKey(_reset), palette: p, query: widget.query),
            ),
          ],
        ),
      ),
    );
  }
}

class Preview extends StatefulWidget {
  const Preview({super.key, required this.palette, required this.query});

  final Palette palette;
  final Map<String, String> query;

  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  Map<String, String> get q => widget.query;

  late BloubShape _shape =
      BloubShape.values.asNameMap()[q['shape']] ?? BloubShape.ghost;
  late BloubExpression _expression =
      BloubExpression.byId(q['expression'] ?? '') ?? BloubExpression.curious;
  late Color _color = Color(0xFF000000 |
      int.parse(q['color'] ?? '8b5cf6', radix: 16));
  late PlushCharacter? _character =
      PlushCharacter.values.asNameMap()[q['character']];
  late PlushTransition _transition =
      PlushTransition.values.asNameMap()[q['transition']] ??
          PlushTransition.flip;
  late double _size =
      (double.tryParse(q['size'] ?? '') ?? 280).clamp(16, 320).toDouble();
  late bool _still = q['still'] == '1';
  bool _follow = false;
  late bool _plushGallery = q['gallery'] == 'plush';
  late String _motion = q['state'] ?? 'idle';
  int _replay = 0;

  BloubState get _flat =>
      BloubState.values.asNameMap()[_motion] ?? BloubState.idle;

  PlushState get _plush =>
      PlushState.values.asNameMap()[_motion] ?? PlushState.idle;

  void _select(String next) => setState(() {
        if (_motion == next) _replay++;
        _motion = next;
      });

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final wide = MediaQuery.sizeOf(context).width > 900;
    final stage = _panel(
      p,
      child: Column(
        children: [
          SizedBox(
            height: _size + 86 < 366 ? 366 : _size + 86,
            child: Row(
              children: [
                Expanded(child: _canvas(p, flat: true)),
                Container(width: 1, color: p.line),
                Expanded(child: _canvas(p, flat: false)),
              ],
            ),
          ),
          Container(height: 1, color: p.line),
          _toolbar(p),
        ],
      ),
    );
    final controls = _panel(p, child: _controls(p));
    final gallery = _panel(p, child: _gallery(p));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1152),
          child: Column(
            children: [
              if (wide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 2, child: stage),
                      const SizedBox(width: 20),
                      SizedBox(width: 340, child: controls),
                    ],
                  ),
                )
              else ...[
                stage,
                const SizedBox(height: 20),
                controls,
              ],
              const SizedBox(height: 20),
              gallery,
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel(Palette p, {required Widget child}) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: p.panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.line),
        ),
        child: child,
      );

  Widget _canvas(Palette p, {required bool flat}) {
    final avatar = flat
        ? BloubBot(
            key: ValueKey('flat-$_replay-$_still'),
            shape: _shape,
            color: _color,
            expression: _expression,
            size: _size,
            follow: _follow && !_still,
            fps: 30,
            paper: p.flat,
            state: _flat,
            frozenAt: _still ? _flat.pose : null,
            semanticLabel: 'Flat avatar, ${label(_flat.name)}',
          )
        : PlushBot(
            key: ValueKey('plush-$_replay-$_still'),
            character: _character,
            shape: _shape,
            color: _color,
            expression: _character == null ? _expression : null,
            size: _size,
            follow: _follow && !_still,
            fps: 30,
            state: _plush,
            transition: _transition,
            frozenAt: _still ? 1 : null,
            semanticLabel: 'Plush avatar, ${label(_plush.name)}',
          );
    return CustomPaint(
      painter: _DotGrid(flat ? p.flat : p.plush, p.dots),
      child: Stack(
        children: [
          Center(child: avatar),
          Positioned(
            left: 22,
            top: 21,
            child: Text(flat ? 'Flat' : 'Plush',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: p.ink)),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 19,
            child: Text(label(flat ? _flat.name : _plush.name),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: p.muted)),
          ),
          if (!flat)
            Positioned(
              right: 18,
              top: 12,
              child: DropdownButton<PlushCharacter?>(
                value: _character,
                underline: const SizedBox(),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Match flat')),
                  for (final c in PlushCharacter.values)
                    DropdownMenuItem(value: c, child: Text(label(c.name))),
                ],
                onChanged: (v) => setState(() => _character = v),
              ),
            ),
        ],
      ),
    );
  }

  Widget _toolbar(Palette p) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 18,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => setState(() => _still = !_still),
              icon: Icon(_still ? Icons.play_arrow : Icons.pause, size: 18),
              label: Text(_still ? 'Play' : 'Freeze'),
            ),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Size', style: TextStyle(color: p.ink)),
              SizedBox(
                width: 180,
                child: Slider(
                  min: 16,
                  max: 320,
                  divisions: 304,
                  value: _size,
                  onChanged: (v) => setState(() => _size = v),
                ),
              ),
              Text('${_size.round()} px', style: TextStyle(color: p.muted)),
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Switch(
                value: _follow && !_still,
                onChanged: _still ? null : (v) => setState(() => _follow = v),
              ),
              Text('Follow cursor', style: TextStyle(color: p.ink)),
            ]),
          ],
        ),
      );

  Widget _heading(Palette p, String title, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: '$title  ',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: p.ink)),
          TextSpan(text: value, style: TextStyle(fontSize: 13, color: p.muted)),
        ])),
      );

  Widget _controls(Palette p) {
    final hex =
        '#${(_color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(p, 'Shape', label(_shape.name)),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in BloubShape.values)
                _choice(
                  p,
                  selected: s == _shape,
                  tooltip: label(s.name),
                  onTap: () => setState(() {
                    _shape = s;
                    _character = null;
                  }),
                  child: BloubBot(
                    size: 42,
                    shape: s,
                    frozenAt: 1,
                    state: BloubState.idle,
                    color: s == _shape
                        ? const Color(0xFF7555DE)
                        : p.dark
                            ? const Color(0xFFD1D2DF)
                            : const Color(0xFF4B4E61),
                    paper: p.thumbnail,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _heading(p, 'Color', hex),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in BloubColor.values)
                Tooltip(
                  message: label(c.name),
                  child: InkWell(
                    onTap: () => setState(() {
                      _color = c.color;
                      _character = null;
                    }),
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c.color,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: p.line),
                      ),
                      child: c.color == _color
                          ? Icon(Icons.check,
                              size: 18,
                              color: c == BloubColor.cream ||
                                      c == BloubColor.amber
                                  ? Colors.black
                                  : Colors.white)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: _dropdown<BloubExpression>(
                p,
                'Expression',
                _expression,
                BloubExpression.values,
                (e) => label(e.id),
                (v) => setState(() {
                  _expression = v;
                  _character = null;
                  _motion = 'idle';
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _dropdown<PlushTransition>(
                p,
                'Plush transition',
                _transition,
                PlushTransition.values,
                (t) => label(t.name),
                (v) => setState(() => _transition = v),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _dropdown<T>(Palette p, String title, T value, List<T> values,
      String Function(T) text, ValueChanged<T> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: p.ink)),
        DropdownButton<T>(
          isExpanded: true,
          value: value,
          items: [
            for (final v in values)
              DropdownMenuItem(value: v, child: Text(text(v))),
          ],
          onChanged: (v) => v == null ? null : onChanged(v),
        ),
      ],
    );
  }

  Widget _choice(Palette p,
          {required bool selected,
          required String tooltip,
          required VoidCallback onTap,
          required Widget child}) =>
      Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: selected ? p.focus : null,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: selected ? p.accent : p.line),
            ),
            child: child,
          ),
        ),
      );

  Widget _gallery(Palette p) {
    final flatStates = [...sequence, BloubState.swirl];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('States',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: p.ink)),
            const Spacer(),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Flat')),
                ButtonSegment(value: true, label: Text('Plush')),
              ],
              selected: {_plushGallery},
              onSelectionChanged: (v) =>
                  setState(() => _plushGallery = v.first),
            ),
          ]),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!_plushGallery)
                for (final s in flatStates)
                  _stateTile(
                    p,
                    s.name,
                    s == _flat,
                    BloubBot(
                            shape: _shape,
                            color: _color,
                            expression: _expression,
                            paper: p.thumbnail,
                            size: 54,
                            state: s,
                            frozenAt: s.pose,
                          ),
                  )
              else
                for (final s in PlushState.values)
                  _stateTile(
                    p,
                    s.name,
                    s == _plush,
                    PlushBot(
                      character: _character,
                      shape: _shape,
                      color: _color,
                      expression: _character == null ? _expression : null,
                      size: 54,
                      state: s,
                      frozenAt: 1,
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stateTile(Palette p, String id, bool selected, Widget avatar) =>
      InkWell(
        onTap: () => _select(id),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 92,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? p.focus : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? p.accent : p.line),
          ),
          child: Column(children: [
            avatar,
            const SizedBox(height: 4),
            Text(label(id), style: TextStyle(fontSize: 13, color: p.ink)),
          ]),
        ),
      );
}

class _DotGrid extends CustomPainter {
  _DotGrid(this.background, this.dot);

  final Color background;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()..color = dot;
    final ox = (size.width / 2) % 16;
    final oy = (size.height / 2) % 16;
    for (var x = ox; x < size.width; x += 16) {
      for (var y = oy; y < size.height; y += 16) {
        canvas.drawCircle(Offset(x, y), 0.9, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid old) =>
      old.background != background || old.dot != dot;
}

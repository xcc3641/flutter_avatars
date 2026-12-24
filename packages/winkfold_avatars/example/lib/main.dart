import 'package:flutter/material.dart';
import 'package:winkfold_avatars/winkfold_avatars.dart';

void main() => runApp(const GalleryApp());

class GalleryApp extends StatelessWidget {
  const GalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Winkfold avatars',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF108DFB), useMaterial3: true),
      home: const GalleryPage(),
    );
  }
}

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  String _name = 'Ada Lovelace';
  String? _palette;
  AvatarShape _shape = AvatarShape.auto;
  AvatarMotion _motion = AvatarMotion.auto;
  bool _interactive = true;
  AvatarPack? _pack;

  List<Color>? get _colors => _palette == null ? null : WinkfoldPalettes.all[_palette];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = _pack == null ? allAvatars : allAvatars.where((a) => a.pack == _pack).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Winkfold avatars')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverList.list(children: [
              Row(children: [
                WinkfoldAvatar(
                  name: _name,
                  size: 96,
                  colors: _colors,
                  shape: _shape,
                  motion: _motion,
                  interactive: _interactive,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    initialValue: _name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    onChanged: (v) => setState(() => _name = v),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              _Options(
                label: 'Palette',
                values: [null, ...WinkfoldPalettes.all.keys],
                selected: _palette,
                text: (v) => v ?? 'default',
                onSelected: (v) => setState(() => _palette = v),
              ),
              _Options(
                label: 'Shape',
                values: AvatarShape.values,
                selected: _shape,
                text: (v) => v.name,
                onSelected: (v) => setState(() => _shape = v),
              ),
              _Options(
                label: 'Motion',
                values: AvatarMotion.values,
                selected: _motion,
                text: (v) => v.name,
                onSelected: (v) => setState(() => _motion = v),
              ),
              _Options(
                label: 'Pack',
                values: [null, ...AvatarPack.values],
                selected: _pack,
                text: (v) => v?.name ?? 'all',
                onSelected: (v) => setState(() => _pack = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Interactive'),
                subtitle: const Text('Eyes follow the pointer, tap to pop, profiles react'),
                value: _interactive,
                onChanged: (v) => setState(() => _interactive = v),
              ),
              const SizedBox(height: 8),
              Text('Groups', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              WinkfoldAvatarGroup.names(
                const ['Ada Lovelace', 'Grace Hopper', 'Alan Turing', 'Katherine Johnson', 'Margaret Hamilton', 'Linus Torvalds', 'Barbara Liskov'],
                max: 4,
                size: 44,
                colors: _colors,
                interactive: _interactive,
                ringColor: theme.colorScheme.surface,
              ),
              const SizedBox(height: 12),
              WinkfoldAvatarGroup.names(
                const ['Hopper', 'Turing', 'Lovelace', 'Knuth', 'Dijkstra'],
                variant: AvatarVariant.bloom,
                shape: AvatarShape.squircle,
                size: 36,
                ringColor: theme.colorScheme.surface,
              ),
              const SizedBox(height: 16),
              Text('Photo with fallback', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(children: [
                WinkfoldAvatar(
                  name: 'Broken photo',
                  src: 'https://example.invalid/missing.png',
                  size: 56,
                  shape: _shape == AvatarShape.auto ? AvatarShape.circle : _shape,
                  interactive: _interactive,
                ),
                const SizedBox(width: 12),
                const Text('The image fails to load, so the avatar takes over.'),
              ]),
              const SizedBox(height: 16),
              Text('All ${items.length} characters', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
            ]),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 88,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) => Tooltip(
                message: items[i].id,
                child: Center(
                  child: WinkfoldAvatar(
                    avatar: items[i].id,
                    name: _name,
                    size: 72,
                    colors: _colors,
                    shape: _shape,
                    motion: _motion,
                    interactive: _interactive,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Options<T> extends StatelessWidget {
  const _Options({
    required this.label,
    required this.values,
    required this.selected,
    required this.text,
    required this.onSelected,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) text;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(width: 64, child: Text(label)),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final v in values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(text(v)),
                    selected: v == selected,
                    onSelected: (_) => onSelected(v),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

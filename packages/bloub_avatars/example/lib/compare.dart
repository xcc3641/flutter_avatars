import 'package:bloub_avatars/bloub_avatars.dart';
import 'package:flutter/material.dart';

/// A fixed grid of frozen avatars, laid out exactly like
/// `tool/compare/compare.tsx` renders the original, for side-by-side
/// screenshots. Open with `?compare` (optionally `&t=0.3` to override times).
class ComparePage extends StatelessWidget {
  const ComparePage({super.key, required this.query});

  final Map<String, String> query;

  static const List<BloubState> flatStates = [
    BloubState.idle,
    BloubState.thinking,
    BloubState.wink,
    BloubState.wide,
    BloubState.notify,
  ];

  static const double cell = 180;
  static const double avatar = 160;
  static const Color flatBg = Color(0xFFF1F3FE);
  static const Color plushBg = Color(0xFFF6EFFB);

  @override
  Widget build(BuildContext context) {
    final t = double.tryParse(query['t'] ?? '');
    Widget box(Color bg, Widget child) => Container(
          width: cell,
          height: cell,
          color: bg,
          alignment: Alignment.center,
          child: child,
        );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Align(
          alignment: Alignment.topLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final s in flatStates)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    box(
                      flatBg,
                      BloubBot(
                        size: avatar,
                        shape: BloubShape.ghost,
                        color: const Color(0xFF8B5CF6),
                        expression: BloubExpression.curious,
                        paper: flatBg,
                        state: s,
                        frozenAt: t ?? s.pose,
                      ),
                    ),
                    box(
                      flatBg,
                      BloubBot(
                        size: avatar,
                        paper: flatBg,
                        state: s,
                        frozenAt: t ?? s.pose,
                      ),
                    ),
                    box(
                      plushBg,
                      PlushBot(
                        size: avatar,
                        shape: BloubShape.ghost,
                        color: const Color(0xFF8B5CF6),
                        expression: BloubExpression.curious,
                        state: PlushState.values.byName(s.name),
                        frozenAt: t ?? 1,
                      ),
                    ),
                    box(
                      plushBg,
                      PlushBot(
                        size: avatar,
                        character: PlushCharacter.nexo,
                        state: PlushState.values.byName(s.name),
                        frozenAt: t ?? 1,
                      ),
                    ),
                    box(
                      plushBg,
                      PlushBot(
                        size: avatar,
                        character: PlushCharacter.fred,
                        state: PlushState.values.byName(s.name),
                        frozenAt: t ?? 1,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

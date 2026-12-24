/// Animated flat and plush avatars. An unofficial Flutter port of Bloub.
library;

export 'src/core/colors.dart' show BloubColor, bloubNotifBlue, bloubPaper;
export 'src/core/cycles.dart'
    show Block, blockAt, defaultCycle, offsetOf, totalDuration;
export 'src/core/decor.dart' show ArcRender, ArcSegment, DotRender;
export 'src/core/engine.dart' show BotEngine, BotFrame, Disc, RenderedEye;
export 'src/core/expressions.dart' show BloubExpression;
export 'src/core/face.dart' show EyeCfg, HeadGaze;
export 'src/core/gaze.dart'
    show GazeScript, Look, lookTarget, spinLook, spinTime, turnTime;
export 'src/core/geometry.dart' show bodyRadius, halfViewBox, viewBoxSize;
export 'src/core/shapes.dart' show BloubShape;
export 'src/core/states.dart' show BloubState, sequence;
export 'src/flat/bloub_bot.dart' show BloubBot, BloubBotController;
export 'src/plush/catalogue.dart' show PlushCharacter, PlushState;
export 'src/plush/plush_bot.dart' show PlushBot;
export 'src/plush/transition.dart' show PlushTransition;

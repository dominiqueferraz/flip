import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'achievement_badge.dart';
import 'achievements.dart';
import 'art.dart';

class AchievementBrowserPosition {
  double offset = 0;
}

class AchievementCollection extends StatefulWidget {
  const AchievementCollection({
    super.key,
    required this.entries,
    required this.scene,
    required this.position,
    this.focusId,
  });
  final List<Achievement> entries;
  final SceneArt scene;
  final AchievementBrowserPosition position;
  final String? focusId;
  @override
  State<AchievementCollection> createState() => _AchievementCollectionState();
}

class _AchievementCollectionState extends State<AchievementCollection> {
  late final ScrollController scroll;
  final focus = GlobalKey();

  @override
  void initState() {
    super.initState();
    final entry = widget.entries
        .where((e) => e.id == widget.focusId)
        .firstOrNull;
    scroll = ScrollController(
      initialScrollOffset: entry == null ? widget.position.offset : 0,
      keepScrollOffset: false,
    )..addListener(() => widget.position.offset = scroll.offset);
    if (entry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = focus.currentContext;
        if (context != null) Scrollable.ensureVisible(context, alignment: .3);
      });
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final entries = widget.entries.toList()..sort(compareAchievements);
    final earned = entries.where((entry) => entry.earned).length;
    final hidden = entries
        .where(
          (entry) => entry.group == AchievementGroup.creative && !entry.earned,
        )
        .length;
    return Scaffold(
      backgroundColor: scene.dialogPaper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 20, 0),
                  child: Row(
                    children: [
                      if (Navigator.canPop(context))
                        BackButton(color: scene.ink),
                      Expanded(
                        child: Text(
                          '$earned of ${entries.length} earned',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 14,
                            color: scene.ink.withValues(alpha: .78),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Semantics(
                    header: true,
                    namesRoute: true,
                    child: Text(
                      scene.parade ? 'Ticket Book' : 'Seal Album',
                      style: scene.heading(38),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(
                    height: 1,
                    color: scene.ink.withValues(alpha: .35),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                    child: LayoutBuilder(
                      builder: (context, constraints) =>
                          _grid(context, constraints.maxWidth, entries, hidden),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(
    BuildContext context,
    double availableWidth,
    List<Achievement> entries,
    int hidden,
  ) {
    final scene = widget.scene;
    final scaler = MediaQuery.textScalerOf(context);
    final columns =
        ((availableWidth + 12) /
                (108 * math.max(1.0, scaler.scale(14) / 14) + 12))
            .floor()
            .clamp(1, 6);
    final width = (availableWidth - (columns - 1) * 12) / columns;
    final defaultStyle = DefaultTextStyle.of(context).style;
    final nameStyle = defaultStyle.copyWith(
      fontSize: 14,
      height: 1.2,
      letterSpacing: 0,
      fontFamily: scene.headingFont,
      fontWeight: FontWeight.w500,
      color: scene.ink,
    );
    final progressStyle = defaultStyle.copyWith(
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w400,
      color: scene.ink.withValues(alpha: .78),
    );
    final visible = entries.where(
      (e) => e.group != AchievementGroup.creative || e.earned,
    );
    // Give every cell room for its full name and any progress at this text size.
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
    );
    double measure(String label, TextStyle style) {
      painter.text = TextSpan(text: label, style: style);
      painter.layout(maxWidth: width);
      return painter.height;
    }

    String? progress(Achievement? e) =>
        e != null && e.count > 0 && !e.earned ? '${e.count}/${e.target}' : null;
    const progressGap = 3.0;
    final hiddenTitle = '$hidden hidden';
    var captionHeight = hidden > 0 ? measure(hiddenTitle, nameStyle) : 0.0;
    for (final entry in visible) {
      final count = progress(entry);
      final height =
          measure(entry.title, nameStyle) +
          (count == null ? 0 : progressGap + measure(count, progressStyle));
      captionHeight = math.max(captionHeight, height);
    }
    painter.dispose();
    Widget tile(Achievement? entry) {
      final title = entry?.title ?? hiddenTitle;
      final count = progress(entry);
      return SizedBox(
        key: entry == null
            ? null
            : entry.id == widget.focusId
            ? focus
            : ValueKey(entry.id),
        width: width,
        child: Semantics(
          container: true,
          excludeSemantics: true,
          label: title,
          value: entry == null
              ? null
              : entry.earned
              ? 'Earned'
              : '${entry.count} of ${entry.target}',
          child: Column(
            children: [
              if (entry == null)
                AchievementBadge.sealed(scene: widget.scene)
              else
                AchievementBadge(
                  entry: entry,
                  scene: widget.scene,
                  size: 72,
                  showCheck: true,
                ),
              const SizedBox(height: 7),
              SizedBox(
                height: captionHeight,
                child: Column(
                  children: [
                    Text(title, style: nameStyle, textAlign: TextAlign.center),
                    if (count != null) ...[
                      const SizedBox(height: progressGap),
                      Text(
                        count,
                        style: progressStyle,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 18,
      children: [
        for (final group in AchievementGroup.values) ...[
          for (final e in visible.where((e) => e.group == group)) tile(e),
          if (group == AchievementGroup.creative && hidden > 0) tile(null),
        ],
      ],
    );
  }
}

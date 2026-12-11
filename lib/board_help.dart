import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'board.dart';
import 'game_controls.dart' show spellOutSeconds;
import 'help_topics.dart';
import 'levels.dart';
import 'play_header.dart' show PlayIconButton;
import 'rules.dart';

class BoardHelp extends StatefulWidget {
  const BoardHelp({
    super.key,
    required this.art,
    required this.level,
    required this.chapters,
  });

  final SceneArt art;
  final Level level;
  final List<Chapter> chapters;

  @override
  State<BoardHelp> createState() => _BoardHelpState();
}

class _BoardHelpState extends State<BoardHelp>
    with SingleTickerProviderStateMixin {
  late final topics = helpTopics(widget.art, widget.level, widget.chapters);
  late final tabs = topics.map((topic) => topic.tab).toSet().toList();
  late final pages = [
    for (final tab in tabs) ...topics.where((topic) => topic.tab == tab),
  ];
  late int index = pages
      .indexWhere((topic) => topic.art.chapter == widget.art.chapter)
      .clamp(0, pages.length - 1);
  late final controller = PageController(initialPage: index);

  late final categoryController = TabController(
    length: tabs.length,
    initialIndex: tabs.indexOf(pages[index].tab),
    vsync: this,
  );
  final tabScroll = TabBarScrollController();

  void showTopic(int page) {
    setState(() => index = page);
    categoryController.animateTo(tabs.indexOf(pages[page].tab));
  }

  @override
  void dispose() {
    categoryController.dispose();
    tabScroll.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    final scaler = MediaQuery.textScalerOf(context);
    final labelHeight = scaler.scale(14);
    final tabStyle = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontFamily: art.headingFont,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
    final tabWidth = tabs.fold<double>(
      48,
      (width, name) => math.max(
        width,
        8 +
            TextPainter.computeWidth(
              text: TextSpan(text: name, style: tabStyle),
              textDirection: Directionality.of(context),
              textScaler: scaler,
            ).ceilToDouble(),
      ),
    );
    return Dialog(
      backgroundColor: art.paper,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(art.parade ? 8 : 18),
        side: BorderSide(color: art.ink, width: art.parade ? 2 : 1),
      ),
      child: SizedBox(
        width: 520,
        height: MediaQuery.textScalerOf(context).scale(16) > 20 ? 760 : 570,
        child: LayoutBuilder(
          builder: (context, space) {
            final scrollTabs = tabs.length * tabWidth > space.maxWidth;
            final compact =
                space.maxHeight < 430 ||
                (space.maxWidth < 350 &&
                    MediaQuery.textScalerOf(context).scale(16) > 20) ||
                MediaQuery.textScalerOf(context).scale(16) > 26;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Help',
                            style: TextStyle(
                              fontFamily: art.headingFont,
                              fontSize: compact ? 22 : 28,
                              fontWeight: FontWeight.w700,
                              color: art.ink,
                            ),
                          ),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
                Scrollbar(
                  controller: tabScroll,
                  thumbVisibility: scrollTabs,
                  scrollbarOrientation: ScrollbarOrientation.top,
                  thickness: 3,
                  child: TabBar(
                    controller: categoryController,
                    scrollController: tabScroll,
                    isScrollable: scrollTabs,
                    tabAlignment: scrollTabs
                        ? TabAlignment.start
                        : TabAlignment.fill,
                    labelPadding: EdgeInsets.symmetric(
                      horizontal: scrollTabs ? 8 : 4,
                    ),
                    labelStyle: tabStyle,
                    unselectedLabelStyle: TextStyle(
                      fontFamily: art.headingFont,
                      fontSize: 14,
                    ),
                    labelColor: art.ink,
                    unselectedLabelColor: art.ink.withValues(alpha: .78),
                    indicatorColor: art.ink,
                    indicatorWeight: 3,
                    dividerColor: art.ink.withValues(alpha: .24),
                    tabs: [
                      for (final name in tabs)
                        Tab(
                          text: name,
                          height: math.max(48, labelHeight * 1.5 + 12),
                        ),
                    ],
                    onTap: (tab) => controller.jumpToPage(
                      pages.indexWhere((topic) => topic.tab == tabs[tab]),
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    role: SemanticsRole.tabPanel,
                    child: PageView.builder(
                      controller: controller,
                      itemCount: pages.length,
                      onPageChanged: showTopic,
                      itemBuilder: (_, i) => _TopicPage(
                        topic: pages[i],
                        ink: art.ink,
                        paper: art.paper,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PlayIconButton(
                        art: art,
                        label: 'Previous topic',
                        icon: Icons.arrow_back_rounded,
                        onPressed: index == 0
                            ? null
                            : () => controller.jumpToPage(index - 1),
                      ),
                      Flexible(
                        child: Text(
                          'Topic ${index + 1} of ${pages.length}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: art.ink),
                        ),
                      ),
                      PlayIconButton(
                        art: art,
                        label: 'Next topic',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: index + 1 == pages.length
                            ? null
                            : () => controller.jumpToPage(index + 1),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopicPage extends StatefulWidget {
  const _TopicPage({
    required this.topic,
    required this.ink,
    required this.paper,
  });
  final HelpTopic topic;
  final Color ink, paper;

  @override
  State<_TopicPage> createState() => _TopicPageState();
}

class _TopicPageState extends State<_TopicPage> {
  final controller = ScrollController(keepScrollOffset: false);
  bool moreBelow = false;

  @override
  void initState() {
    super.initState();
    controller.addListener(updateHint);
  }

  void updateHint() {
    if (!controller.hasClients) return;
    final more = controller.position.extentAfter > 1;
    if (more != moreBelow) setState(() => moreBelow = more);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (_) {
          updateHint();
          return false;
        },
        child: Scrollbar(
          controller: controller,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            child: _HelpEntry(topic: widget.topic, ink: widget.ink),
          ),
        ),
      ),
      if (moreBelow)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: ColoredBox(
              color: widget.paper,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '↓ Scroll for more',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: widget.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _HelpEntry extends StatelessWidget {
  const _HelpEntry({required this.topic, required this.ink});
  final HelpTopic topic;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    var run = Run(topic.example);
    for (var beat = 0; beat < topic.beat; beat++) {
      run = run.advance();
    }
    final scene = topic.art;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            topic.title,
            style: TextStyle(
              fontFamily: scene.headingFont,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360, maxHeight: 110),
            child: AspectRatio(
              aspectRatio: topic.example.width / topic.example.height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scene.paper,
                  border: Border.all(color: scene.ink.withValues(alpha: .25)),
                  borderRadius: BorderRadius.circular(scene.parade ? 4 : 10),
                  image: DecorationImage(
                    image: AssetImage(scene.backdrop),
                    fit: BoxFit.cover,
                    opacity: .16,
                  ),
                ),
                child: ExcludeSemantics(
                  child: GameBoard(
                    route: preview(run),
                    fraction: .25,
                    art: scene,
                    flipAge: double.infinity,
                    history: const [],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          topic.text,
          semanticsLabel: spellOutSeconds(topic.text),
          style: TextStyle(color: ink, fontSize: 16, height: 1.35),
        ),
      ],
    );
  }
}

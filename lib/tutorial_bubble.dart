import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'game_controls.dart' show spellOutSeconds;

class TutorialBubble extends StatelessWidget {
  const TutorialBubble({
    super.key,
    required this.art,
    required this.launching,
    this.lesson,
    this.showActionHint = true,
    this.multiBall = false,
    this.alignment,
    this.showArtworkHint = false,
    this.singleMirror = false,
    this.actions,
  });

  final SceneArt art;
  final bool showActionHint, showArtworkHint;
  final bool launching, singleMirror, multiBall;
  final Alignment? alignment;
  final String? lesson;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final ink = art.ink;
    final message = launching
        ? 'Tap to launch'
        : singleMirror
        ? (art.parade ? 'Tap to flip the paddle' : 'Tap to turn the mirror')
        : art.parade
        ? 'Tap to flip all paddles'
        : 'Tap to turn all mirrors';
    final actionStyle = TextStyle(
      fontFamily: art.headingFont,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: ink,
      shadows: const [],
    );
    Widget cue(IconData icon, Widget text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: ink, size: 19),
        const SizedBox(width: 9),
        Flexible(child: text),
      ],
    );
    return Align(
      // A loose overlay hugs the paper. Inside a full-size board, aim
      // between the two launch lanes or below the opening exit.
      heightFactor: 1,
      alignment:
          alignment ??
          FractionalOffset(
            .5,
            multiBall
                ? .5
                : showArtworkHint
                ? .39
                : (launching ? .17 : .79),
          ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Semantics(
          liveRegion: true,
          child: CustomPaint(
            key: const ValueKey('tutorial-paper'),
            painter: _BubblePaper(art: art, pointsUp: launching),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cue(
                      showActionHint
                          ? Icons.touch_app_outlined
                          : Icons.route_outlined,
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (lesson != null)
                            Text(
                              lesson!,
                              semanticsLabel: spellOutSeconds(lesson!),
                              style: TextStyle(
                                color: ink,
                                fontSize: 15,
                                shadows: const [],
                              ),
                            ),
                          if (showActionHint) Text(message, style: actionStyle),
                        ],
                      ),
                    ),
                    if (showArtworkHint) ...[
                      const SizedBox(height: 10),
                      cue(
                        Icons.image_outlined,
                        Text(
                          'Hold to view artwork',
                          style: TextStyle(
                            color: ink,
                            fontSize: 15,
                            shadows: const [],
                          ),
                        ),
                      ),
                    ],
                    if (actions != null) ...[
                      const SizedBox(height: 8),
                      actions!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BubblePaper extends CustomPainter {
  const _BubblePaper({required this.art, required this.pointsUp});

  final SceneArt art;
  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(bounds, Radius.circular(art.parade ? 9 : 17)),
      );
    final edge = pointsUp ? 0.0 : size.height;
    final tip = pointsUp ? -9.0 : size.height + 9;
    final tail = Path()
      ..moveTo(18, edge)
      ..lineTo(14, tip)
      ..lineTo(34, edge)
      ..close();
    final bubble = Path.combine(PathOperation.union, body, tail);
    if (!art.parade) {
      canvas.drawShadow(bubble, art.ink.withValues(alpha: .45), 4, false);
    } else {
      canvas.drawPath(
        bubble.shift(const Offset(1.5, 2)),
        Paint()..color = art.ink,
      );
    }
    canvas.drawPath(
      bubble,
      Paint()..color = art.parade ? const Color(0xfffffae9) : art.paper,
    );
    canvas.drawPath(
      bubble,
      Paint()
        ..color = art.ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = art.parade ? 2 : 1,
    );
  }

  @override
  bool shouldRepaint(_BubblePaper old) =>
      old.art.style != art.style || old.pointsUp != pointsUp;
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'licenses.dart';

class GameAboutButton extends StatelessWidget {
  const GameAboutButton({super.key, required this.title, required this.art});

  final String title;
  final SceneArt art;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: art.ink,
      minimumSize: const Size(48, 48),
      textStyle: TextStyle(fontFamily: art.headingFont),
    ),
    child: const Text('About'),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) {
        final labels = MaterialLocalizations.of(context);
        final textTheme = Theme.of(context).textTheme;
        return AlertDialog(
          scrollable: true,
          semanticLabel: 'About $title',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    art.parade
                        ? 'assets/art/sprites/pocket-blip.png'
                        : art.zenEmblem,
                    width: 48,
                    height: 48,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.headlineSmall),
                        Text(
                          [
                            if (appBuildName != null) 'Version $appBuildName',
                            if (appBuildNumber != null)
                              '(build $appBuildNumber)',
                          ].join(' '),
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text(
                art.parade
                    ? 'Flip the paddles together to bounce your blip through '
                          'the Sunday Ink puzzles and into the exit well.'
                    : 'Guide a bead of light through the painted landscapes '
                          'of Zen. Each tap turns the mirrors together.',
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => openGameLicenses(context),
              child: Text(labels.viewLicensesButtonLabel),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(labels.closeButtonLabel),
            ),
          ],
        );
      },
    ),
  );
}

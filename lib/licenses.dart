import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

void openGameLicenses(BuildContext context) {
  final navigator = Navigator.of(context);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => themes.wrap(const _LicensesPage())),
  );
}

typedef _Package = MapEntry<String, List<LicenseEntry>>;

Future<List<_Package>> _loadPackages() async {
  final notices = <String, List<LicenseEntry>>{};
  await for (final entry in LicenseRegistry.licenses) {
    for (final name in entry.packages) {
      (notices[name] ??= []).add(entry);
    }
  }
  // Flutter puts the first registered package before the alphabetical list.
  return [
    ...notices.entries.take(1),
    ...notices.entries.skip(1).toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase())),
  ];
}

class _LicensesPage extends StatefulWidget {
  const _LicensesPage();

  @override
  State<_LicensesPage> createState() => _LicensesPageState();
}

class _LicensesPageState extends State<_LicensesPage> {
  late final packages = _loadPackages();
  _Package? selected;

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final title = theme.textTheme.titleLarge!.copyWith(
      fontWeight: FontWeight.bold,
    );
    final subtitle = theme.textTheme.bodyMedium!;
    final scaler = MediaQuery.textScalerOf(context);
    double lineHeight(TextStyle style) =>
        scaler.scale(style.fontSize!) * (style.height ?? 1.2);

    return Scaffold(
      backgroundColor: theme.cardColor,
      appBar: AppBar(
        centerTitle: true,
        toolbarHeight: math.max(
          kToolbarHeight,
          lineHeight(title) + lineHeight(subtitle) + 8,
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(labels.licensesPageTitle, style: title),
            Text('Powered by Flutter', style: subtitle),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<_Package>>(
          future: packages,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Couldn’t load licenses.'));
            }
            final entries = snapshot.data;
            if (entries == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final wide = MediaQuery.sizeOf(context).width >= 720;
            final current = selected ?? entries.firstOrNull;
            final list = ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final package = entries[index];
                return ListTile(
                  title: Text(package.key),
                  subtitle: Text(
                    labels.licensesPackageDetailText(package.value.length),
                  ),
                  selected: wide && package == current,
                  onTap: () {
                    if (wide) {
                      setState(() => selected = package);
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Theme(
                          data: theme,
                          child: _PackagePage(package: package),
                        ),
                      ),
                    );
                  },
                );
              },
            );
            if (!wide || current == null) return list;
            return Row(
              children: [
                SizedBox(width: 320, child: list),
                const VerticalDivider(width: 1),
                Expanded(
                  child: _PackagePage(
                    key: ValueKey(current.key),
                    package: current,
                    inPane: true,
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

class _PackagePage extends StatelessWidget {
  const _PackagePage({super.key, required this.package, this.inPane = false});
  final bool inPane;
  final _Package package;

  @override
  Widget build(BuildContext context) => Scaffold(
    primary: !inPane,
    backgroundColor: Theme.of(context).cardColor,
    appBar: AppBar(
      automaticallyImplyLeading: !inPane,
      title: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(package.key),
        subtitle: Text(
          MaterialLocalizations.of(context)
              .licensesPackageDetailText(package.value.length),
        ),
      ),
    ),
    body: SafeArea(
      top: false,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: package.value.length,
        separatorBuilder: (_, _) => const Divider(height: 32),
        itemBuilder: (context, index) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final paragraph in package.value[index].paragraphs)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: math.max(0, paragraph.indent) * 16.0,
                  bottom: 8,
                ),
                child: Text(
                  paragraph.text,
                  textAlign: paragraph.indent == LicenseParagraph.centeredIndent
                      ? TextAlign.center
                      : TextAlign.start,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

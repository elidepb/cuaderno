import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/settings/settings_providers.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../l10n/es.dart';
import 'font_license_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fontAsync = ref.watch(defaultFontFamilyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(Es.settingsTitle),
        leading: IconButton(
          tooltip: Es.back,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: fontAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text(Es.dbErrorBody)),
        data: (current) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  Es.settingsDefaultFont,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  Es.settingsDefaultFontBody,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              for (final font in NoteFonts.all)
                ListTile(
                  key: Key('default-font-${font.key}'),
                  selected: font.key == current,
                  title: Text(
                    font.label,
                    style: TextStyle(
                      fontFamily: font.family,
                      fontSize: 18,
                      color: CuadernoColors.title,
                    ),
                  ),
                  trailing: font.key == current
                      ? const Icon(Icons.check, color: CuadernoColors.emphasis)
                      : null,
                  onTap: () => ref
                      .read(defaultFontFamilyProvider.notifier)
                      .setFont(font.key),
                ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  Es.settingsFontAttribution,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  Es.settingsFontAttributionBody,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              for (final font in NoteFonts.all)
                ListTile(
                  key: Key('attr-font-${font.key}'),
                  title: Text(
                    font.label,
                    style: TextStyle(
                      fontFamily: font.family,
                      fontSize: 18,
                      color: CuadernoColors.title,
                    ),
                  ),
                  subtitle: Text('${font.designer} · ${Es.fontLicenseOfl}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FontLicensePage(font: font),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 16),
              ListTile(
                key: const Key('open-about'),
                title: const Text(Es.about),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/acerca'),
              ),
            ],
          );
        },
      ),
    );
  }
}

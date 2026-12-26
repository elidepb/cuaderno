import 'package:flutter/material.dart';

import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../core/theme/paper_palette.dart';
import '../../l10n/es.dart';

Future<String?> showNoteFontSheet({
  required BuildContext context,
  required String currentKey,
}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CuadernoColors.background,
    showDragHandle: true,
    builder: (context) {
      final maxHeight = MediaQuery.sizeOf(context).height * 0.7;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    Es.fontSheetTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final font in NoteFonts.all)
                        ListTile(
                          selected: font.key == currentKey,
                          title: Text(
                            font.label,
                            style: TextStyle(
                              fontFamily: font.family,
                              fontSize: 18,
                              color: CuadernoColors.title,
                            ),
                          ),
                          trailing: font.key == currentKey
                              ? const Icon(
                                  Icons.check,
                                  color: CuadernoColors.emphasis,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(font.key),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<String?> showPaperColorSheet({
  required BuildContext context,
  required String currentHex,
}) {
  final current = normalizePaperHex(currentHex);
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CuadernoColors.background,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                Es.paperSheetTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final swatch in PaperPalette.swatches)
                    _PaperChoice(
                      swatch: swatch,
                      selected: swatch.hex == current,
                      onTap: () => Navigator.of(context).pop(swatch.hex),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PaperChoice extends StatelessWidget {
  const _PaperChoice({
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final PaperSwatch swatch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: swatch.label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: swatch.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? CuadernoColors.emphasis
                  : CuadernoColors.divider,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, size: 20, color: CuadernoColors.title)
              : null,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/theme/cuaderno_colors.dart';
import '../../l10n/es.dart';

class MissingMedia extends StatelessWidget {
  const MissingMedia({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: CuadernoColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CuadernoColors.divider),
      ),
      child: const Text(
        Es.imageMissing,
        style: TextStyle(color: CuadernoColors.secondary),
      ),
    );
  }
}

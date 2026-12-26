import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/es.dart';
import 'cuaderno_colors.dart';

/// Paleta de hoja: blanco, crema, gris claro y tintes suaves.
/// El texto `#2B2B2B` cumple WCAG AA sobre cada color.
class PaperSwatch {
  const PaperSwatch({required this.id, required this.hex, required this.label});

  final String id;
  final String hex;
  final String label;

  Color get color => parsePaperColor(hex);
}

abstract final class PaperPalette {
  static const whiteHex = '#FFFFFF';

  static const swatches = <PaperSwatch>[
    PaperSwatch(id: 'blanco', hex: '#FFFFFF', label: Es.paperWhite),
    PaperSwatch(id: 'crema', hex: '#F4EBD8', label: Es.paperCream),
    PaperSwatch(id: 'gris', hex: '#E6E6E6', label: Es.paperGray),
    PaperSwatch(id: 'rosa', hex: '#F3E0DC', label: Es.paperRose),
    PaperSwatch(id: 'menta', hex: '#DCEBDD', label: Es.paperMint),
    PaperSwatch(id: 'cielo', hex: '#DCE6F0', label: Es.paperSky),
    PaperSwatch(id: 'lila', hex: '#E6DFF0', label: Es.paperLilac),
  ];

  static PaperSwatch byHex(String hex) {
    final normalized = normalizePaperHex(hex);
    return swatches.firstWhere(
      (swatch) => swatch.hex == normalized,
      orElse: () => swatches.first,
    );
  }
}

String normalizePaperHex(String hex) {
  final value = hex.trim().replaceFirst('#', '').toUpperCase();
  if (value.length != 6) return PaperPalette.whiteHex;
  return '#$value';
}

Color parsePaperColor(String hex) {
  final value = normalizePaperHex(hex).substring(1);
  return Color(int.parse('FF$value', radix: 16));
}

/// Contraste WCAG entre dos colores opacos.
double contrastRatio(Color foreground, Color background) {
  final lighter = math.max(
    foreground.computeLuminance(),
    background.computeLuminance(),
  );
  final darker = math.min(
    foreground.computeLuminance(),
    background.computeLuminance(),
  );
  return (lighter + 0.05) / (darker + 0.05);
}

bool paperContrastMeetsAa(String hex) {
  return contrastRatio(CuadernoColors.title, parsePaperColor(hex)) >= 4.5;
}

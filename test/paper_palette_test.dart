import 'package:cuaderno/core/theme/cuaderno_colors.dart';
import 'package:cuaderno/core/theme/note_fonts.dart';
import 'package:cuaderno/core/theme/paper_palette.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cada color de hoja cumple WCAG AA con el texto de la nota', () {
    for (final swatch in PaperPalette.swatches) {
      expect(
        paperContrastMeetsAa(swatch.hex),
        isTrue,
        reason: '${swatch.label} ${swatch.hex}',
      );
      expect(
        contrastRatio(CuadernoColors.title, swatch.color),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('un hex desconocido vuelve a blanco', () {
    expect(normalizePaperHex('nope'), PaperPalette.whiteHex);
    expect(normalizePaperHex('#f4ebd8'), '#F4EBD8');
    expect(PaperPalette.byHex('#F4EBD8').id, 'crema');
  });

  test('una clave de fuente desconocida vuelve a sans', () {
    expect(NoteFonts.byKey('comic').key, NoteFontKeys.sans);
    expect(NoteFonts.familyOf(NoteFontKeys.serif), 'SourceSerif4');
    expect(NoteFonts.familyOf(NoteFontKeys.mono), 'SourceCodePro');
    expect(NoteFonts.familyOf(NoteFontKeys.inter), 'Inter');
    expect(NoteFonts.all, hasLength(12));
    expect(
      NoteFonts.all.map((font) => font.licenseAsset).toSet(),
      hasLength(12),
    );
  });
}

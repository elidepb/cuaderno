import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

import '../theme/note_fonts.dart';

class PdfNoteFonts {
  const PdfNoteFonts({required this.regular, required this.bold});

  final pw.Font regular;
  final pw.Font bold;
}

Future<PdfNoteFonts> loadPdfNoteFonts(
  String fontKey, {
  AssetBundle? bundle,
}) async {
  final assets = pdfFontAssetsOf(fontKey);
  final loader = bundle ?? rootBundle;
  final regular = pw.Font.ttf(await loader.load(assets.regular));
  final boldAsset = assets.bold;
  final bold = boldAsset == null
      ? regular
      : pw.Font.ttf(await loader.load(boldAsset));
  return PdfNoteFonts(regular: regular, bold: bold);
}

({String regular, String? bold}) pdfFontAssetsOf(String? fontKey) {
  switch (NoteFonts.byKey(fontKey).key) {
    case NoteFontKeys.serif:
      return (
        regular: 'assets/fonts/SourceSerif4-Regular.ttf',
        bold: 'assets/fonts/SourceSerif4-SemiBold.ttf',
      );
    case NoteFontKeys.mono:
      return (
        regular: 'assets/fonts/SourceCodePro-Regular.ttf',
        bold: 'assets/fonts/SourceCodePro-SemiBold.ttf',
      );
    case NoteFontKeys.inter:
      return (regular: 'assets/fonts/Inter.ttf', bold: null);
    case NoteFontKeys.nunito:
      return (regular: 'assets/fonts/NunitoSans.ttf', bold: null);
    case NoteFontKeys.atkinson:
      return (
        regular: 'assets/fonts/AtkinsonHyperlegible-Regular.ttf',
        bold: 'assets/fonts/AtkinsonHyperlegible-Bold.ttf',
      );
    case NoteFontKeys.plex:
      return (regular: 'assets/fonts/IBMPlexSans.ttf', bold: null);
    case NoteFontKeys.lora:
      return (regular: 'assets/fonts/Lora.ttf', bold: null);
    case NoteFontKeys.literata:
      return (regular: 'assets/fonts/Literata.ttf', bold: null);
    case NoteFontKeys.baskerville:
      return (regular: 'assets/fonts/LibreBaskerville.ttf', bold: null);
    case NoteFontKeys.jetbrains:
      return (regular: 'assets/fonts/JetBrainsMono.ttf', bold: null);
    case NoteFontKeys.caveat:
      return (regular: 'assets/fonts/Caveat.ttf', bold: null);
    case NoteFontKeys.sans:
    default:
      return (
        regular: 'assets/fonts/SourceSans3-Regular.ttf',
        bold: 'assets/fonts/SourceSans3-SemiBold.ttf',
      );
  }
}

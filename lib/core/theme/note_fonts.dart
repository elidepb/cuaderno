import 'package:flutter/material.dart';

import '../../l10n/es.dart';

/// Claves persistidas en `notes.fontFamily` y en Ajustes.
abstract final class NoteFontKeys {
  static const sans = 'sans';
  static const serif = 'serif';
  static const mono = 'mono';
  static const inter = 'inter';
  static const nunito = 'nunito';
  static const atkinson = 'atkinson';
  static const plex = 'plex';
  static const lora = 'lora';
  static const literata = 'literata';
  static const baskerville = 'baskerville';
  static const jetbrains = 'jetbrains';
  static const caveat = 'caveat';

  static const all = [
    sans,
    serif,
    mono,
    inter,
    nunito,
    atkinson,
    plex,
    lora,
    literata,
    baskerville,
    jetbrains,
    caveat,
  ];
}

class NoteFont {
  const NoteFont({
    required this.key,
    required this.family,
    required this.label,
    required this.designer,
    required this.copyright,
    required this.licenseAsset,
    required this.sourceUrl,
  });

  final String key;
  final String family;
  final String label;
  final String designer;
  final String copyright;
  final String licenseAsset;
  final String sourceUrl;
}

abstract final class NoteFonts {
  static const sans = NoteFont(
    key: NoteFontKeys.sans,
    family: 'SourceSans3',
    label: Es.fontSans,
    designer: 'Paul D. Hunt, Adobe',
    copyright: "Copyright 2010-2024 Adobe, with Reserved Font Name 'Source'.",
    licenseAsset: 'assets/fonts/OFL-SourceSans3.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Source+Sans+3',
  );
  static const serif = NoteFont(
    key: NoteFontKeys.serif,
    family: 'SourceSerif4',
    label: Es.fontSerif,
    designer: 'Frank Grießhammer, Adobe',
    copyright: "Copyright 2014-2023 Adobe, with Reserved Font Name 'Source'.",
    licenseAsset: 'assets/fonts/OFL-SourceSerif4.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Source+Serif+4',
  );
  static const mono = NoteFont(
    key: NoteFontKeys.mono,
    family: 'SourceCodePro',
    label: Es.fontMono,
    designer: 'Paul D. Hunt, Adobe',
    copyright: "Copyright 2023 Adobe, with Reserved Font Name 'Source'.",
    licenseAsset: 'assets/fonts/OFL-SourceCodePro.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Source+Code+Pro',
  );
  static const inter = NoteFont(
    key: NoteFontKeys.inter,
    family: 'Inter',
    label: Es.fontInter,
    designer: 'Rasmus Andersson',
    copyright: 'Copyright 2020 The Inter Project Authors.',
    licenseAsset: 'assets/fonts/OFL-Inter.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Inter',
  );
  static const nunito = NoteFont(
    key: NoteFontKeys.nunito,
    family: 'NunitoSans',
    label: Es.fontNunito,
    designer:
        'Vernon Adams, Jacques Le Bailly, Manvel Shmavonyan, Alexei Vanyashin',
    copyright: 'Copyright 2016 The Nunito Sans Project Authors.',
    licenseAsset: 'assets/fonts/OFL-NunitoSans.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Nunito+Sans',
  );
  static const atkinson = NoteFont(
    key: NoteFontKeys.atkinson,
    family: 'AtkinsonHyperlegible',
    label: Es.fontAtkinson,
    designer: 'Braille Institute, Applied Design Works',
    copyright: 'Copyright 2020 Braille Institute of America, Inc.',
    licenseAsset: 'assets/fonts/OFL-AtkinsonHyperlegible.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Atkinson+Hyperlegible',
  );
  static const plex = NoteFont(
    key: NoteFontKeys.plex,
    family: 'IBMPlexSans',
    label: Es.fontPlex,
    designer: 'Mike Abbink, Bold Monday',
    copyright: 'Copyright 2017 IBM Corp., with Reserved Font Name "Plex".',
    licenseAsset: 'assets/fonts/OFL-IBMPlexSans.txt',
    sourceUrl: 'https://fonts.google.com/specimen/IBM+Plex+Sans',
  );
  static const lora = NoteFont(
    key: NoteFontKeys.lora,
    family: 'Lora',
    label: Es.fontLora,
    designer: 'Cyreal',
    copyright:
        'Copyright 2011 The Lora Project Authors, with Reserved Font Name "Lora".',
    licenseAsset: 'assets/fonts/OFL-Lora.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Lora',
  );
  static const literata = NoteFont(
    key: NoteFontKeys.literata,
    family: 'Literata',
    label: Es.fontLiterata,
    designer: 'TypeTogether',
    copyright: 'Copyright 2017 The Literata Project Authors.',
    licenseAsset: 'assets/fonts/OFL-Literata.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Literata',
  );
  static const baskerville = NoteFont(
    key: NoteFontKeys.baskerville,
    family: 'LibreBaskerville',
    label: Es.fontBaskerville,
    designer: 'Impallari Type',
    copyright: 'Copyright 2012 The Libre Baskerville Project Authors.',
    licenseAsset: 'assets/fonts/OFL-LibreBaskerville.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Libre+Baskerville',
  );
  static const jetbrains = NoteFont(
    key: NoteFontKeys.jetbrains,
    family: 'JetBrainsMono',
    label: Es.fontJetbrains,
    designer: 'JetBrains, Philipp Nurullin, Konstantin Bulenkov',
    copyright: 'Copyright 2020 The JetBrains Mono Project Authors.',
    licenseAsset: 'assets/fonts/OFL-JetBrainsMono.txt',
    sourceUrl: 'https://fonts.google.com/specimen/JetBrains+Mono',
  );
  static const caveat = NoteFont(
    key: NoteFontKeys.caveat,
    family: 'Caveat',
    label: Es.fontCaveat,
    designer: 'Impallari Type',
    copyright: 'Copyright 2014 The Caveat Project Authors.',
    licenseAsset: 'assets/fonts/OFL-Caveat.txt',
    sourceUrl: 'https://fonts.google.com/specimen/Caveat',
  );

  static const all = [
    sans,
    serif,
    mono,
    inter,
    nunito,
    atkinson,
    plex,
    lora,
    literata,
    baskerville,
    jetbrains,
    caveat,
  ];

  static NoteFont byKey(String? key) {
    return all.firstWhere((font) => font.key == key, orElse: () => sans);
  }

  static String familyOf(String? key) => byKey(key).family;

  static TextStyle apply(TextStyle style, String? key) {
    return style.copyWith(fontFamily: familyOf(key));
  }
}

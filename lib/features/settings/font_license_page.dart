import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/note_fonts.dart';
import '../../l10n/es.dart';

class FontLicensePage extends StatelessWidget {
  const FontLicensePage({super.key, required this.font});

  final NoteFont font;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(font.label),
        leading: IconButton(
          tooltip: Es.back,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: FutureBuilder<String>(
        future: rootBundle.loadString(font.licenseAsset),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text(Es.fontLicenseMissing));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                font.designer,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                font.copyright,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                Es.fontLicenseOfl,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                font.sourceUrl,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              SelectableText(
                snapshot.data!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'SourceCodePro',
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

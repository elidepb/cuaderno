import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

abstract class ExportSharer {
  Future<void> shareFiles(List<File> files);
}

class SharePlusSharer implements ExportSharer {
  const SharePlusSharer();

  @override
  Future<void> shareFiles(List<File> files) async {
    if (files.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [for (final file in files) XFile(file.path)],
        fileNameOverrides: [for (final file in files) p.basename(file.path)],
      ),
    );
  }
}

final exportSharerProvider = Provider<ExportSharer>((ref) {
  return const SharePlusSharer();
});

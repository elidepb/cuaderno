import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'file_store.dart';

final fileStoreProvider = Provider<FileStore>((ref) {
  return FileStore();
});

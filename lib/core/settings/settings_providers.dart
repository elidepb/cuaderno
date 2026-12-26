import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/note_fonts.dart';
import 'settings_store.dart';

final settingsStoreProvider = Provider<SettingsStore>((ref) => SettingsStore());

final defaultFontFamilyProvider =
    AsyncNotifierProvider<DefaultFontFamilyNotifier, String>(
      DefaultFontFamilyNotifier.new,
    );

class DefaultFontFamilyNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() {
    return ref.read(settingsStoreProvider).defaultFontFamily();
  }

  Future<void> setFont(String key) async {
    final resolved = NoteFonts.byKey(key).key;
    await ref.read(settingsStoreProvider).setDefaultFontFamily(resolved);
    state = AsyncData(resolved);
  }
}

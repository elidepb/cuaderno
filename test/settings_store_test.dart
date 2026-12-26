import 'package:cuaderno/core/settings/settings_store.dart';
import 'package:cuaderno/core/theme/note_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('la fuente por defecto empieza en sans y se guarda', () async {
    final store = SettingsStore();
    expect(await store.defaultFontFamily(), NoteFontKeys.sans);

    await store.setDefaultFontFamily(NoteFontKeys.serif);
    expect(await store.defaultFontFamily(), NoteFontKeys.serif);

    await store.setDefaultFontFamily('comic');
    expect(await store.defaultFontFamily(), NoteFontKeys.sans);
  });
}

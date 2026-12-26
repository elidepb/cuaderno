import 'package:cuaderno/core/notes/search_excerpt.dart';
import 'package:cuaderno/core/search/fts_query.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('menos de 2 caracteres no arma consulta FTS', () {
    expect(ftsPrefixQuery(''), isNull);
    expect(ftsPrefixQuery('a'), isNull);
    expect(ftsPrefixQuery('  a  '), isNull);
    expect(ftsPrefixQuery('ab'), '"ab"*');
    expect(ftsPrefixQuery('sao paulo'), '"sao"* "paulo"*');
  });

  test('el extracto resalta el término aunque cambie la tilde', () {
    final excerpt = searchExcerpt(
      'Hoy tomamos café en la reunión de equipo',
      'cafe',
    );
    expect(excerpt.text.toLowerCase(), contains('café'));
    expect(excerpt.ranges, isNotEmpty);
    final range = excerpt.ranges.first;
    expect(
      foldSearchText(excerpt.text.substring(range.start, range.end)),
      'cafe',
    );
  });

  test('el título resaltado usa el título de la nota', () {
    final title = highlightedTitle(
      title: 'Presupuesto anual',
      plainText: 'cuerpo',
      query: 'anual',
    );
    expect(title.text, 'Presupuesto anual');
    expect(title.ranges, isNotEmpty);
  });
}

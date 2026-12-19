import 'package:flutter_test/flutter_test.dart';
import 'package:motocall/theme.dart';

void main() {
  test('Türkçe büyük harf', () {
    expect(trUpper('Filiz'), 'FİLİZ');
    expect(trUpper('ılık'), 'ILIK');
  });
}

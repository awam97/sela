import 'package:flutter_test/flutter_test.dart';
import 'package:sela_mobile/services/api_v1.dart';

void main() {
  test('money groups thousands and keeps decimals only when needed', () {
    expect(money(1500), '1,500');
    expect(money(1234567.5), '1,234,567.50');
    expect(money(0), '0');
    expect(money(-300), '-300');
  });

  test('toNum reads numbers sent as strings', () {
    expect(toNum('1200.5'), 1200.5);
    expect(toNum(null), 0);
    expect(toNum(3), 3);
  });

  test('listOf skips anything that is not a map', () {
    expect(listOf([{'id': 1}, 'x', null]).length, 1);
    expect(listOf(null), isEmpty);
  });

  test('idOf falls back to the kind-specific key', () {
    expect(idOf({'class_id': '4'}, 'class'), 4);
    expect(idOf({'id': 7}), 7);
  });
}

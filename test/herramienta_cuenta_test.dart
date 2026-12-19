import 'package:calculadora_cuentas_ia/herramienta_cuenta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('100 entre 4 con 10% de propina', () {
    final r = ejecutarDividirCuenta({
      'total': 100,
      'personas': 4,
      'porcentaje_propina': 10,
    });
    expect(r.containsKey('error'), isFalse);
    expect(r['propina'], 10.0);
    expect(r['total_con_propina'], 110.0);
    expect(r['por_persona'], 27.5);
  });

  test('personas igual a cero devuelve error', () {
    final r = ejecutarDividirCuenta({
      'total': 100,
      'personas': 0,
      'porcentaje_propina': 10,
    });
    expect(r.containsKey('error'), isTrue);
  });

  test('personas decimal devuelve error', () {
    final r = ejecutarDividirCuenta({
      'total': 100,
      'personas': 2.5,
      'porcentaje_propina': 10,
    });
    expect(r.containsKey('error'), isTrue);
  });

  test('total negativo devuelve error', () {
    final r = ejecutarDividirCuenta({
      'total': -50,
      'personas': 2,
      'porcentaje_propina': 10,
    });
    expect(r.containsKey('error'), isTrue);
  });

  test('propina fuera de rango devuelve error', () {
    final r = ejecutarDividirCuenta({
      'total': 100,
      'personas': 2,
      'porcentaje_propina': 150,
    });
    expect(r.containsKey('error'), isTrue);
  });

  test('argumentos faltantes devuelven error', () {
    final r = ejecutarDividirCuenta({'total': 100});
    expect(r.containsKey('error'), isTrue);
  });
}
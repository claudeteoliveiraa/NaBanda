import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:nabanda/services/estatistica_gps.dart';

void main() {
  test('média e desvio padrão de valores conhecidos', () {
    final v = [2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0];
    expect(EstatisticaGps.media(v), 5.0);
    expect(EstatisticaGps.desvioPadrao(v), closeTo(2.138, 0.001)); // amostral (n − 1)
  });

  test('percentil com interpolação', () {
    expect(EstatisticaGps.percentil([0, 10, 20, 30, 40], 0.5), 20);
    expect(EstatisticaGps.percentil([0, 10], 0.95), closeTo(9.5, 1e-9));
  });

  test('Box-Muller gera N(0,1): média ≈ 0 e desvio ≈ 1', () {
    final r = math.Random(1);
    final z = <double>[];
    for (var i = 0; i < 50000; i++) {
      final (a, b) = EstatisticaGps.normalPadrao(r);
      z..add(a)..add(b);
    }
    expect(EstatisticaGps.media(z), closeTo(0, 0.02));
    expect(EstatisticaGps.desvioPadrao(z), closeTo(1, 0.02));
  });

  test('Monte Carlo aproxima a fórmula exata do raio 95 %', () {
    final mc = EstatisticaGps.raioMonteCarlo(4, n: 200000, random: math.Random(42));
    final exato = EstatisticaGps.raioFormula(4); // 4 · 2,4477 ≈ 9,79 m
    expect(exato, closeTo(9.79, 0.01));
    expect(mc, closeTo(exato, 0.1));
  });

  test('uma leitura muito errada é descartada (outlier)', () {
    final leituras = [
      for (var i = 0; i < 9; i++) LeituraGps(38.70690 + i * 0.000005, -9.15310 + i * 0.000004, 5),
      const LeituraGps(38.70790, -9.15310, 5), // ~110 m ao lado
    ];
    final a = EstatisticaGps.analisar(leituras, random: math.Random(7));
    expect(a.descartadas, 1);
    expect(a.leituras, 9);
    expect(a.latitude, closeTo(38.70692, 0.00001));
    expect(a.raio95MonteCarlo, closeTo(a.raio95Formula, 0.5));
  });
}

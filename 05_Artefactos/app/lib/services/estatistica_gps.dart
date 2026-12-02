import 'dart:math' as math;

// =============================================================================
//  Matemática Discreta — Estatística + Método de Monte Carlo aplicados ao GPS
// =============================================================================
//
//  Problema: uma única leitura do GPS pode estar errada vários metros (prédios,
//  árvores, interferências). Uma morada digital tem de apontar para a PORTA certa.
//
//  Solução (3 passos):
//   1. ESTATÍSTICA DESCRITIVA — fazem-se várias leituras e calcula-se a média
//      (o ponto final) e o desvio padrão (o quanto as leituras variam).
//   2. DETEÇÃO DE OUTLIERS (z-score) — leituras muito afastadas das outras
//      (mais de 2 desvios padrão acima da distância média) são descartadas.
//   3. MÉTODO DE MONTE CARLO — simulam-se 10 000 posições possíveis da entrada
//      com uma distribuição normal (gerada com Box-Muller) e calcula-se o
//      percentil 95 das distâncias: é o "raio de confiança a 95 %".
//      O resultado é confirmado pela fórmula exata r = σ·√(−2·ln(1 − 0,95)).
//
//  Este ficheiro não depende do Flutter nem do GPS, por isso é testado em
//  test/estatistica_gps_test.dart com valores conhecidos.
// =============================================================================

/// Uma leitura do GPS: posição + precisão que o próprio telemóvel indica (metros).
class LeituraGps {
  final double latitude;
  final double longitude;
  final double precisao;
  const LeituraGps(this.latitude, this.longitude, [this.precisao = 0]);
}

/// Resultado da análise de várias leituras.
class AnaliseGps {
  final double latitude; // média das leituras válidas
  final double longitude;
  final int leituras; // leituras usadas
  final int descartadas; // outliers removidos
  final double desvioPadrao; // dispersão entre leituras (m)
  final double precisaoMediaGps; // precisão média indicada pelo GPS (m)
  final double sigma; // desvio padrão total por eixo usado na simulação (m)
  final double raio95MonteCarlo; // raio de confiança 95 % estimado por Monte Carlo (m)
  final double raio95Formula; // o mesmo raio pela fórmula exata (m), para validar
  final int simulacoes;

  const AnaliseGps({
    required this.latitude,
    required this.longitude,
    required this.leituras,
    required this.descartadas,
    required this.desvioPadrao,
    required this.precisaoMediaGps,
    required this.sigma,
    required this.raio95MonteCarlo,
    required this.raio95Formula,
    required this.simulacoes,
  });
}

class EstatisticaGps {
  EstatisticaGps._();

  /// Metros por grau de latitude (aproximação usada em distâncias curtas).
  static const double metrosPorGrau = 111320.0;

  // ---------------------------------------------------------------------------
  //  1. Estatística descritiva
  // ---------------------------------------------------------------------------

  /// Média aritmética: x̄ = (x1 + x2 + ... + xn) / n
  static double media(List<double> v) {
    if (v.isEmpty) return 0;
    var soma = 0.0;
    for (final x in v) {
      soma += x;
    }
    return soma / v.length;
  }

  /// Desvio padrão amostral: s = √( Σ(xi − x̄)² / (n − 1) )
  static double desvioPadrao(List<double> v) {
    if (v.length < 2) return 0;
    final m = media(v);
    var soma = 0.0;
    for (final x in v) {
      soma += (x - m) * (x - m);
    }
    return math.sqrt(soma / (v.length - 1));
  }

  /// Percentil p (0..1) de uma lista ORDENADA, com interpolação linear.
  static double percentil(List<double> ordenados, double p) {
    if (ordenados.isEmpty) return 0;
    final pos = p * (ordenados.length - 1);
    final i = pos.floor();
    final j = math.min(i + 1, ordenados.length - 1);
    return ordenados[i] + (ordenados[j] - ordenados[i]) * (pos - i);
  }

  // ---------------------------------------------------------------------------
  //  2. Método de Monte Carlo
  // ---------------------------------------------------------------------------

  /// Dois números com distribuição normal padrão N(0,1) — transformação de Box-Muller:
  /// z1 = √(−2·ln u1)·cos(2πu2),  z2 = √(−2·ln u1)·sin(2πu2), com u1, u2 uniformes em ]0,1].
  static (double, double) normalPadrao(math.Random r) {
    final u1 = 1.0 - r.nextDouble(); // evita ln(0)
    final u2 = r.nextDouble();
    final raio = math.sqrt(-2 * math.log(u1));
    return (raio * math.cos(2 * math.pi * u2), raio * math.sin(2 * math.pi * u2));
  }

  /// Raio que contém [confianca] dos pontos, estimado por Monte Carlo:
  /// simula [n] erros (σ·z1, σ·z2), calcula a distância de cada um ao centro
  /// e devolve o percentil [confianca] dessas distâncias.
  static double raioMonteCarlo(double sigma, {int n = 10000, double confianca = 0.95, math.Random? random}) {
    if (sigma <= 0) return 0;
    final r = random ?? math.Random();
    final distancias = List<double>.generate(n, (_) {
      final (z1, z2) = normalPadrao(r);
      return math.sqrt((sigma * z1) * (sigma * z1) + (sigma * z2) * (sigma * z2));
    })
      ..sort();
    return percentil(distancias, confianca);
  }

  /// Fórmula exata (distribuição de Rayleigh) para comparar com o Monte Carlo.
  static double raioFormula(double sigma, {double confianca = 0.95}) =>
      sigma * math.sqrt(-2 * math.log(1 - confianca));

  // ---------------------------------------------------------------------------
  //  3. Análise completa das leituras
  // ---------------------------------------------------------------------------

  static AnaliseGps analisar(List<LeituraGps> leituras, {int simulacoes = 10000, math.Random? random}) {
    if (leituras.isEmpty) throw ArgumentError('Sem leituras do GPS.');

    // Converte graus em metros num plano local (x = Este, y = Norte) à volta do centro.
    final lat0 = media(leituras.map((l) => l.latitude).toList());
    final lon0 = media(leituras.map((l) => l.longitude).toList());
    final cosLat = math.cos(lat0 * math.pi / 180);
    double x(LeituraGps l) => (l.longitude - lon0) * metrosPorGrau * cosLat;
    double y(LeituraGps l) => (l.latitude - lat0) * metrosPorGrau;

    // Outliers por z-score: descarta leituras cuja distância ao centro seja maior
    // do que (distância média + 2 desvios padrão). Só com 4+ leituras.
    var validas = leituras;
    if (leituras.length >= 4) {
      final d = leituras.map((l) => math.sqrt(x(l) * x(l) + y(l) * y(l))).toList();
      final limite = media(d) + 2 * desvioPadrao(d);
      final filtradas = [for (var i = 0; i < leituras.length; i++) if (d[i] <= limite) leituras[i]];
      if (filtradas.length >= 3) validas = filtradas;
    }

    // Média (o ponto final da morada) e desvio padrão das leituras válidas.
    final latitude = media(validas.map((l) => l.latitude).toList());
    final longitude = media(validas.map((l) => l.longitude).toList());
    final sx = desvioPadrao(validas.map(x).toList());
    final sy = desvioPadrao(validas.map(y).toList());
    final dispersao = math.sqrt((sx * sx + sy * sy) / 2);

    // O GPS indica uma precisão (raio de ~68 %). Num erro normal 2D, r68 = σ·√(−2·ln 0,32).
    final comPrecisao = validas.where((l) => l.precisao > 0).map((l) => l.precisao).toList();
    final precisaoMedia = media(comPrecisao);
    final sigmaGps = precisaoMedia / math.sqrt(-2 * math.log(0.32));

    // Duas fontes de erro independentes → as variâncias somam-se: σ² = σ1² + σ2²
    final sigma = math.sqrt(dispersao * dispersao + sigmaGps * sigmaGps);

    return AnaliseGps(
      latitude: latitude,
      longitude: longitude,
      leituras: validas.length,
      descartadas: leituras.length - validas.length,
      desvioPadrao: dispersao,
      precisaoMediaGps: precisaoMedia,
      sigma: sigma,
      raio95MonteCarlo: raioMonteCarlo(sigma, n: simulacoes, random: random),
      raio95Formula: raioFormula(sigma),
      simulacoes: simulacoes,
    );
  }
}

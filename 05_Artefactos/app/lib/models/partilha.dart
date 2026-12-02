import '../i18n/traducoes.dart';

/// Link temporário para partilhar uma morada com quem quiseres (família, amigos, um técnico, uma entrega...).
class Partilha {
  final int id;
  final String codigo;
  final String link;
  final DateTime? criada;
  final DateTime? expira;

  /// 'ativa', 'expirada' ou 'revogada'
  final String estado;
  final int consultas;

  const Partilha({
    required this.id,
    required this.codigo,
    required this.link,
    this.criada,
    this.expira,
    required this.estado,
    this.consultas = 0,
  });

  factory Partilha.fromJson(Map<String, dynamic> j) => Partilha(
        id: (j['id'] as num).toInt(),
        codigo: j['codigo'].toString(),
        // Deep link: abre a morada diretamente na app NaBanda
        link: 'nabanda://morada/${j['codigo']}',
        criada: DateTime.tryParse('${j['criada']}')?.toLocal(),
        expira: j['expira'] == null ? null : DateTime.tryParse('${j['expira']}')?.toLocal(),
        estado: (j['estado'] ?? 'ativa').toString(),
        consultas: (j['consultas'] as num?)?.toInt() ?? 0,
      );

  bool get ativa => estado == 'ativa' && (expira == null || expira!.isAfter(DateTime.now()));

  /// "Expira em 2 h 40 min", "Sem prazo", "Expirou", "Desativado"
  String get prazoTexto {
    if (estado == 'revogada') return tr('Desativado');
    if (!ativa) return tr('Expirou');
    if (expira == null) return tr('Sem prazo');
    final d = expira!.difference(DateTime.now());
    if (d.inMinutes < 60) return tr('Expira em {0} min', [d.inMinutes.clamp(1, 59)]);
    if (d.inHours < 48) {
      final m = d.inMinutes % 60;
      return tr('Expira em {0} h{1}', [d.inHours, m > 0 ? ' $m min' : '']);
    }
    return tr('Expira em {0} dias', [d.inDays]);
  }
}

/// Durações que o servidor aceita (chaves iguais às de config.js).
enum DuracaoPartilha {
  entrega('entrega', '3 horas', 'Uma visita rápida'),
  dia('24h', '24 horas', 'Até amanhã'),
  semana('7d', '7 dias', 'Uma semana'),
  sempre('sempre', 'Sem prazo', 'Até desativares');

  final String valor;
  final String nome;
  final String detalhe;
  const DuracaoPartilha(this.valor, this.nome, this.detalhe);
}

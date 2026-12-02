import 'package:flutter/material.dart';

import '../i18n/traducoes.dart';

/// Grupo de moradas (a "hierarquia"): Casa, Família › Avós, Amigos, Trabalho...
/// Um grupo pode ter um grupo-pai ([pai]); só existe um nível de subgrupos.
class Grupo {
  final int id;
  final int? pai;
  final String nome;
  final String icone;
  final String cor;
  final int ordem;
  final int total;

  const Grupo({
    required this.id,
    this.pai,
    required this.nome,
    this.icone = 'outros',
    this.cor = 'vermelho',
    this.ordem = 0,
    this.total = 0,
  });

  factory Grupo.fromJson(Map<String, dynamic> j) => Grupo(
        id: (j['id'] as num).toInt(),
        pai: (j['pai'] as num?)?.toInt(),
        nome: (j['nome'] ?? '').toString(),
        icone: (j['icone'] ?? 'outros').toString(),
        cor: (j['cor'] ?? 'vermelho').toString(),
        ordem: (j['ordem'] as num?)?.toInt() ?? 0,
        total: (j['total'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'pai': pai, 'nome': nome, 'icone': icone, 'cor': cor, 'ordem': ordem, 'total': total};

  /// Nome a mostrar: os grupos iniciais (Casa, Família...) aparecem traduzidos em inglês.
  String get nomeMostrado => tr(nome);

  bool get principal => pai == null;
  IconData get iconeDados => iconesGrupo[icone] ?? Icons.folder_outlined;
  Color get corDados => coresGrupo[cor] ?? const Color(0xFFC8102E);

  /// Degradê do "cartão" do grupo (estilo cofres do Revolut).
  LinearGradient get degrade => degradeDaCor(cor);
}

/// Ícones que o servidor aceita (as chaves têm de ser iguais às de config.js).
const Map<String, IconData> iconesGrupo = {
  'casa': Icons.home_rounded,
  'familia': Icons.family_restroom_rounded,
  'amigos': Icons.groups_rounded,
  'trabalho': Icons.work_rounded,
  'estrela': Icons.star_rounded,
  'coracao': Icons.favorite_rounded,
  'escola': Icons.school_rounded,
  'saude': Icons.local_hospital_rounded,
  'loja': Icons.storefront_rounded,
  'outros': Icons.folder_rounded,
};

const Map<String, Color> coresGrupo = {
  'vermelho': Color(0xFFE11D2E),
  'dourado': Color(0xFFE8A317),
  'preto': Color(0xFF2A2526),
  'azul': Color(0xFF2F6FED),
  'verde': Color(0xFF1B9E5A),
  'roxo': Color(0xFF7B3FE4),
  'laranja': Color(0xFFF2711C),
  'rosa': Color(0xFFE5488A),
};

LinearGradient degradeDaCor(String cor) {
  final base = coresGrupo[cor] ?? coresGrupo['vermelho']!;
  final escura = Color.lerp(base, Colors.black, .45)!;
  final clara = Color.lerp(base, Colors.white, .12)!;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [clara, base, escura],
  );
}

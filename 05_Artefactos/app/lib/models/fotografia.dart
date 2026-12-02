import 'package:flutter/material.dart';

/// Categorias das fotografias de uma morada (iguais às do servidor).
enum CategoriaFoto {
  entrada('entrada', 'Entrada', Icons.door_front_door_outlined),
  fachada('fachada', 'Fachada', Icons.home_outlined),
  referencia('referencia', 'Ponto de referência', Icons.place_outlined),
  rua('rua', 'Rua / acesso', Icons.add_road);

  const CategoriaFoto(this.valor, this.nome, this.icone);

  /// Valor enviado e recebido da API.
  final String valor;

  /// Nome mostrado ao utilizador.
  final String nome;
  final IconData icone;

  static CategoriaFoto deValor(String? valor) => CategoriaFoto.values
      .firstWhere((c) => c.valor == valor, orElse: () => CategoriaFoto.entrada);
}

/// Fotografia já guardada no servidor.
class Fotografia {
  final int? id;
  final String url; // ex.: /uploads/1763....jpg
  final CategoriaFoto categoria;
  final String? legenda;

  const Fotografia({this.id, required this.url, required this.categoria, this.legenda});

  factory Fotografia.fromJson(Map<String, dynamic> json) => Fotografia(
        id: (json['id'] as num?)?.toInt(),
        url: (json['url'] ?? '').toString(),
        categoria: CategoriaFoto.deValor(json['categoria']?.toString()),
        legenda: json['legenda']?.toString(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'url': url, 'categoria': categoria.valor, 'legenda': legenda};
}

/// Fotografia escolhida no telemóvel, ainda por enviar.
class FotoNova {
  final String caminho;
  CategoriaFoto? categoria;

  FotoNova(this.caminho, [this.categoria]);
}

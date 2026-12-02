import 'fotografia.dart';
import '../i18n/traducoes.dart';

class Address {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String references;
  final String? photoPath;
  final String? code; // código gerado pelo servidor (ex.: NAB-LOC-001)
  final String? ownerName;
  final List<Fotografia> fotografias;

  /// Grupo onde EU guardei esta morada (Casa, Família...). null = sem grupo.
  final int? grupoId;

  /// Marcada com estrela na minha lista.
  final bool favorita;

  /// true = fui eu que a criei; false = guardei-a de outra pessoa.
  final bool minha;

  /// true = criada sem internet: está só no telemóvel e será enviada quando houver rede.
  final bool pendente;

  const Address({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.references,
    this.photoPath,
    this.code,
    this.ownerName,
    this.fotografias = const [],
    this.grupoId,
    this.favorita = false,
    this.minha = true,
    this.pendente = false,
  });

  factory Address.fromJson(Map<String, dynamic> json) {
    final fotos = (json['fotografias'] as List<dynamic>?) ?? const [];
    return Address(
      id: json['add_id'].toString(),
      name: (json['add_name'] ?? '').toString(),
      latitude: double.parse(json['loc_latitude'].toString()),
      longitude: double.parse(json['loc_longitude'].toString()),
      references: (json['add_description'] ?? '').toString(),
      code: json['add_code']?.toString(),
      ownerName: json['use_name']?.toString(),
      fotografias: fotos
          .map((f) => Fotografia.fromJson(Map<String, dynamic>.from(f as Map)))
          .toList(),
      grupoId: (json['grupo'] as num?)?.toInt(),
      favorita: json['favorita'] == true,
      minha: json['minha'] != false,
      photoPath: json['photoPath']?.toString(),
      pendente: json['pendente'] == true,
    );
  }

  /// Formato igual ao da API (para guardar no telemóvel e usar sem internet).
  Map<String, dynamic> toJson() => {
        'add_id': id,
        'add_name': name,
        'loc_latitude': latitude,
        'loc_longitude': longitude,
        'add_description': references,
        'add_code': code,
        'use_name': ownerName,
        'fotografias': fotografias.map((f) => f.toJson()).toList(),
        'grupo': grupoId,
        'favorita': favorita,
        'minha': minha,
        'photoPath': photoPath,
        'pendente': pendente,
      };

  // Código a mostrar: o do servidor; se não houver (dados de exemplo), o id.
  String get displayCode => code ?? (pendente ? tr('Por enviar') : id);

  /// Deep link que abre esta morada na app.
  String get linkApp => 'nabanda://morada/$displayCode';

  Address copyWith({
    String? name,
    double? latitude,
    double? longitude,
    String? references,
    String? photoPath,
    List<Fotografia>? fotografias,
    int? grupoId,
    bool semGrupo = false,
    bool? favorita,
  }) {
    return Address(
      id: id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      references: references ?? this.references,
      photoPath: photoPath ?? this.photoPath,
      code: code,
      ownerName: ownerName,
      fotografias: fotografias ?? this.fotografias,
      grupoId: semGrupo ? null : (grupoId ?? this.grupoId),
      favorita: favorita ?? this.favorita,
      minha: minha,
      pendente: pendente,
    );
  }
}

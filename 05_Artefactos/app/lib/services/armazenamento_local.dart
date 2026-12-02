import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fotografia.dart';
import '../models/grupo.dart';
import '../models/morada.dart';

/// Morada criada sem internet, à espera de ser enviada para o servidor.
class MoradaPendente {
  final String idTemporario;
  final String nome;
  final String referencias;
  final double latitude;
  final double longitude;
  final int? grupo;
  final List<FotoNova> fotos; // caminhos de cópias guardadas na pasta da app

  MoradaPendente({
    required this.idTemporario,
    required this.nome,
    required this.referencias,
    required this.latitude,
    required this.longitude,
    required this.fotos,
    this.grupo,
  });

  Map<String, dynamic> toJson() => {
        'id': idTemporario,
        'nome': nome,
        'referencias': referencias,
        'latitude': latitude,
        'longitude': longitude,
        'grupo': grupo,
        'fotos': [for (final f in fotos) {'caminho': f.caminho, 'categoria': f.categoria?.valor}],
      };

  factory MoradaPendente.fromJson(Map<String, dynamic> j) => MoradaPendente(
        idTemporario: j['id'].toString(),
        nome: j['nome'].toString(),
        referencias: (j['referencias'] ?? '').toString(),
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        grupo: (j['grupo'] as num?)?.toInt(),
        fotos: [
          for (final f in (j['fotos'] as List<dynamic>? ?? const []))
            FotoNova((f as Map)['caminho'].toString(), CategoriaFoto.deValor(f['categoria']?.toString())),
        ],
      );

  /// Como aparece na lista enquanto não é enviada.
  Address comoMorada() => Address(
        id: idTemporario,
        name: nome,
        latitude: latitude,
        longitude: longitude,
        references: referencias,
        photoPath: fotos.isEmpty ? null : fotos.first.caminho,
        grupoId: grupo,
        minha: true,
        pendente: true,
      );
}

/// Guarda no telemóvel uma cópia das moradas e dos grupos (para abrir sem internet)
/// e a fila de moradas criadas offline.
///
/// Tudo fica separado por utilizador (chave com o email), para não misturar contas.
class ArmazenamentoLocal {
  ArmazenamentoLocal._();

  static String _chave(String tipo, String conta) => 'nabanda_${tipo}_$conta';

  // ---------- Cópia das moradas e grupos ----------

  static Future<void> guardarMoradas(String conta, List<Address> moradas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chave('moradas', conta),
        jsonEncode(moradas.where((m) => !m.pendente).map((m) => m.toJson()).toList()));
    await prefs.setString(_chave('sincronizado', conta), DateTime.now().toIso8601String());
  }

  static Future<List<Address>?> lerMoradas(String conta) async {
    final prefs = await SharedPreferences.getInstance();
    final txt = prefs.getString(_chave('moradas', conta));
    if (txt == null) return null;
    try {
      return (jsonDecode(txt) as List<dynamic>)
          .map((j) => Address.fromJson(Map<String, dynamic>.from(j as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Quando foi a última vez que as moradas vieram do servidor.
  static Future<DateTime?> ultimaSincronizacao(String conta) async {
    final prefs = await SharedPreferences.getInstance();
    return DateTime.tryParse(prefs.getString(_chave('sincronizado', conta)) ?? '');
  }

  static Future<void> guardarGrupos(String conta, List<Grupo> grupos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chave('grupos', conta), jsonEncode(grupos.map((g) => g.toJson()).toList()));
  }

  static Future<List<Grupo>?> lerGrupos(String conta) async {
    final prefs = await SharedPreferences.getInstance();
    final txt = prefs.getString(_chave('grupos', conta));
    if (txt == null) return null;
    try {
      return (jsonDecode(txt) as List<dynamic>)
          .map((j) => Grupo.fromJson(Map<String, dynamic>.from(j as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  // ---------- Fila de moradas criadas sem internet ----------

  static Future<List<MoradaPendente>> lerPendentes(String conta) async {
    final prefs = await SharedPreferences.getInstance();
    final txt = prefs.getString(_chave('pendentes', conta));
    if (txt == null) return [];
    try {
      return (jsonDecode(txt) as List<dynamic>)
          .map((j) => MoradaPendente.fromJson(Map<String, dynamic>.from(j as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> guardarPendentes(String conta, List<MoradaPendente> lista) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chave('pendentes', conta), jsonEncode(lista.map((p) => p.toJson()).toList()));
  }

  /// As fotos tiradas ficam numa pasta temporária que o Android pode limpar;
  /// por isso copiamos para a pasta da app até a morada ser enviada.
  static Future<List<FotoNova>> copiarFotos(List<FotoNova> fotos) async {
    final pasta = Directory('${(await getApplicationDocumentsDirectory()).path}/fotos_por_enviar');
    if (!await pasta.exists()) await pasta.create(recursive: true);
    final copias = <FotoNova>[];
    for (var i = 0; i < fotos.length; i++) {
      final origem = File(fotos[i].caminho);
      final ext = fotos[i].caminho.contains('.') ? fotos[i].caminho.split('.').last : 'jpg';
      final destino = '${pasta.path}/${DateTime.now().microsecondsSinceEpoch}_$i.$ext';
      await origem.copy(destino);
      copias.add(FotoNova(destino, fotos[i].categoria));
    }
    return copias;
  }

  static Future<void> apagarFotos(MoradaPendente p) async {
    for (final f in p.fotos) {
      try {
        await File(f.caminho).delete();
      } catch (_) {}
    }
  }
}

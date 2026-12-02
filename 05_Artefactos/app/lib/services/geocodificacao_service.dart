import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Morada por extenso de um ponto (ex.: "Avenida da Liberdade, 120" / "Santo António, Lisboa").
class EnderecoCurto {
  final String linha1;
  final String linha2;
  const EnderecoCurto(this.linha1, this.linha2);

  @override
  String toString() => linha2.isEmpty ? linha1 : '$linha1, $linha2';
}

/// Resultado da pesquisa de um sítio.
class ResultadoPesquisa {
  final String nome;
  final String detalhe;
  final LatLng ponto;
  const ResultadoPesquisa(this.nome, this.detalhe, this.ponto);
}

/// Converte coordenadas em morada (e pesquisa sítios) com o serviço gratuito Nominatim (OpenStreetMap).
/// Se falhar (sem rede), devolve null / lista vazia e a app continua a funcionar com as coordenadas.
class GeocodificacaoService {
  GeocodificacaoService._();

  static const _cabecalhos = {'User-Agent': 'NaBanda/1.0 (projeto academico IADE)'};
  static final Map<String, EnderecoCurto?> _cache = {};

  static String _chave(LatLng p) => '${p.latitude.toStringAsFixed(4)},${p.longitude.toStringAsFixed(4)}';

  static EnderecoCurto? _deMorada(Map<String, dynamic> a) {
    String? primeiro(List<String> chaves) {
      for (final k in chaves) {
        final v = a[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return null;
    }

    final rua = primeiro(['road', 'pedestrian', 'footway', 'residential', 'path']);
    final numero = primeiro(['house_number']);
    final bairro = primeiro(['neighbourhood', 'suburb', 'quarter', 'city_district', 'village']);
    final cidade = primeiro(['city', 'town', 'municipality', 'county', 'state']);

    final linha1 = rua == null ? (bairro ?? cidade) : (numero == null ? rua : '$rua, $numero');
    if (linha1 == null) return null;
    final partes = <String>[
      if (bairro != null && bairro != linha1) bairro,
      if (cidade != null && cidade != linha1) cidade,
    ];
    return EnderecoCurto(linha1, partes.join(', '));
  }

  /// Coordenadas -> morada por extenso.
  static Future<EnderecoCurto?> endereco(LatLng p) async {
    final chave = _chave(p);
    if (_cache.containsKey(chave)) return _cache[chave];
    try {
      final uri = Uri.parse('https://nominatim.openstreetmap.org/reverse'
          '?format=jsonv2&zoom=18&addressdetails=1&accept-language=pt'
          '&lat=${p.latitude}&lon=${p.longitude}');
      final res = await http.get(uri, headers: _cabecalhos).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final corpo = jsonDecode(res.body);
      if (corpo is! Map || corpo['address'] is! Map) return null;
      final e = _deMorada(Map<String, dynamic>.from(corpo['address'] as Map));
      _cache[chave] = e;
      return e;
    } catch (_) {
      return null;
    }
  }

  /// Pesquisa de sítios em Portugal.
  static Future<List<ResultadoPesquisa>> pesquisar(String texto) async {
    final t = texto.trim();
    if (t.length < 3) return const [];
    try {
      final uri = Uri.parse('https://nominatim.openstreetmap.org/search'
          '?format=jsonv2&addressdetails=1&limit=6&accept-language=pt&countrycodes=pt'
          '&q=${Uri.encodeQueryComponent(t)}');
      final res = await http.get(uri, headers: _cabecalhos).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final lista = jsonDecode(res.body);
      if (lista is! List) return const [];
      return lista.whereType<Map>().map((m) {
        final mapa = Map<String, dynamic>.from(m);
        final ponto = LatLng(double.parse('${mapa['lat']}'), double.parse('${mapa['lon']}'));
        final morada = mapa['address'] is Map ? _deMorada(Map<String, dynamic>.from(mapa['address'] as Map)) : null;
        final nome = (mapa['name'] is String && (mapa['name'] as String).isNotEmpty)
            ? mapa['name'] as String
            : (morada?.linha1 ?? '${mapa['display_name']}'.split(',').first);
        return ResultadoPesquisa(nome, morada?.linha2 ?? '', ponto);
      }).toList();
    } catch (_) {
      return const [];
    }
  }
}

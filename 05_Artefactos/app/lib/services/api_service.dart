import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, SocketException;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/fotografia.dart';
import '../models/grupo.dart';
import '../models/morada.dart';
import '../models/partilha.dart';
import '../i18n/traducoes.dart';

/// Erro devolvido pela API (ou de ligação), com mensagem pronta a mostrar.
class ApiException implements Exception {
  final String mensagem;
  final int? status;

  /// Erros por campo enviados pelo servidor (ex.: {"email": "Email inválido."})
  final Map<String, String> campos;

  /// Resposta completa do servidor (ex.: bloqueada, precisaVerificacao, esperaSegundos)
  final Map<String, dynamic> dados;

  /// true = não houve resposta (sem internet, servidor desligado ou demasiado lento).
  /// Nestes casos a app usa o que tem guardado no telemóvel (modo offline).
  final bool semLigacao;

  ApiException(this.mensagem, {this.status, this.campos = const {}, this.dados = const {}, this.semLigacao = false});

  @override
  String toString() => mensagem;
}

/// Resposta do registo ou da palavra-passe certa: falta o código enviado por email.
class PedidoCodigo {
  final String email;
  final String mensagem;

  /// Só no login: identifica o pedido entre a palavra-passe e o código (2.º fator).
  final String? desafio;

  /// Só no modo demo do servidor (sem email configurado): o código, para preencher sozinho.
  final String? codigoDemo;

  PedidoCodigo({required this.email, required this.mensagem, this.desafio, this.codigoDemo});

  factory PedidoCodigo.fromJson(Map<String, dynamic> json, {String email = ''}) => PedidoCodigo(
        email: (json['email'] ?? email).toString(),
        mensagem: (json['mensagem'] ?? tr('Enviámos um código para o teu email.')).toString(),
        desafio: json['desafio']?.toString(),
        codigoDemo: json['codigoDemo']?.toString(),
      );
}

/// Sessão iniciada (token Bearer + utilizador).
class SessaoApi {
  final String token;
  final int id;
  final String nome;
  final String email;

  /// true = "Manter sessão iniciada" (sessão de 30 dias no servidor).
  final bool persistente;

  SessaoApi({
    required this.token,
    required this.id,
    required this.nome,
    required this.email,
    this.persistente = true,
  });

  factory SessaoApi.fromJson(Map<String, dynamic> json) {
    final u = Map<String, dynamic>.from(json['utilizador'] as Map);
    final sessao = json['sessao'] is Map ? Map<String, dynamic>.from(json['sessao'] as Map) : const {};
    return SessaoApi(
      token: json['token'] as String,
      id: (u['id'] as num).toInt(),
      nome: u['nome'].toString(),
      email: u['email'].toString(),
      persistente: sessao['persistente'] != false,
    );
  }
}

/// Sessão ativa no servidor (um dispositivo com sessão iniciada).
class SessaoAtiva {
  final int id;
  final String dispositivo;
  final DateTime? ultimoUso;
  final bool persistente;
  final bool atual;

  SessaoAtiva({
    required this.id,
    required this.dispositivo,
    this.ultimoUso,
    required this.persistente,
    required this.atual,
  });

  factory SessaoAtiva.fromJson(Map<String, dynamic> json) => SessaoAtiva(
        id: (json['id'] as num).toInt(),
        dispositivo: (json['dispositivo'] ?? tr('Dispositivo desconhecido')).toString(),
        ultimoUso: DateTime.tryParse('${json['ultimoUso']}')?.toLocal(),
        persistente: json['persistente'] == true,
        atual: json['atual'] == true,
      );
}

class ApiService {
  // Emulador Android: 10.0.2.2 é o "localhost" do Mac.
  // iOS Simulator / Chrome / macOS: localhost.
  // Telemóvel real: põe aqui o IP do Mac (ex.: '192.168.1.20').
  // ignore: unnecessary_nullable_for_final_variable_declarations
  static const String? ipTelemovelReal = null;

  static String get baseUrl {
    if (ipTelemovelReal != null) return 'http://$ipTelemovelReal:3000';
    if (kIsWeb) return 'http://localhost:3000';
    if (Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  /// Endereço a usar nos links e QR codes (o IP do Mac na rede Wi-Fi, que um telemóvel real
  /// consegue abrir). Quem o sabe é o servidor (GET /api/config); até lá usa o baseUrl.
  static String? _urlPublico;
  static String get urlPublico => _urlPublico ?? baseUrl;

  static Future<void> carregarUrlPublico() async {
    if (_urlPublico != null) return;
    try {
      final r = await http.get(Uri.parse('$baseUrl/api/config')).timeout(const Duration(seconds: 5));
      if (r.statusCode == 200) _urlPublico = (jsonDecode(r.body) as Map<String, dynamic>)['urlPublico'] as String?;
    } catch (_) {}
  }

  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _timeoutUpload = Duration(seconds: 60);
  static const String _semLigacao =
      'Sem ligação ao servidor. Confirma a internet e que o servidor (node server.js) está a correr.';

  /// Token Bearer da sessão atual (definido pelo SessionController).
  static String? token;

  /// Chamado quando o servidor responde 401 a um pedido autenticado.
  static void Function()? onSessaoExpirada;

  /// URL completo de uma fotografia guardada no servidor.
  static String fotoUrl(String caminho) =>
      caminho.startsWith('http') ? caminho : '$baseUrl$caminho';

  /// Nome do dispositivo guardado com a sessão no servidor.
  static String get dispositivo {
    if (kIsWeb) return tr('Browser');
    final so = Platform.isAndroid
        ? tr('Android')
        : Platform.isIOS
            ? 'iPhone'
            : Platform.operatingSystem;
    return tr('App NaBanda · {0}', [so]);
  }

  static Map<String, String> _cabecalhos({bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// Faz o pedido e transforma qualquer falha numa ApiException com mensagem clara.
  static Future<dynamic> _pedido(
    Future<http.Response> Function() fazer, {
    Set<int> sucesso = const {200},
    Duration? limite,
    bool protegido = true,
  }) async {
    late final http.Response res;
    try {
      res = await fazer().timeout(limite ?? _timeout);
    } on TimeoutException {
      throw ApiException(
          tr('O servidor demorou demasiado a responder. Confirma que está ligado e tenta novamente.'),
          semLigacao: true);
    } on SocketException {
      throw ApiException(tr(_semLigacao), semLigacao: true);
    } on http.ClientException {
      throw ApiException(tr(_semLigacao), semLigacao: true);
    }

    dynamic corpo;
    try {
      corpo = res.body.isEmpty ? null : jsonDecode(res.body);
    } catch (_) {
      corpo = null;
    }

    if (sucesso.contains(res.statusCode)) return corpo;

    final mensagem = corpo is Map && corpo['erro'] is String
        ? tr(corpo['erro'] as String) // mensagens do servidor também são traduzidas
        : tr('Erro inesperado do servidor ({0}).', [res.statusCode]);
    final campos = <String, String>{};
    if (corpo is Map && corpo['campos'] is Map) {
      (corpo['campos'] as Map).forEach((k, v) => campos['$k'] = tr('$v'));
    }
    if (res.statusCode == 401 && protegido && token != null) {
      onSessaoExpirada?.call();
    }
    throw ApiException(mensagem,
        status: res.statusCode,
        campos: campos,
        dados: corpo is Map ? Map<String, dynamic>.from(corpo) : const {});
  }

  // ---------- Autenticação ----------

  static Future<dynamic> _postAuth(String rota, Map<String, dynamic> corpo, {Set<int> sucesso = const {200}}) {
    return _pedido(
      () => http.post(
        Uri.parse('$baseUrl/api/auth/$rota'),
        headers: _cabecalhos(),
        body: jsonEncode(corpo),
      ),
      sucesso: sucesso,
      protegido: false,
    );
  }

  static Map<String, dynamic> _mapa(dynamic corpo) => Map<String, dynamic>.from(corpo as Map);

  /// 1.º fator: email + palavra-passe. O servidor envia um código por email.
  static Future<PedidoCodigo> login(String email, String password, {bool manterSessao = true}) async =>
      PedidoCodigo.fromJson(_mapa(await _postAuth(
          'login', {'email': email, 'password': password, 'manterSessao': manterSessao})));

  /// 2.º fator: código recebido por email -> sessão criada no servidor.
  static Future<SessaoApi> confirmarLogin(String desafio, String codigo) async =>
      SessaoApi.fromJson(_mapa(await _postAuth(
          'login/2fa', {'desafio': desafio, 'codigo': codigo, 'dispositivo': dispositivo})));

  /// Registo: cria a conta por confirmar e envia o código por email.
  static Future<PedidoCodigo> registar(String nome, String email, String password) async =>
      PedidoCodigo.fromJson(_mapa(await _postAuth(
          'registar', {'nome': nome, 'email': email, 'password': password},
          sucesso: {201})));

  /// Confirma o email do registo -> sessão criada no servidor.
  static Future<SessaoApi> verificarEmail(String email, String codigo, {bool manterSessao = true}) async =>
      SessaoApi.fromJson(_mapa(await _postAuth('verificar-email', {
        'email': email,
        'codigo': codigo,
        'manterSessao': manterSessao,
        'dispositivo': dispositivo,
      })));

  /// Pede outro código. tipo: 'registo', 'login' (com desafio) ou 'reset'.
  static Future<PedidoCodigo> reenviarCodigo({required String tipo, String? email, String? desafio}) async {
    final corpo = await _postAuth('reenviar-codigo', {
      'tipo': tipo,
      if (email != null) 'email': email,
      if (desafio != null) 'desafio': desafio,
    });
    return PedidoCodigo.fromJson(_mapa(corpo), email: email ?? '');
  }

  /// Esqueci-me da palavra-passe: envia código por email.
  static Future<PedidoCodigo> recuperarPassword(String email) async =>
      PedidoCodigo.fromJson(_mapa(await _postAuth('recuperar', {'email': email})), email: email);

  /// Nova palavra-passe com o código recebido (também desbloqueia a conta).
  static Future<String> redefinirPassword(String email, String codigo, String password) async =>
      _mapa(await _postAuth('redefinir', {'email': email, 'codigo': codigo, 'password': password}))['mensagem']
          .toString();

  // ---------- Sessões no servidor ----------

  /// Confirma que a sessão continua ativa no servidor (401 = terminou).
  static Future<void> confirmarSessao() async {
    await _pedido(() => http.get(Uri.parse('$baseUrl/api/auth/eu'), headers: _cabecalhos()));
  }

  /// Lista os dispositivos com sessão iniciada.
  static Future<List<SessaoAtiva>> listarSessoes() async {
    final corpo = await _pedido(
        () => http.get(Uri.parse('$baseUrl/api/auth/sessoes'), headers: _cabecalhos()));
    return (corpo as List<dynamic>)
        .map((s) => SessaoAtiva.fromJson(Map<String, dynamic>.from(s as Map)))
        .toList();
  }

  /// Termina esta sessão (ou todas) no servidor. Não dispara o aviso de sessão expirada.
  static Future<void> terminarSessao({bool todas = false}) async {
    await _pedido(
      () => http.post(Uri.parse('$baseUrl/api/auth/${todas ? 'sair-todos' : 'sair'}'),
          headers: _cabecalhos()),
      protegido: false,
    );
  }

  /// Elimina a conta e todos os dados no servidor (RGPD). Pede a palavra-passe.
  static Future<void> eliminarConta(String password) async {
    await _pedido(
      () => http.delete(Uri.parse('$baseUrl/api/auth/conta'),
          headers: _cabecalhos(), body: jsonEncode({'password': password})),
      protegido: false,
    );
  }

  // ---------- Moradas ----------

  /// GET /api/moradas -> moradas do utilizador autenticado
  static Future<List<Address>> getAddresses() async {
    final corpo = await _pedido(
      () => http.get(Uri.parse('$baseUrl/api/moradas'), headers: _cabecalhos()),
    );
    return (corpo as List<dynamic>)
        .map((item) => Address.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  /// GET /api/moradas/:codigo -> consultar morada partilhada
  static Future<Address> getAddressByCode(String codigo) async {
    final corpo = await _pedido(
      () => http.get(
        Uri.parse('$baseUrl/api/moradas/${Uri.encodeComponent(codigo)}'),
        headers: _cabecalhos(),
      ),
    );
    return Address.fromJson(Map<String, dynamic>.from(corpo as Map));
  }

  /// PUT /api/moradas/:id -> editar nome, referências e (opcional) localização
  static Future<Address> updateAddress(
    String id, {
    required String nome,
    required String referencias,
    double? latitude,
    double? longitude,
    bool mudarGrupo = false,
    int? grupo,
  }) async {
    final corpo = await _pedido(
      () => http.put(
        Uri.parse('$baseUrl/api/moradas/$id'),
        headers: _cabecalhos(),
        body: jsonEncode({
          'nome': nome,
          'referencias': referencias,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
          if (mudarGrupo) 'grupo': grupo,
        }),
      ),
    );
    return Address.fromJson(Map<String, dynamic>.from(corpo as Map));
  }

  /// DELETE /api/moradas/:id -> eliminar a morada
  static Future<void> deleteAddress(String id) async {
    await _pedido(() => http.delete(Uri.parse('$baseUrl/api/moradas/$id'), headers: _cabecalhos()));
  }

  /// POST /api/moradas (multipart) com as fotografias e as suas categorias
  static Future<Address> createAddress({
    required String nome,
    required String referencias,
    required double latitude,
    required double longitude,
    required List<FotoNova> fotos,
    int? grupo,
  }) async {
    final pedido = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/moradas'))
      ..headers.addAll(_cabecalhos(json: false))
      ..fields['nome'] = nome
      ..fields['referencias'] = referencias
      ..fields['latitude'] = latitude.toString()
      ..fields['longitude'] = longitude.toString()
      ..fields['categorias'] =
          jsonEncode(fotos.map((f) => f.categoria?.valor).toList());
    if (grupo != null) pedido.fields['grupo'] = '$grupo';

    try {
      for (final foto in fotos) {
        pedido.files.add(await http.MultipartFile.fromPath('fotos', foto.caminho));
      }
    } catch (_) {
      throw ApiException(tr('Não foi possível ler uma das fotografias. Remove-a e escolhe outra.'));
    }

    final corpo = await _pedido(
      () async => http.Response.fromStream(await pedido.send()),
      sucesso: {201},
      limite: _timeoutUpload,
    );
    return Address.fromJson(Map<String, dynamic>.from(corpo as Map));
  }

  static Address _morada(dynamic corpo) => Address.fromJson(Map<String, dynamic>.from(corpo as Map));

  /// POST /api/moradas/guardar -> guardar na minha lista a morada de outra pessoa (pelo código)
  static Future<Address> guardarMorada(String codigo, {int? grupo}) async => _morada(await _pedido(
        () => http.post(Uri.parse('$baseUrl/api/moradas/guardar'),
            headers: _cabecalhos(), body: jsonEncode({'codigo': codigo, 'grupo': grupo})),
        sucesso: {201},
      ));

  /// PATCH /api/moradas/:id/guardada -> mudar de grupo e/ou marcar como favorita
  static Future<Address> organizarMorada(String id, {bool mudarGrupo = false, int? grupo, bool? favorita}) async =>
      _morada(await _pedido(() => http.patch(Uri.parse('$baseUrl/api/moradas/$id/guardada'),
          headers: _cabecalhos(),
          body: jsonEncode({if (mudarGrupo) 'grupo': grupo, if (favorita != null) 'favorita': favorita}))));

  /// DELETE /api/moradas/:id/guardada -> tirar da minha lista (moradas de outras pessoas)
  static Future<void> retirarMorada(String id) async {
    await _pedido(() => http.delete(Uri.parse('$baseUrl/api/moradas/$id/guardada'), headers: _cabecalhos()));
  }

  // ---------- Grupos ----------

  static Future<List<Grupo>> getGrupos() async {
    final corpo = await _pedido(() => http.get(Uri.parse('$baseUrl/api/grupos'), headers: _cabecalhos()));
    return (corpo as List<dynamic>).map((g) => Grupo.fromJson(Map<String, dynamic>.from(g as Map))).toList();
  }

  static Future<Grupo> criarGrupo({required String nome, required String icone, required String cor, int? pai}) async =>
      Grupo.fromJson(_mapa(await _pedido(
        () => http.post(Uri.parse('$baseUrl/api/grupos'),
            headers: _cabecalhos(), body: jsonEncode({'nome': nome, 'icone': icone, 'cor': cor, 'pai': pai})),
        sucesso: {201},
      )));

  static Future<Grupo> editarGrupo(int id, {required String nome, required String icone, required String cor, int? pai}) async =>
      Grupo.fromJson(_mapa(await _pedido(() => http.put(Uri.parse('$baseUrl/api/grupos/$id'),
          headers: _cabecalhos(), body: jsonEncode({'nome': nome, 'icone': icone, 'cor': cor, 'pai': pai})))));

  static Future<void> eliminarGrupo(int id) async {
    await _pedido(() => http.delete(Uri.parse('$baseUrl/api/grupos/$id'), headers: _cabecalhos()));
  }

  // ---------- Partilhas temporárias ----------

  static Future<Partilha> criarPartilha(String moradaId, DuracaoPartilha duracao) async =>
      Partilha.fromJson(_mapa(await _pedido(
        () => http.post(Uri.parse('$baseUrl/api/moradas/$moradaId/partilhas'),
            headers: _cabecalhos(), body: jsonEncode({'duracao': duracao.valor})),
        sucesso: {201},
      )));

  static Future<List<Partilha>> getPartilhas(String moradaId) async {
    final corpo = await _pedido(
        () => http.get(Uri.parse('$baseUrl/api/moradas/$moradaId/partilhas'), headers: _cabecalhos()));
    return (corpo as List<dynamic>).map((p) => Partilha.fromJson(Map<String, dynamic>.from(p as Map))).toList();
  }

  static Future<void> revogarPartilha(String moradaId, int partilhaId) async {
    await _pedido(() => http.post(Uri.parse('$baseUrl/api/moradas/$moradaId/partilhas/$partilhaId/revogar'),
        headers: _cabecalhos()));
  }
}

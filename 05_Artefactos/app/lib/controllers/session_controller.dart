import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/armazenamento_moradas.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import 'address_controller.dart';
import 'grupo_controller.dart';
import '../i18n/traducoes.dart';

/// Navigator principal da app (usado para voltar ao início quando a sessão muda).
final GlobalKey<NavigatorState> navegadorPrincipal = GlobalKey<NavigatorState>();

/// Sessão do utilizador. A sessão vive no servidor (tabela user_session);
/// a app guarda só o token e confirma-o com o servidor ao abrir.
class SessionController extends ChangeNotifier {
  SessionController._();
  static final SessionController instance = SessionController._();

  int? id;
  String? name;
  String? email;
  String? token;

  /// true = "Manter sessão iniciada" (token guardado no telemóvel; 30 dias no servidor).
  bool persistente = true;

  /// Mensagem a mostrar no ecrã de login (ex.: sessão expirada).
  String? avisoSaida;

  bool _aSair = false;

  bool get isLoggedIn => token != null;

  /// Lê a sessão guardada no telemóvel.
  Future<void> carregar() async {
    ApiService.onSessaoExpirada =
        () => sair(aviso: tr('A tua sessão terminou no servidor. Inicia sessão novamente.'));
    try {
      final p = await SharedPreferences.getInstance();
      token = p.getString('token');
      name = p.getString('nome');
      email = p.getString('email');
      id = p.getInt('id');
    } catch (_) {
      token = null;
    }
    ApiService.token = token;
  }

  /// Ao abrir a app: confirma com o servidor que a sessão continua ativa.
  /// Sem rede, mantém a sessão (a app continua utilizável).
  Future<void> validarNoServidor() async {
    if (token == null) return;
    try {
      await ApiService.confirmarSessao();
    } catch (_) {
      // 401 -> onSessaoExpirada já trata; outros erros (sem rede) ignoram-se aqui.
    }
  }

  /// Palavra-passe certa -> devolve o pedido do código (2.º fator).
  Future<PedidoCodigo> entrar(String email, String password, {bool manterSessao = true}) =>
      ApiService.login(email, password, manterSessao: manterSessao);

  /// Código do 2.º fator certo -> sessão criada no servidor.
  Future<void> confirmar2fa(String desafio, String codigo) async =>
      _guardar(await ApiService.confirmarLogin(desafio, codigo));

  /// Cria a conta (por confirmar) -> devolve o pedido do código de confirmação.
  Future<PedidoCodigo> registar(String nome, String email, String password) =>
      ApiService.registar(nome, email, password);

  /// Código de confirmação do email certo -> sessão criada no servidor.
  Future<void> verificarEmail(String email, String codigo, {bool manterSessao = true}) async =>
      _guardar(await ApiService.verificarEmail(email, codigo, manterSessao: manterSessao));

  Future<void> _guardar(SessaoApi s) async {
    token = s.token;
    id = s.id;
    name = s.nome;
    email = s.email;
    persistente = s.persistente;
    avisoSaida = null;
    ApiService.token = token;
    // Fecha os ecrãs de login/código para mostrar a app.
    navegadorPrincipal.currentState?.popUntil((rota) => rota.isFirst);
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      if (s.persistente) {
        await p.setString('token', s.token);
        await p.setString('nome', s.nome);
        await p.setString('email', s.email);
        await p.setInt('id', s.id);
      } else {
        await _apagarGuardado(p);
      }
    } catch (_) {}
  }

  /// Termina a sessão. Se foi o utilizador a pedir, termina-a também no servidor
  /// (ou em todos os dispositivos, com [todas]).
  Future<void> sair({String? aviso, bool todas = false}) async {
    if (token == null || _aSair) return;
    _aSair = true;
    try {
      if (aviso == null) {
        try {
          await ApiService.terminarSessao(todas: todas);
        } catch (_) {
          // Sem rede: a sessão expira sozinha no servidor.
        }
      }
      token = null;
      id = null;
      name = null;
      email = null;
      avisoSaida = aviso;
      ApiService.token = null;
      AddressStore.instance.replaceAll(const <Address>[]);
      GrupoController.instance.limpar();
      AddressController.instance.limparOffline();
      navegadorPrincipal.currentState?.popUntil((rota) => rota.isFirst);
      notifyListeners();
      try {
        await _apagarGuardado(await SharedPreferences.getInstance());
      } catch (_) {}
    } finally {
      _aSair = false;
    }
  }

  Future<void> _apagarGuardado(SharedPreferences p) async {
    await p.remove('token');
    await p.remove('nome');
    await p.remove('email');
    await p.remove('id');
  }
}

import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

/// Deep links do NaBanda.
///
/// Um link como `nabanda://morada/NAB-XXXX` (ou `nabanda://morada/NBP-XXXX`, de uma partilha)
/// abre a app diretamente nessa morada. O Android e o iOS sabem que o esquema "nabanda://"
/// pertence a esta app porque está registado no AndroidManifest.xml e no Info.plist.
///
/// Como o WhatsApp/SMS só deixam clicar em links http(s), o que se partilha é
/// `http://<servidor>/abrir/NAB-XXXX`: essa página do servidor é que reencaminha para nabanda://.
///
/// O link fica "pendente" até haver sessão iniciada; quem o abre é o AppShell
/// (assim funciona mesmo que a app estivesse fechada ou sem sessão).
class LigacoesApp extends ChangeNotifier {
  LigacoesApp._();
  static final LigacoesApp instance = LigacoesApp._();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _subscricao;

  String? _pendente;
  String? _ultimo;
  DateTime? _ultimoEm;

  /// Tira o código (NAB-... ou NBP-...) de um link ou texto.
  static String? codigoDoLink(String texto) {
    final m = RegExp(r'((?:NAB|NBP)-[A-Za-z0-9-]+)', caseSensitive: false).firstMatch(texto);
    return m?.group(1)?.toUpperCase();
  }

  /// Começa a ouvir links (chamado uma vez no main).
  Future<void> iniciar() async {
    _subscricao ??= _appLinks.uriLinkStream.listen(_receber, onError: (_) {});
    try {
      // App aberta "a frio" por um link
      final inicial = await _appLinks.getInitialLink();
      if (inicial != null) _receber(inicial);
    } catch (_) {}
  }

  void _receber(Uri uri) {
    final codigo = codigoDoLink(uri.toString());
    if (codigo == null) return;
    // O mesmo link pode chegar duas vezes (link inicial + stream): ignora repetidos.
    final agora = DateTime.now();
    if (codigo == _ultimo && _ultimoEm != null && agora.difference(_ultimoEm!) < const Duration(seconds: 3)) return;
    _ultimo = codigo;
    _ultimoEm = agora;
    _pendente = codigo;
    notifyListeners();
  }

  /// Devolve o código à espera de ser aberto (e limpa-o).
  String? tirarPendente() {
    final c = _pendente;
    _pendente = null;
    return c;
  }
}

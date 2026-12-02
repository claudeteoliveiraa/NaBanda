import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/traducoes.dart';
import 'tema_controller.dart';

/// Idioma escolhido pelo utilizador.
enum ModoIdioma {
  sistema('Automático'),
  pt('Português'),
  en('English');

  final String nome;
  const ModoIdioma(this.nome);
}

/// Guarda a escolha do idioma (Português / English / automático pelo telemóvel)
/// e redesenha a app com os textos certos.
class ControladorIdioma extends ChangeNotifier with WidgetsBindingObserver {
  ControladorIdioma._();
  static final ControladorIdioma instance = ControladorIdioma._();

  static const _chave = 'nabanda_idioma';
  ModoIdioma modo = ModoIdioma.sistema;

  // Telemóvel em português (de Portugal, Angola, Brasil...) -> pt; qualquer outro -> en
  String get _idiomaSistema =>
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'pt' ? 'pt' : 'en';

  String _calcular() => switch (modo) {
        ModoIdioma.sistema => _idiomaSistema,
        ModoIdioma.pt => 'pt',
        ModoIdioma.en => 'en',
      };

  /// Chamar uma vez no arranque (antes do runApp).
  Future<void> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardado = prefs.getString(_chave);
      modo = ModoIdioma.values.firstWhere((m) => m.name == guardado, orElse: () => ModoIdioma.sistema);
    } catch (_) {
      modo = ModoIdioma.sistema;
    }
    Traducoes.idioma = _calcular();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> mudar(ModoIdioma novo) async {
    modo = novo;
    _aplicar();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_chave, novo.name);
    } catch (_) {}
  }

  void _aplicar() {
    final novo = _calcular();
    final mudou = novo != Traducoes.idioma;
    Traducoes.idioma = novo;
    notifyListeners();
    if (mudou) ControladorTema.redesenharTudo();
  }

  /// O idioma do telemóvel mudou.
  @override
  void didChangeLocales(List<Locale>? locales) {
    if (modo == ModoIdioma.sistema) _aplicar();
  }
}

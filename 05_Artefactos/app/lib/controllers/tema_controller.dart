import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tema/nabanda_tema.dart';

/// Modo de cores escolhido pelo utilizador.
enum ModoTema {
  sistema('Automático', Icons.brightness_auto_rounded),
  claro('Claro', Icons.light_mode_rounded),
  escuro('Escuro', Icons.dark_mode_rounded);

  final String nome;
  final IconData icone;
  const ModoTema(this.nome, this.icone);
}

/// Guarda a escolha claro / escuro / automático (no telemóvel) e aplica-a à app toda.
///
/// Como as cores estão em [NB] (ex.: NB.fundo, NB.cartao), ao mudar de modo trocamos [NB.escuro]
/// e pedimos a todos os ecrãs que se redesenhem — assim não se perde onde o utilizador estava.
class ControladorTema extends ChangeNotifier with WidgetsBindingObserver {
  ControladorTema._();
  static final ControladorTema instance = ControladorTema._();

  static const _chave = 'nabanda_modo_tema';
  ModoTema modo = ModoTema.sistema;

  bool get escuro => NB.escuro;

  bool get _sistemaEscuro =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;

  /// Chamar uma vez no arranque (antes do runApp).
  Future<void> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardado = prefs.getString(_chave);
      modo = ModoTema.values.firstWhere((m) => m.name == guardado, orElse: () => ModoTema.sistema);
    } catch (_) {
      modo = ModoTema.sistema;
    }
    NB.escuro = _calcularEscuro();
    WidgetsBinding.instance.addObserver(this);
  }

  bool _calcularEscuro() => switch (modo) {
        ModoTema.sistema => _sistemaEscuro,
        ModoTema.claro => false,
        ModoTema.escuro => true,
      };

  Future<void> mudar(ModoTema novo) async {
    modo = novo;
    _aplicar();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_chave, novo.name);
    } catch (_) {
      // se não der para guardar, fica só até fechar a app
    }
  }

  /// Botão rápido: troca entre claro e escuro.
  Future<void> alternar() => mudar(NB.escuro ? ModoTema.claro : ModoTema.escuro);

  void _aplicar() {
    final novo = _calcularEscuro();
    final mudou = novo != NB.escuro;
    NB.escuro = novo;
    notifyListeners(); // o MaterialApp volta a construir o tema
    if (mudou) redesenharTudo();
  }

  /// O telemóvel mudou de claro para escuro (ou o contrário).
  @override
  void didChangePlatformBrightness() {
    if (modo == ModoTema.sistema) _aplicar();
  }

  /// Marca todos os widgets para se redesenharem com as cores novas.
  static void redesenharTudo() {
    void marcar(Element e) {
      e.markNeedsBuild();
      e.visitChildren(marcar);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(marcar);
  }
}

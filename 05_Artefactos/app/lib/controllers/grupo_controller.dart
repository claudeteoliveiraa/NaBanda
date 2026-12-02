import 'package:flutter/foundation.dart';

import '../models/grupo.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../services/armazenamento_local.dart';
import 'session_controller.dart';
import '../i18n/traducoes.dart';

/// Guarda os grupos do utilizador (Casa, Família, Amigos, Trabalho...) e avisa os ecrãs
/// quando mudam.
class GrupoController extends ChangeNotifier {
  GrupoController._();
  static final GrupoController instance = GrupoController._();

  List<Grupo> _grupos = [];
  bool carregado = false;

  List<Grupo> get grupos => List.unmodifiable(_grupos);

  /// Grupos principais, pela ordem do utilizador.
  List<Grupo> get principais => _grupos.where((g) => g.principal).toList();

  List<Grupo> subgrupos(int paiId) => _grupos.where((g) => g.pai == paiId).toList();

  /// Lista "em árvore": cada principal seguido dos seus subgrupos.
  List<Grupo> get emArvore => [
        for (final p in principais) ...[p, ...subgrupos(p.id)],
        // subgrupos cujo pai desapareceu (não deve acontecer, mas não se perdem)
        ..._grupos.where((g) => !g.principal && !_grupos.any((x) => x.id == g.pai)),
      ];

  Grupo? porId(int? id) {
    if (id == null) return null;
    for (final g in _grupos) {
      if (g.id == id) return g;
    }
    return null;
  }

  /// "Família › Avós"
  String caminho(int? id) {
    final g = porId(id);
    if (g == null) return tr('Sem grupo');
    final pai = porId(g.pai);
    return pai == null ? g.nomeMostrado : '${pai.nomeMostrado} › ${g.nomeMostrado}';
  }

  /// Moradas de um grupo principal: as do próprio grupo e as dos seus subgrupos.
  bool pertence(Address a, Grupo g) {
    if (a.grupoId == g.id) return true;
    return porId(a.grupoId)?.pai == g.id;
  }

  /// Do servidor se houver rede; senão, a cópia guardada no telemóvel.
  Future<void> carregar() async {
    final conta = SessionController.instance.email ?? 'anonimo';
    try {
      _grupos = await ApiService.getGrupos();
      ArmazenamentoLocal.guardarGrupos(conta, _grupos).ignore();
    } on ApiException catch (e) {
      if (!e.semLigacao) rethrow;
      final guardados = await ArmazenamentoLocal.lerGrupos(conta);
      if (guardados == null) rethrow;
      _grupos = guardados;
    }
    carregado = true;
    notifyListeners();
  }

  Future<void> carregarSeFaltar() async {
    if (!carregado) await carregar();
  }

  Future<Grupo> criar({required String nome, required String icone, required String cor, int? pai}) async {
    final g = await ApiService.criarGrupo(nome: nome, icone: icone, cor: cor, pai: pai);
    await carregar();
    return g;
  }

  Future<Grupo> editar(Grupo g, {required String nome, required String icone, required String cor, int? pai}) async {
    final novo = await ApiService.editarGrupo(g.id, nome: nome, icone: icone, cor: cor, pai: pai);
    await carregar();
    return novo;
  }

  Future<void> eliminar(Grupo g) async {
    await ApiService.eliminarGrupo(g.id);
    await carregar();
  }

  /// Ao terminar a sessão.
  void limpar() {
    _grupos = [];
    carregado = false;
    notifyListeners();
  }
}

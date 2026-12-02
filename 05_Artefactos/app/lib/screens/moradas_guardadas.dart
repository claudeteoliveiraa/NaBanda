import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/address_controller.dart';
import '../controllers/grupo_controller.dart';
import '../models/grupo.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../widgets/grupos_ui.dart';
import 'detalhes_morada.dart';
import 'editar_morada.dart';
import 'gerir_grupos.dart';
import 'partilhar_morada.dart';
import '../widgets/foto_rede.dart';
import '../i18n/traducoes.dart';

/// Filtro do topo: todas, favoritas, sem grupo ou um grupo concreto.
sealed class Filtro {
  const Filtro();
}

class FiltroTodas extends Filtro {
  const FiltroTodas();
}

class FiltroFavoritas extends Filtro {
  const FiltroFavoritas();
}

class FiltroSemGrupo extends Filtro {
  const FiltroSemGrupo();
}

class FiltroGrupo extends Filtro {
  final int id;
  const FiltroGrupo(this.id);
}

/// "As minhas moradas" organizadas por grupos (Casa, Família › Avós, Amigos, Trabalho...).
class SavedAddressesScreen extends StatefulWidget {
  final VoidCallback onCreate;
  final VoidCallback? onBack;

  const SavedAddressesScreen({super.key, required this.onCreate, this.onBack});

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  final ac = AddressController.instance;
  final gc = GrupoController.instance;
  final pesquisaCtrl = TextEditingController();
  String pesquisa = '';
  Filtro filtro = const FiltroTodas();
  int? subFiltro; // subgrupo escolhido dentro de um grupo principal
  bool aCarregar = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    gc.addListener(_mudou);
    WidgetsBinding.instance.addPostFrameCallback((_) => carregar());
  }

  void _mudou() {
    if (!mounted) return;
    // Se o grupo escolhido foi eliminado, volta a "Todas"
    final f = filtro;
    if (f is FiltroGrupo && gc.porId(f.id) == null) {
      filtro = const FiltroTodas();
      subFiltro = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    gc.removeListener(_mudou);
    pesquisaCtrl.dispose();
    super.dispose();
  }

  Future<void> carregar() async {
    setState(() {
      aCarregar = true;
      erro = null;
    });
    try {
      await Future.wait([ac.loadFromApi(), gc.carregar()]);
    } catch (e) {
      erro = mensagemDeErro(e);
      final sessaoTerminada = e is ApiException && e.status == 401;
      if (mounted && !sessaoTerminada) {
        mostrarErro(context, e,
            titulo: tr('Não foi possível carregar as moradas'), acao: tr('Tentar novamente'), aoCarregarAcao: carregar);
      }
    }
    if (mounted) setState(() => aCarregar = false);
  }

  // ---------- Ações ----------

  Future<void> _ir(Widget ecra) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ecra));
    if (mounted) setState(() {});
  }

  Future<void> mover(Address a) async {
    final escolha = await escolherGrupo(context, atual: a.grupoId);
    if (escolha == null || escolha.id == a.grupoId) return;
    try {
      await ac.mudarGrupo(a, escolha.id);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('"{0}" está agora em {1}.', [a.name, gc.caminho(escolha.id)]))));
    } catch (e) {
      if (mounted && !(e is ApiException && e.status == 401)) await mostrarErro(context, e, titulo: tr('Não foi possível mover'));
    }
  }

  Future<void> estrela(Address a) async {
    HapticFeedback.lightImpact();
    try {
      await ac.alternarFavorita(a);
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted && !(e is ApiException && e.status == 401)) await mostrarErro(context, e);
    }
  }

  Future<void> eliminar(Address a) async {
    final minha = a.minha;
    final ok = await perguntar(context,
        titulo: minha ? tr('Eliminar "{0}"?', [a.name]) : tr('Retirar "{0}" da tua lista?', [a.name]),
        mensagem: minha
            ? tr('A morada, as fotografias e os links de partilha deixam de existir. Não é possível desfazer.')
            : tr('A morada continua a existir para {0}; só deixa de aparecer na tua lista.', [a.ownerName ?? tr('quem a criou')]),
        sim: minha ? tr('Eliminar') : tr('Retirar'));
    if (!ok || !mounted) return;
    try {
      if (minha) {
        await ac.eliminar(a);
      } else {
        await ac.retirar(a);
      }
      gc.carregar().ignore();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(minha ? tr('"{0}" foi eliminada.', [a.name]) : tr('"{0}" saiu da tua lista.', [a.name]))));
    } catch (e) {
      if (mounted && !(e is ApiException && e.status == 401)) await mostrarErro(context, e, titulo: tr('Não foi possível concluir'));
    }
  }

  Future<void> adicionarPorCodigo() async {
    final f = filtro;
    final guardada = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: NB.cartao,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => AdicionarPorCodigo(grupoInicial: f is FiltroGrupo ? (subFiltro ?? f.id) : null),
    );
    if (guardada != null && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('"{0}" guardada em {1}.', [guardada.name, gc.caminho(guardada.grupoId)]))));
    }
  }

  void escolher(Filtro f) => setState(() {
        filtro = f;
        subFiltro = null;
      });

  // ---------- Dados ----------

  List<Address> get pesquisadas => ac.search(pesquisa);

  int contar(Grupo g) => ac.addresses.where((a) => gc.pertence(a, g)).length;

  List<Address> filtrar(List<Address> lista) {
    final f = filtro;
    final List<Address> r;
    switch (f) {
      case FiltroTodas():
        r = lista;
      case FiltroFavoritas():
        r = lista.where((a) => a.favorita).toList();
      case FiltroSemGrupo():
        r = lista.where((a) => gc.porId(a.grupoId) == null).toList();
      case FiltroGrupo(:final id):
        final g = gc.porId(id);
        r = subFiltro != null
            ? lista.where((a) => a.grupoId == subFiltro).toList()
            : (g == null ? <Address>[] : lista.where((a) => gc.pertence(a, g)).toList());
    }
    // favoritas primeiro
    return [...r.where((a) => a.favorita), ...r.where((a) => !a.favorita)];
  }

  // ---------- Interface ----------

  Widget _cabecalho() {
    final total = ac.addresses.length;
    final deOutros = ac.addresses.where((a) => !a.minha).length;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: SizedBox(
        height: 236 + MediaQuery.paddingOf(context).top,
        child: FundoMarca(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (widget.onBack != null)
                    IconButton(tooltip: tr('Voltar'), color: NB.branco, icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
                  const Spacer(),
                  _BotaoVidro(icone: Icons.person_add_alt_1_outlined, dica: tr('Adicionar por código'), onTap: adicionarPorCodigo),
                  const SizedBox(width: 8),
                  _BotaoVidro(icone: Icons.add, dica: tr('Nova morada'), onTap: widget.onCreate),
                ]),
                const Spacer(),
                Text(tr('As minhas moradas'), style: NB.corpoPequeno(cor: Colors.white70, peso: FontWeight.w500)),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: total.toDouble()),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) =>
                        Text('${v.round()}', style: NB.display(cor: NB.branco).copyWith(fontSize: 44, height: 1.05)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        deOutros == 0 ? tr('moradas') : tr('moradas · {0} de outras pessoas', [deOutros]),
                        style: NB.corpoPequeno(cor: Colors.white70),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Vidro(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  raio: 18,
                  child: TextField(
                    controller: pesquisaCtrl,
                    style: NB.corpo(cor: NB.branco),
                    cursorColor: NB.branco,
                    decoration: InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      icon: const Icon(Icons.search, color: Colors.white70),
                      hintText: tr('Pesquisar por nome, código ou referência'),
                      hintStyle: NB.corpoPequeno(cor: Colors.white60),
                      suffixIcon: pesquisa.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, color: Colors.white70),
                              onPressed: () => setState(() {
                                pesquisaCtrl.clear();
                                pesquisa = '';
                              }),
                            ),
                    ),
                    onChanged: (v) => setState(() => pesquisa = v),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// Fila de "cofres" (um por grupo principal), como os cofres das apps de banco.
  Widget _cofres() {
    final f = filtro;
    final semGrupo = ac.addresses.where((a) => gc.porId(a.grupoId) == null).length;
    final favoritas = ac.addresses.where((a) => a.favorita).length;
    final itens = <Widget>[
      _Cofre(
        titulo: tr('Todas'),
        total: ac.addresses.length,
        icone: Icons.apps_rounded,
        degrade: NB.degradeCartao,
        selecionado: f is FiltroTodas,
        onTap: () => escolher(const FiltroTodas()),
      ),
      if (favoritas > 0)
        _Cofre(
          titulo: tr('Favoritas'),
          total: favoritas,
          icone: Icons.star_rounded,
          degrade: degradeDaCor('dourado'),
          selecionado: f is FiltroFavoritas,
          onTap: () => escolher(const FiltroFavoritas()),
        ),
      for (final g in gc.principais)
        _Cofre(
          titulo: g.nomeMostrado,
          total: contar(g),
          icone: g.iconeDados,
          degrade: g.degrade,
          subtitulo: gc.subgrupos(g.id).isEmpty ? null : tr('{0} subgrupo(s)', [gc.subgrupos(g.id).length]),
          selecionado: f is FiltroGrupo && f.id == g.id,
          onTap: () => escolher(FiltroGrupo(g.id)),
          onLongPress: () => mostrarEditorGrupo(context, grupo: g),
        ),
      if (semGrupo > 0)
        _Cofre(
          titulo: tr('Sem grupo'),
          total: semGrupo,
          icone: Icons.inbox_rounded,
          degrade: const LinearGradient(colors: [Color(0xFF9A96A6), Color(0xFF5F5B6B)]),
          selecionado: f is FiltroSemGrupo,
          onTap: () => escolher(const FiltroSemGrupo()),
        ),
      _CofreNovo(onTap: () => mostrarEditorGrupo(context)),
    ];
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: itens.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => Aparecer(ordem: i, deslize: 14, child: itens[i]),
      ),
    );
  }

  Widget _subgrupos() {
    final f = filtro;
    if (f is! FiltroGrupo) return const SizedBox.shrink();
    final g = gc.porId(f.id);
    if (g == null) return const SizedBox.shrink();
    final subs = gc.subgrupos(f.id);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 40,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(tr('Tudo em {0}', [g.nomeMostrado])),
              selected: subFiltro == null,
              onSelected: (_) => setState(() => subFiltro = null),
            ),
          ),
          for (final s in subs)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(s.iconeDados, size: 16, color: s.corDados),
                label: Text(s.nomeMostrado),
                selected: subFiltro == s.id,
                onSelected: (_) => setState(() => subFiltro = s.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 16, color: NB.vermelho),
            label: Text(tr('Subgrupo')),
            onPressed: () => mostrarEditorGrupo(context, paiInicial: g.id),
          ),
        ]),
      ),
    );
  }

  Widget _cartao(Address a, int ordem) => Aparecer(
        ordem: ordem,
        child: _CartaoMorada(
          address: a,
          onTap: () => _ir(AddressDetailScreen(address: a)),
          onEstrela: () => estrela(a),
          onMover: () => mover(a),
          onPartilhar: a.minha ? () => _ir(PartilharMoradaScreen(address: a)) : null,
          onEditar: a.minha ? () => _ir(EditarMoradaScreen(address: a)) : null,
          onEliminar: () => eliminar(a),
        ),
      );

  /// Com o filtro "Todas" e sem pesquisa: secções por grupo (a hierarquia completa).
  List<Widget> _porSeccoes(List<Address> lista) {
    final out = <Widget>[];
    var ordem = 0;
    final favs = lista.where((a) => a.favorita).toList();
    if (favs.isNotEmpty) {
      out.add(_TituloSeccao(titulo: tr('Favoritas'), total: favs.length, icone: Icons.star_rounded, cor: const Color(0xFFE8A317)));
      out.addAll(favs.map((a) => _cartao(a, ordem++)));
    }
    final resto = lista.where((a) => !a.favorita).toList();
    for (final g in gc.principais) {
      final doGrupo = resto.where((a) => a.grupoId == g.id).toList();
      final subs = gc.subgrupos(g.id).where((s) => resto.any((a) => a.grupoId == s.id)).toList();
      if (doGrupo.isEmpty && subs.isEmpty) continue;
      out.add(_TituloSeccao(
        grupo: g,
        titulo: g.nomeMostrado,
        total: resto.where((a) => gc.pertence(a, g)).length,
        onTap: () => escolher(FiltroGrupo(g.id)),
      ));
      out.addAll(doGrupo.map((a) => _cartao(a, ordem++)));
      for (final s in subs) {
        final daSub = resto.where((a) => a.grupoId == s.id).toList();
        out.add(_TituloSeccao(grupo: s, titulo: s.nomeMostrado, total: daSub.length, sub: true));
        out.addAll(daSub.map((a) => Padding(padding: const EdgeInsets.only(left: 14), child: _cartao(a, ordem++))));
      }
    }
    final semGrupo = resto.where((a) => gc.porId(a.grupoId) == null).toList();
    if (semGrupo.isNotEmpty) {
      out.add(_TituloSeccao(titulo: tr('Sem grupo'), total: semGrupo.length, icone: Icons.inbox_rounded, cor: NB.cinzento));
      out.addAll(semGrupo.map((a) => _cartao(a, ordem++)));
    }
    return out;
  }

  Widget _vazio() {
    final nenhuma = ac.addresses.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 32, 8, 24),
      child: Column(children: [
        const IconeBola(Icons.location_off_outlined, tamanho: 76),
        const SizedBox(height: 16),
        Text(nenhuma ? tr('Ainda não tens moradas.') : tr('Nada por aqui.'), style: NB.titulo3(), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(
          nenhuma
              ? tr('Cria a tua primeira morada ou guarda a de alguém da família com o código dela.')
              : (pesquisa.isNotEmpty ? tr('Nenhuma morada corresponde à pesquisa.') : tr('Este grupo ainda não tem moradas.')),
          style: NB.corpoPequeno(),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          ElevatedButton.icon(onPressed: widget.onCreate, icon: const Icon(Icons.add), label: Text(tr('Nova morada'))),
          OutlinedButton.icon(
              onPressed: adicionarPorCodigo,
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: Text(tr('Adicionar por código'))),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = filtrar(pesquisadas);
    final seccoes = filtro is FiltroTodas && pesquisa.trim().isEmpty;
    final f = filtro;

    final List<Widget> corpo;
    if (aCarregar && ac.addresses.isEmpty) {
      corpo = [const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))];
    } else if (erro != null && ac.addresses.isEmpty) {
      corpo = [
        MensagemEstado(erro!, tipo: TipoMensagem.erro),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: carregar, icon: const Icon(Icons.refresh), label: Text(tr('Tentar novamente'))),
      ];
    } else if (lista.isEmpty) {
      corpo = [_vazio()];
    } else {
      corpo = seccoes ? _porSeccoes(lista) : [for (var i = 0; i < lista.length; i++) _cartao(lista[i], i)];
    }

    return Scaffold(
      backgroundColor: NB.fundo,
      body: RefreshIndicator(
        color: NB.vermelho,
        onRefresh: carregar,
        child: ListView(padding: EdgeInsets.zero, children: [
          _cabecalho(),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Text(tr('Grupos'), style: NB.titulo2()),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _ir(const GerirGruposScreen()),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(tr('Gerir')),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          _cofres(),
          _subgrupos(),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Column(
                key: ValueKey('${f.runtimeType}-${f is FiltroGrupo ? f.id : ''}-$subFiltro'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: corpo,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// =================== Peças do ecrã ===================

class _BotaoVidro extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback onTap;
  const _BotaoVidro({required this.icone, required this.dica, required this.onTap});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: dica,
        child: Pressionavel(
          escala: .9,
          child: Vidro(
            raio: 99,
            padding: EdgeInsets.zero,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(width: 44, height: 44, child: Icon(icone, color: NB.branco, size: 22)),
              ),
            ),
          ),
        ),
      );
}

class _Cofre extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final int total;
  final IconData icone;
  final Gradient degrade;
  final bool selecionado;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _Cofre({
    required this.titulo,
    required this.total,
    required this.icone,
    required this.degrade,
    required this.selecionado,
    required this.onTap,
    this.subtitulo,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) => Pressionavel(
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onLongPress,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: 118,
            margin: EdgeInsets.only(top: selecionado ? 0 : 8, bottom: selecionado ? 8 : 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: degrade,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selecionado ? NB.amarelo : Colors.transparent, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: selecionado ? .28 : .12),
                  blurRadius: selecionado ? 16 : 8,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), shape: BoxShape.circle),
                  child: Icon(icone, color: NB.branco, size: 19),
                ),
                const Spacer(),
                Text('$total', style: NB.titulo2(cor: NB.branco)),
              ]),
              const Spacer(),
              Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.corpo(cor: NB.branco, peso: FontWeight.w600)),
              Text(subtitulo ?? (total == 1 ? tr('1 morada') : tr('{0} moradas', [total])),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.legenda(cor: Colors.white70)),
            ]),
          ),
        ),
      );
}

class _CofreNovo extends StatelessWidget {
  final VoidCallback onTap;
  const _CofreNovo({required this.onTap});

  @override
  Widget build(BuildContext context) => Pressionavel(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 100,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: NB.cartao,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: NB.linha, width: 1.5),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: NB.tinta, shape: BoxShape.circle),
                child: const Icon(Icons.add, color: NB.vermelho),
              ),
              const SizedBox(height: 8),
              Text(tr('Novo grupo'), style: NB.legenda(cor: NB.preto, peso: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

class _TituloSeccao extends StatelessWidget {
  final Grupo? grupo;
  final String titulo;
  final int total;
  final IconData? icone;
  final Color? cor;
  final bool sub;
  final VoidCallback? onTap;
  const _TituloSeccao({
    this.grupo,
    required this.titulo,
    required this.total,
    this.icone,
    this.cor,
    this.sub = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.fromLTRB(sub ? 14 : 0, sub ? 6 : 16, 0, 8),
          child: Row(children: [
            if (sub)
              Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(Icons.subdirectory_arrow_right_rounded, size: 18, color: NB.bordo)),
            grupo != null
                ? BolaGrupo(grupo: grupo, tamanho: sub ? 24 : 30)
                : Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: (cor ?? NB.cinzento).withValues(alpha: .15), shape: BoxShape.circle),
                    child: Icon(icone, color: cor, size: 17),
                  ),
            const SizedBox(width: 10),
            Flexible(child: Text(titulo, overflow: TextOverflow.ellipsis, style: sub ? NB.corpo(peso: FontWeight.w600) : NB.titulo3())),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              decoration: BoxDecoration(color: NB.chip, borderRadius: BorderRadius.circular(99)),
              child: Text('$total', style: NB.legenda(cor: NB.preto, peso: FontWeight.w700)),
            ),
            const Spacer(),
            if (onTap != null) Icon(Icons.chevron_right, color: NB.bordo),
          ]),
        ),
      );
}

class _CartaoMorada extends StatelessWidget {
  final Address address;
  final VoidCallback onTap, onEstrela, onMover, onEliminar;
  final VoidCallback? onPartilhar, onEditar;
  const _CartaoMorada({
    required this.address,
    required this.onTap,
    required this.onEstrela,
    required this.onMover,
    required this.onEliminar,
    this.onPartilhar,
    this.onEditar,
  });

  @override
  Widget build(BuildContext context) {
    final a = address;
    final foto = a.fotografias.isEmpty ? null : a.fotografias.first;
    final g = GrupoController.instance.porId(a.grupoId);
    final semFoto = DecoratedBox(
      decoration: BoxDecoration(gradient: g?.degrade ?? NB.degradeMarca),
      child: Icon(g?.iconeDados ?? Icons.home_rounded, color: NB.branco, size: 28),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressionavel(
        escala: .98,
        child: Material(
          color: NB.cartao,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onMover,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 0, 10),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: foto == null
                        ? (a.pendente && a.photoPath != null
                            ? Image.file(File(a.photoPath!), fit: BoxFit.cover, errorBuilder: (_, __, ___) => semFoto)
                            : semFoto)
                        : FotoRede(ApiService.fotoUrl(foto.url), fit: BoxFit.cover, errorBuilder: (_, __, ___) => semFoto),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.corpo(peso: FontWeight.w700)),
                    Text(
                      a.minha ? (a.references.isEmpty ? a.displayCode : a.references) : tr('De {0}', [a.ownerName ?? tr('outra pessoa')]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NB.corpoPequeno(),
                    ),
                    const SizedBox(height: 4),
                    Row(children: [
                      if (g != null) Flexible(child: ChipGrupo(grupoId: g.id)),
                      if (a.pendente) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: NB.aviso, borderRadius: BorderRadius.circular(99)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.cloud_upload_outlined, size: 13, color: NB.preto),
                            const SizedBox(width: 4),
                            Text(tr('Por enviar'), style: NB.legenda(cor: NB.preto, peso: FontWeight.w600)),
                          ]),
                        ),
                      ],
                      if (!a.minha) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: NB.campo, borderRadius: BorderRadius.circular(99)),
                          child: Text(tr('Guardada'), style: NB.legenda(cor: NB.preto, peso: FontWeight.w600)),
                        ),
                      ],
                    ]),
                  ]),
                ),
                IconButton(
                  tooltip: a.favorita ? tr('Tirar das favoritas') : tr('Marcar como favorita'),
                  onPressed: onEstrela,
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (c, an) => ScaleTransition(scale: an, child: c),
                    child: Icon(
                      a.favorita ? Icons.star_rounded : Icons.star_outline_rounded,
                      key: ValueKey(a.favorita),
                      color: a.favorita ? const Color(0xFFE8A317) : NB.bordo,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: tr('Mais opções'),
                  icon: Icon(Icons.more_vert, color: NB.cinzento),
                  onSelected: (op) {
                    switch (op) {
                      case 'mover':
                        onMover();
                      case 'partilhar':
                        onPartilhar?.call();
                      case 'editar':
                        onEditar?.call();
                      case 'copiar':
                        Clipboard.setData(ClipboardData(text: a.displayCode));
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(tr('Código {0} copiado.', [a.displayCode]))));
                      case 'eliminar':
                        onEliminar();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'mover', child: Text(tr('Mover para grupo'))),
                    if (onPartilhar != null) PopupMenuItem(value: 'partilhar', child: Text(tr('Partilhar'))),
                    if (onEditar != null) PopupMenuItem(value: 'editar', child: Text(tr('Editar'))),
                    PopupMenuItem(value: 'copiar', child: Text(tr('Copiar código'))),
                    PopupMenuItem(
                      value: 'eliminar',
                      child: Text(a.minha ? tr('Eliminar') : tr('Retirar da lista'), style: TextStyle(color: NB.erro)),
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Guardar a morada de outra pessoa (pelo código ou link) num grupo.
class AdicionarPorCodigo extends StatefulWidget {
  final int? grupoInicial;
  final String? codigoInicial;
  const AdicionarPorCodigo({super.key, this.grupoInicial, this.codigoInicial});

  @override
  State<AdicionarPorCodigo> createState() => _AdicionarPorCodigoState();
}

class _AdicionarPorCodigoState extends State<AdicionarPorCodigo> {
  late final codigo = TextEditingController(text: widget.codigoInicial ?? '');
  late int? grupo = widget.grupoInicial;
  String? erro;
  bool aGuardar = false;

  @override
  void dispose() {
    codigo.dispose();
    super.dispose();
  }

  /// Aceita o código (NAB-..., NBP-...) ou um link/QR que o contenha.
  String? get codigoLimpo {
    final t = codigo.text.trim();
    final m = RegExp(r'(NBP-[A-Z0-9]+|NAB-[A-Za-z0-9-]+)', caseSensitive: false).firstMatch(t);
    if (m != null) return m.group(1)!.toUpperCase();
    return t.isEmpty ? null : t;
  }

  Future<void> colar() async {
    final dados = await Clipboard.getData(Clipboard.kTextPlain);
    if (dados?.text != null) setState(() => codigo.text = dados!.text!);
  }

  Future<void> guardar() async {
    final c = codigoLimpo;
    if (c == null) {
      setState(() => erro = tr('Escreve ou cola o código da morada.'));
      return;
    }
    setState(() {
      aGuardar = true;
      erro = null;
    });
    try {
      final a = await AddressController.instance.guardarDeOutraPessoa(c, grupo: grupo);
      if (mounted) Navigator.pop(context, a);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        aGuardar = false;
        erro = mensagemDeErro(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(tr('Guardar morada de alguém'), style: NB.titulo2()),
              const SizedBox(height: 4),
              Text(tr('Pede o código (ou o link) à pessoa — por exemplo à tua avó — e escolhe em que grupo fica.'),
                  style: NB.corpoPequeno()),
              const SizedBox(height: 16),
              CampoTexto(
                rotulo: tr('Código ou link da morada'),
                icone: Icons.key_outlined,
                controller: codigo,
                dica: 'NAB-... ou NBP-...',
                suffixIcon: IconButton(tooltip: tr('Colar'), icon: const Icon(Icons.content_paste), onPressed: colar),
                onChanged: (_) => setState(() => erro = null),
              ),
              if (erro != null)
                Padding(padding: const EdgeInsets.only(top: 6), child: Text(erro!, style: NB.legenda(cor: NB.erro))),
              const SizedBox(height: 16),
              Text(tr('Guardar no grupo'), style: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600)),
              const SizedBox(height: 8),
              SeletorGrupo(valor: grupo, onChanged: (v) => setState(() => grupo = v)),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: aGuardar ? null : guardar,
                  icon: aGuardar
                      ? const SizedBox(
                          width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: NB.branco))
                      : const Icon(Icons.bookmark_add_outlined),
                  label: Text(tr('Guardar na minha lista')),
                ),
              ),
            ]),
          ),
        ),
      );
}

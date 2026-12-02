import 'package:flutter/material.dart';

import '../controllers/address_controller.dart';
import '../controllers/grupo_controller.dart';
import '../models/grupo.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../widgets/grupos_ui.dart';
import '../i18n/traducoes.dart';

/// Gerir a hierarquia de grupos: criar, renomear, mudar cor/ícone, criar subgrupos e eliminar.
class GerirGruposScreen extends StatefulWidget {
  const GerirGruposScreen({super.key});

  @override
  State<GerirGruposScreen> createState() => _GerirGruposScreenState();
}

class _GerirGruposScreenState extends State<GerirGruposScreen> {
  final c = GrupoController.instance;
  bool aCarregar = true;
  String? erro;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    setState(() {
      aCarregar = true;
      erro = null;
    });
    try {
      await c.carregar();
    } catch (e) {
      erro = mensagemDeErro(e);
    }
    if (mounted) setState(() => aCarregar = false);
  }

  Future<void> eliminar(Grupo g) async {
    final filhos = c.subgrupos(g.id);
    final ok = await perguntar(context,
        titulo: tr('Eliminar "{0}"?', [g.nomeMostrado]),
        mensagem: tr('As moradas deste grupo NÃO são apagadas — ficam "sem grupo".{0}', [filhos.isEmpty ? '' : tr(' Os subgrupos ({0}) passam a grupos principais.', [filhos.map((f) => f.nomeMostrado).join(', ')])]),
        sim: tr('Eliminar grupo'));
    if (!ok || !mounted) return;
    try {
      await c.eliminar(g);
      await AddressController.instance.loadFromApi();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Grupo "{0}" eliminado.', [g.nomeMostrado]))));
    } catch (e) {
      if (mounted && !(e is ApiException && e.status == 401)) await mostrarErro(context, e, titulo: tr('Não foi possível eliminar'));
    }
  }

  Widget _linha(Grupo g, int ordem) {
    final sub = !g.principal;
    return Aparecer(
      ordem: ordem,
      child: Padding(
        padding: EdgeInsets.only(left: sub ? 28 : 0, bottom: 10),
        child: Material(
          color: NB.cartao,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => mostrarEditorGrupo(context, grupo: g),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(children: [
                if (sub) Icon(Icons.subdirectory_arrow_right_rounded, color: NB.bordo, size: 18),
                BolaGrupo(grupo: g, tamanho: sub ? 36 : 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(g.nomeMostrado, style: NB.titulo3()),
                    Text(
                      '${g.total} ${g.total == 1 ? tr('morada') : tr('moradas')}'
                      '${g.principal && c.subgrupos(g.id).isNotEmpty ? tr(' · {0} subgrupo(s)', [c.subgrupos(g.id).length]) : ''}',
                      style: NB.legenda(),
                    ),
                  ]),
                ),
                PopupMenuButton<String>(
                  tooltip: tr('Opções do grupo'),
                  onSelected: (op) {
                    if (op == 'editar') mostrarEditorGrupo(context, grupo: g);
                    if (op == 'sub') mostrarEditorGrupo(context, paiInicial: g.id);
                    if (op == 'eliminar') eliminar(g);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'editar', child: Text(tr('Editar'))),
                    if (g.principal) PopupMenuItem(value: 'sub', child: Text(tr('Criar subgrupo'))),
                    PopupMenuItem(value: 'eliminar', child: Text(tr('Eliminar'), style: TextStyle(color: NB.erro))),
                  ],
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NB.fundo,
        appBar: AppBar(
          backgroundColor: NB.fundo,
          leading: IconButton(
              tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
          title: Text(tr('Os meus grupos')),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: NB.vermelho,
          foregroundColor: NB.branco,
          onPressed: () => mostrarEditorGrupo(context),
          icon: const Icon(Icons.add),
          label: Text(tr('Novo grupo')),
        ),
        body: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            if (aCarregar && !c.carregado) return const Center(child: CircularProgressIndicator());
            if (erro != null && !c.carregado) {
              return ListView(padding: const EdgeInsets.all(16), children: [
                MensagemEstado(erro!, tipo: TipoMensagem.erro),
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: carregar, icon: const Icon(Icons.refresh), label: Text(tr('Tentar novamente'))),
              ]);
            }
            final arvore = c.emArvore;
            return RefreshIndicator(
              color: NB.vermelho,
              onRefresh: carregar,
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 100), children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: NB.aviso, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    Icon(Icons.account_tree_outlined, color: NB.preto),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr('Organiza as moradas como quiseres: um grupo pode ter subgrupos (ex.: Família › Avós). Toca num grupo para o editar.'),
                        style: NB.corpoPequeno(cor: NB.preto),
                      ),
                    ),
                  ]),
                ),
                for (var i = 0; i < arvore.length; i++) _linha(arvore[i], i),
                if (arvore.isEmpty) Text(tr('Ainda não tens grupos.'), style: NB.corpoPequeno()),
              ]),
            );
          },
        ),
      );
}

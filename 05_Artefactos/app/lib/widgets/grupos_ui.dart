import 'package:flutter/material.dart';

import '../controllers/grupo_controller.dart';
import '../models/grupo.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import 'componentes.dart';
import 'dialogo_erro.dart';
import '../i18n/traducoes.dart';

/// Pequena etiqueta com o ícone e o nome do grupo (ex.: nos cartões de morada).
class ChipGrupo extends StatelessWidget {
  final int? grupoId;
  final bool claro;
  const ChipGrupo({super.key, required this.grupoId, this.claro = false});

  @override
  Widget build(BuildContext context) {
    final c = GrupoController.instance;
    final g = c.porId(grupoId);
    if (g == null) return const SizedBox.shrink();
    final cor = claro ? NB.branco : g.corDados;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: claro ? Colors.white.withValues(alpha: .18) : g.corDados.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(g.iconeDados, size: 13, color: cor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(c.caminho(g.id),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.legenda(cor: cor, peso: FontWeight.w700)),
        ),
      ]),
    );
  }
}

/// Bola com o ícone do grupo em degradê (ar de "cofre" das apps de banco).
class BolaGrupo extends StatelessWidget {
  final Grupo? grupo;
  final double tamanho;
  const BolaGrupo({super.key, this.grupo, this.tamanho = 44});

  @override
  Widget build(BuildContext context) => Container(
        width: tamanho,
        height: tamanho,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: grupo?.degrade ?? const LinearGradient(colors: [Color(0xFFB9B6C2), Color(0xFF8E8A99)]),
          boxShadow: [
            BoxShadow(
                color: (grupo?.corDados ?? NB.cinzento).withValues(alpha: .3), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(grupo?.iconeDados ?? Icons.inbox_rounded, color: NB.branco, size: tamanho * .5),
      );
}

/// Escolha do grupo dentro de um formulário (criar / editar morada).
/// Mostra a hierarquia: os subgrupos aparecem como "Família › Avós".
class SeletorGrupo extends StatefulWidget {
  final int? valor;
  final ValueChanged<int?> onChanged;
  const SeletorGrupo({super.key, required this.valor, required this.onChanged});

  @override
  State<SeletorGrupo> createState() => _SeletorGrupoState();
}

class _SeletorGrupoState extends State<SeletorGrupo> {
  final c = GrupoController.instance;
  String? erro;

  @override
  void initState() {
    super.initState();
    c.carregarSeFaltar().catchError((e) {
      if (mounted) setState(() => erro = mensagemDeErro(e));
    });
  }

  Future<void> novo() async {
    final g = await mostrarEditorGrupo(context);
    if (g != null) widget.onChanged(g.id);
  }

  Widget _pill({required String texto, IconData? icone, String? cor, required bool sel, required VoidCallback onTap, bool sub = false}) {
    final base = coresGrupo[cor] ?? NB.cinzento;
    return Pressionavel(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.fromLTRB(sub ? 10 : 12, 9, 14, 9),
          decoration: BoxDecoration(
            gradient: sel
                ? (cor == null ? const LinearGradient(colors: [Color(0xFF6E6A78), Color(0xFF3E3B45)]) : degradeDaCor(cor))
                : null,
            color: sel ? null : NB.campo,
            borderRadius: BorderRadius.circular(99),
            boxShadow: sel ? [BoxShadow(color: base.withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 4))] : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (sub) Icon(Icons.subdirectory_arrow_right_rounded, size: 14, color: sel ? NB.branco : NB.cinzento),
            if (icone != null) Icon(icone, size: 17, color: sel ? NB.branco : base),
            const SizedBox(width: 6),
            Text(texto, style: NB.corpoPequeno(cor: sel ? NB.branco : NB.preto, peso: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          if (erro != null && !c.carregado) {
            return MensagemEstado(erro!, tipo: TipoMensagem.erro);
          }
          if (!c.carregado) {
            return const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(minHeight: 2),
            );
          }
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final g in c.emArvore)
              _pill(
                texto: g.nomeMostrado,
                icone: g.iconeDados,
                cor: g.cor,
                sub: !g.principal,
                sel: widget.valor == g.id,
                onTap: () => widget.onChanged(g.id),
              ),
            _pill(
              texto: tr('Sem grupo'),
              icone: Icons.inbox_outlined,
              sel: widget.valor == null,
              onTap: () => widget.onChanged(null),
            ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18, color: NB.vermelho),
              label: Text(tr('Novo grupo')),
              onPressed: novo,
            ),
          ]);
        },
      );
}

/// Folha de baixo para escolher o grupo de uma morada já existente.
/// Devolve `(id: ...)` com o grupo escolhido (id null = sem grupo), ou null se cancelar.
Future<({int? id})?> escolherGrupo(BuildContext context, {int? atual, String titulo = 'Mover para o grupo'}) async {
  final c = GrupoController.instance;
  try {
    await c.carregarSeFaltar();
  } catch (e) {
    if (context.mounted) await mostrarErro(context, e, titulo: tr('Não foi possível carregar os grupos'));
    return null;
  }
  if (!context.mounted) return null;
  return showModalBottomSheet<({int? id})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: NB.cartao,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => ListenableBuilder(
      listenable: c,
      builder: (ctx, _) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .75),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            Text(titulo, style: NB.titulo2()),
            const SizedBox(height: 12),
            for (final g in c.emArvore)
              ListTile(
                contentPadding: EdgeInsets.only(left: g.principal ? 0 : 28, right: 4),
                leading: BolaGrupo(grupo: g, tamanho: g.principal ? 40 : 32),
                title: Text(g.nomeMostrado, style: NB.corpo(peso: FontWeight.w600)),
                subtitle: g.principal ? null : Text(tr('Dentro de {0}', [c.porId(g.pai)?.nomeMostrado ?? '']), style: NB.legenda()),
                trailing: atual == g.id ? const Icon(Icons.check_circle, color: NB.vermelho) : null,
                onTap: () => Navigator.pop(ctx, (id: g.id)),
              ),
            ListTile(
              contentPadding: const EdgeInsets.only(right: 4),
              leading: const BolaGrupo(tamanho: 40),
              title: Text(tr('Sem grupo'), style: NB.corpo(peso: FontWeight.w600)),
              trailing: atual == null ? const Icon(Icons.check_circle, color: NB.vermelho) : null,
              onTap: () => Navigator.pop(ctx, (id: null)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final g = await mostrarEditorGrupo(ctx);
                if (g != null && ctx.mounted) Navigator.pop(ctx, (id: g.id));
              },
              icon: const Icon(Icons.add),
              label: Text(tr('Criar novo grupo')),
            ),
          ]),
        ),
      ),
    ),
  );
}

/// Criar ou editar um grupo. Devolve o grupo guardado (ou null se cancelar).
Future<Grupo?> mostrarEditorGrupo(BuildContext context, {Grupo? grupo, int? paiInicial}) =>
    showModalBottomSheet<Grupo>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: NB.cartao,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _EditorGrupo(grupo: grupo, paiInicial: paiInicial),
    );

class _EditorGrupo extends StatefulWidget {
  final Grupo? grupo;
  final int? paiInicial;
  const _EditorGrupo({this.grupo, this.paiInicial});

  @override
  State<_EditorGrupo> createState() => _EditorGrupoState();
}

class _EditorGrupoState extends State<_EditorGrupo> {
  final c = GrupoController.instance;
  late final nome = TextEditingController(text: widget.grupo?.nome ?? '');
  late String icone = widget.grupo?.icone ?? 'estrela';
  late String cor = widget.grupo?.cor ?? 'roxo';
  late int? pai = widget.grupo?.pai ?? widget.paiInicial;
  Map<String, String> campos = {};
  bool aGuardar = false;

  bool get editar => widget.grupo != null;

  @override
  void dispose() {
    nome.dispose();
    super.dispose();
  }

  Future<void> guardar() async {
    final n = nome.text.trim();
    if (n.isEmpty) {
      setState(() => campos = {'nome': tr('Dá um nome ao grupo.')});
      return;
    }
    setState(() {
      aGuardar = true;
      campos = {};
    });
    try {
      final g = editar
          ? await c.editar(widget.grupo!, nome: n, icone: icone, cor: cor, pai: pai)
          : await c.criar(nome: n, icone: icone, cor: cor, pai: pai);
      if (mounted) Navigator.pop(context, g);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        aGuardar = false;
        campos = e is ApiException ? Map.of(e.campos) : {};
      });
      if (campos.isEmpty) await mostrarErro(context, e, titulo: tr('Não foi possível guardar o grupo'));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Só grupos principais podem ser "pai", e um grupo com subgrupos não pode descer de nível.
    final temFilhos = editar && c.subgrupos(widget.grupo!.id).isNotEmpty;
    final pais = c.principais.where((g) => g.id != widget.grupo?.id).toList();
    final previa = Grupo(id: 0, nome: nome.text.isEmpty ? tr('Novo grupo') : nome.text, icone: icone, cor: cor);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(editar ? tr('Editar grupo') : tr('Novo grupo'), style: NB.titulo2()),
            const SizedBox(height: 16),
            // Pré-visualização em "cartão"
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 96,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: previa.degrade,
                borderRadius: BorderRadius.circular(NB.raioGrande),
                boxShadow: [BoxShadow(color: previa.corDados.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), shape: BoxShape.circle),
                  child: Icon(previa.iconeDados, color: NB.branco, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (pai != null) Text(c.porId(pai)?.nomeMostrado ?? '', style: NB.legenda(cor: Colors.white70)),
                    Text(previa.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.titulo2(cor: NB.branco)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 18),
            CampoTexto(
              rotulo: tr('Nome do grupo'),
              icone: Icons.label_outline,
              controller: nome,
              dica: tr('Ex.: Avós, Clientes, Ginásio'),
              maxLength: 30,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => campos.remove('nome')),
            ),
            if (campos['nome'] != null) Text(campos['nome']!, style: NB.legenda(cor: NB.erro)),
            const SizedBox(height: 12),
            Text(tr('Fica dentro de'), style: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600)),
            const SizedBox(height: 8),
            if (temFilhos)
              Text(tr('Este grupo tem subgrupos, por isso fica como grupo principal.'), style: NB.legenda())
            else
              Wrap(spacing: 8, runSpacing: 8, children: [
                ChoiceChip(label: Text(tr('Nenhum (principal)')), selected: pai == null, onSelected: (_) => setState(() => pai = null)),
                for (final g in pais)
                  ChoiceChip(
                    avatar: Icon(g.iconeDados, size: 16, color: g.corDados),
                    label: Text(g.nomeMostrado),
                    selected: pai == g.id,
                    onSelected: (_) => setState(() => pai = g.id),
                  ),
              ]),
            if (campos['pai'] != null) Text(campos['pai']!, style: NB.legenda(cor: NB.erro)),
            const SizedBox(height: 16),
            Text(tr('Ícone'), style: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final e in iconesGrupo.entries)
                Pressionavel(
                  child: GestureDetector(
                    onTap: () => setState(() => icone = e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: icone == e.key ? previa.corDados : NB.campo,
                      ),
                      child: Icon(e.value, color: icone == e.key ? NB.branco : NB.preto, size: 22),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 16),
            Text(tr('Cor'), style: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 12, runSpacing: 10, children: [
              for (final e in coresGrupo.entries)
                GestureDetector(
                  onTap: () => setState(() => cor = e.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: degradeDaCor(e.key),
                      border: Border.all(color: cor == e.key ? NB.preto : Colors.transparent, width: 3),
                    ),
                    child: cor == e.key ? const Icon(Icons.check, color: NB.branco, size: 18) : null,
                  ),
                ),
            ]),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: aGuardar ? null : guardar,
                child: aGuardar
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: NB.branco))
                    : Text(editar ? tr('Guardar alterações') : tr('Criar grupo')),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/morada.dart';
import '../models/partilha.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../widgets/grupos_ui.dart';
import '../i18n/traducoes.dart';

/// Partilhar a morada com um link temporário (família, amigos, visitas, serviços...).
/// Quem recebe o link vê a morada no browser, sem instalar a app; o link expira sozinho
/// e pode ser desativado a qualquer momento.
class PartilharMoradaScreen extends StatefulWidget {
  final Address address;
  const PartilharMoradaScreen({super.key, required this.address});

  @override
  State<PartilharMoradaScreen> createState() => _PartilharMoradaScreenState();
}

class _PartilharMoradaScreenState extends State<PartilharMoradaScreen> {
  Address get a => widget.address;

  DuracaoPartilha duracao = DuracaoPartilha.entrega;
  Partilha? atual; // link acabado de criar
  List<Partilha> historico = [];
  bool aCriar = false;
  bool aCarregar = true;

  @override
  void initState() {
    super.initState();
    carregar();

  }

  Future<void> carregar() async {
    try {
      final lista = await ApiService.getPartilhas(a.id);
      if (mounted) setState(() => historico = lista);
    } catch (_) {
      // a lista é um extra: se falhar, o resto do ecrã continua a funcionar
    }
    if (mounted) setState(() => aCarregar = false);
  }

  Future<void> criar() async {
    setState(() => aCriar = true);
    try {
      final p = await ApiService.criarPartilha(a.id, duracao);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        atual = p;
        historico = [p, ...historico];
      });
    } catch (e) {
      if (mounted && !(e is ApiException && e.status == 401)) {
        await mostrarErro(context, e, titulo: tr('Não foi possível criar o link'));
      }
    }
    if (mounted) setState(() => aCriar = false);
  }

  Future<void> revogar(Partilha p) async {
    final ok = await perguntar(context,
        titulo: tr('Desativar este link?'),
        mensagem: tr('Quem tiver o link deixa de conseguir ver a morada. Podes sempre criar um novo.'),
        sim: tr('Desativar'));
    if (!ok || !mounted) return;
    try {
      await ApiService.revogarPartilha(a.id, p.id);
      if (!mounted) return;
      if (atual?.id == p.id) setState(() => atual = null);
      await carregar();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Link desativado.'))));
    } catch (e) {
      if (mounted && !(e is ApiException && e.status == 401)) await mostrarErro(context, e, titulo: tr('Não foi possível desativar'));
    }
  }

  String mensagem(Partilha p) => tr('Olá! Esta é a minha morada no NaBanda: {0}\n{1}Abre na app NaBanda: {2}\n({3})', [a.name, a.references.isEmpty ? '' : tr('Referências: {0}\n', [a.references]), p.link, p.prazoTexto.toLowerCase()]);

  /// Deep link permanente para família/amigos: abre a morada na app NaBanda.
  String get linkApp => a.linkApp;

  String get mensagemLinkApp =>
      tr('Guarda a minha morada "{0}" no NaBanda: {1}\n(código {2})', [a.name, linkApp, a.displayCode]);

  Future<void> partilharLinkApp() async {
    var abriu = false;
    try {
      abriu = await launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(mensagemLinkApp)}'),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!abriu) await copiar(mensagemLinkApp, tr('Mensagem copiada.'));
  }

  Future<void> copiar(String texto, String aviso) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(aviso)));
  }

  Future<void> abrir(Uri uri, String app, Partilha p) async {
    var abriu = false;
    try {
      abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      abriu = false;
    }
    if (!abriu && mounted) {
      await mostrarErro(context, tr('Não foi possível abrir o {0} neste telemóvel. Copia a mensagem e cola-a onde quiseres.', [app]),
          titulo: tr('Partilhar'), acao: tr('Copiar mensagem'), aoCarregarAcao: () => copiar(mensagem(p), tr('Mensagem copiada.')));
    }
  }

  // ---------- Peças ----------

  Widget _cabecalho() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: NB.degradeNoite,
          borderRadius: BorderRadius.circular(NB.raioGrande),
          boxShadow: const [BoxShadow(color: Color(0x40C8102E), blurRadius: 24, offset: Offset(0, 10))],
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), shape: BoxShape.circle),
            child: const Icon(Icons.send_rounded, color: NB.branco),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Partilhar'), style: NB.legenda(cor: Colors.white70)),
              Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.titulo2(cor: NB.branco)),
              const SizedBox(height: 4),
              ChipGrupo(grupoId: a.grupoId, claro: true),
            ]),
          ),
        ]),
      );

  IconData _iconeDuracao(DuracaoPartilha d) => switch (d) {
        DuracaoPartilha.entrega => Icons.timer_outlined,
        DuracaoPartilha.dia => Icons.today_rounded,
        DuracaoPartilha.semana => Icons.date_range_rounded,
        DuracaoPartilha.sempre => Icons.all_inclusive_rounded,
      };

  Widget _escolhaDuracao() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Durante quanto tempo?'), style: NB.titulo3()),
        const SizedBox(height: 4),
        Text(tr('Depois disso o link deixa de funcionar sozinho — a tua morada não fica a circular.'), style: NB.corpoPequeno()),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.1,
          children: [
            for (final d in DuracaoPartilha.values)
              Pressionavel(
                child: GestureDetector(
                  onTap: () => setState(() => duracao = d),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: duracao == d ? NB.degradeMarca : null,
                      color: duracao == d ? null : NB.cartao,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: duracao == d
                          ? const [BoxShadow(color: Color(0x40C8102E), blurRadius: 14, offset: Offset(0, 6))]
                          : const [BoxShadow(color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 3))],
                    ),
                    child: Row(children: [
                      Icon(_iconeDuracao(d), color: duracao == d ? NB.branco : NB.vermelho),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tr(d.nome),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: NB.corpoPequeno(cor: duracao == d ? NB.branco : NB.preto, peso: FontWeight.w700)),
                              Text(tr(d.detalhe), style: NB.legenda(cor: duracao == d ? Colors.white70 : NB.cinzento)),
                            ]),
                      ),
                    ]),
                  ),
                ),
              ),
          ],
        ),
        if (duracao == DuracaoPartilha.sempre) ...[
          const SizedBox(height: 10),
          MensagemEstado(tr('Um link sem prazo fica ativo até o desativares. Usa só com pessoas de confiança.')),
        ],
      ]);

  Widget _linkCriado(Partilha p) => Aparecer(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(NB.raioGrande)),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.check_circle_rounded, color: NB.sucesso),
              const SizedBox(width: 8),
              Expanded(child: Text(tr('Link pronto!'), style: NB.titulo3())),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: NB.aviso, borderRadius: BorderRadius.circular(99)),
                child: Text(p.prazoTexto, style: NB.legenda(cor: NB.preto, peso: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 14),
            MolduraQr(
              child: QrImageView(
                data: p.link,
                size: 190,
                backgroundColor: NB.branco,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: NB.pretoFixo),
                dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: NB.pretoFixo),
              ),
            ),
            const SizedBox(height: 6),
            Text(tr('Lê-se com a câmara do telemóvel e abre a morada diretamente na app NaBanda.'),
                textAlign: TextAlign.center, style: NB.legenda()),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
              decoration: BoxDecoration(color: NB.campo, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.link_rounded, color: NB.vermelho),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(p.link, maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.corpoPequeno(cor: NB.preto)),
                ),
                IconButton(
                  tooltip: tr('Copiar link'),
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => copiar(p.link, tr('Link copiado.')),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _Canal(
                icone: Icons.chat_rounded,
                nome: tr('WhatsApp'),
                cor: const Color(0xFF25D366),
                onTap: () => abrir(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(mensagem(p))}'), tr('WhatsApp'), p),
              ),
              _Canal(
                icone: Icons.sms_rounded,
                nome: 'SMS',
                cor: const Color(0xFF2F6FED),
                onTap: () => abrir(Uri.parse('sms:?body=${Uri.encodeComponent(mensagem(p))}'), 'SMS', p),
              ),
              _Canal(
                icone: Icons.mail_rounded,
                nome: tr('Email'),
                cor: const Color(0xFFF2711C),
                onTap: () => abrir(
                    Uri.parse('mailto:?subject=${Uri.encodeComponent(tr('Morada: {0}', [a.name]))}'
                        '&body=${Uri.encodeComponent(mensagem(p))}'),
                    'email',
                    p),
              ),
              _Canal(
                icone: Icons.content_copy_rounded,
                nome: tr('Copiar'),
                cor: NB.preto,
                onTap: () => copiar(mensagem(p), tr('Mensagem copiada. Cola-a onde quiseres.')),
              ),
            ]),
          ]),
        ),
      );

  Widget _historico() {
    if (aCarregar) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
    if (historico.isEmpty) return Text(tr('Ainda não criaste links para esta morada.'), style: NB.corpoPequeno());
    return Column(children: [
      for (final p in historico.take(10))
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
          decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.ativa ? NB.sucesso : (p.estado == 'revogada' ? NB.erro : NB.bordo),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.codigo, style: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w700)),
                Text(tr('{0} · aberto {1} {2}', [p.prazoTexto, p.consultas, p.consultas == 1 ? tr('vez') : tr('vezes')]), style: NB.legenda()),
              ]),
            ),
            if (p.ativa) ...[
              IconButton(
                  tooltip: tr('Copiar link'),
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  onPressed: () => copiar(p.link, tr('Link copiado.'))),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: NB.erro),
                onPressed: () => revogar(p),
                child: Text(tr('Desativar')),
              ),
            ],
          ]),
        ),
    ]);
  }

  Widget _codigoPermanente() => Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Container(
          decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(NB.raioGrande)),
          child: ExpansionTile(
            shape: const RoundedRectangleBorder(),
            collapsedShape: const RoundedRectangleBorder(),
            leading: const Icon(Icons.family_restroom_rounded, color: NB.vermelho),
            title: Text(tr('Link para família e amigos'), style: NB.corpo(peso: FontWeight.w600)),
            subtitle: Text(tr('Abre a morada diretamente na app NaBanda'), style: NB.legenda()),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              MolduraQr(child: QrImageView(data: linkApp, size: 160, backgroundColor: NB.branco)),
              const SizedBox(height: 6),
              Text(a.displayCode, style: NB.titulo2()),
              const SizedBox(height: 4),
              Text(tr('Quem tem o NaBanda lê o QR com a câmara (ou carrega no link) e a morada abre logo na app.'),
                  textAlign: TextAlign.center, style: NB.legenda()),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => copiar(a.displayCode, tr('Código copiado.')),
                    icon: const Icon(Icons.copy_rounded),
                    label: Text(tr('Código')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => copiar(linkApp, tr('Link copiado.')),
                    icon: const Icon(Icons.link_rounded),
                    label: Text(tr('Link')),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: partilharLinkApp,
                  icon: const Icon(Icons.chat_rounded),
                  label: Text(tr('Enviar por WhatsApp')),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NB.fundo,
        appBar: AppBar(
          backgroundColor: NB.fundo,
          leading: IconButton(
              tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
          title: Text(tr('Partilhar morada')),
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
          Aparecer(child: _cabecalho()),
          const SizedBox(height: 22),
          Aparecer(ordem: 1, child: _escolhaDuracao()),
          const SizedBox(height: 16),
          Aparecer(
            ordem: 2,
            child: SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                onPressed: aCriar ? null : criar,
                icon: aCriar
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: NB.branco))
                    : const Icon(Icons.add_link_rounded),
                label: Text(atual == null ? tr('Criar link de partilha') : tr('Criar outro link')),
              ),
            ),
          ),
          if (atual != null) ...[const SizedBox(height: 18), _linkCriado(atual!)],
          const SizedBox(height: 26),
          Row(children: [
            Text(tr('Links desta morada'), style: NB.titulo3()),
            const Spacer(),
            IconButton(tooltip: tr('Atualizar'), onPressed: carregar, icon: const Icon(Icons.refresh_rounded)),
          ]),
          const SizedBox(height: 6),
          _historico(),
          const SizedBox(height: 18),
          _codigoPermanente(),
        ]),
      );
}

class _Canal extends StatelessWidget {
  final IconData icone;
  final String nome;
  final Color cor;
  final VoidCallback onTap;
  const _Canal({required this.icone, required this.nome, required this.onTap, required this.cor});

  @override
  Widget build(BuildContext context) => Pressionavel(
        escala: .9,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: cor,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: cor.withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Icon(icone, color: NB.branco, size: 24),
              ),
              const SizedBox(height: 6),
              Text(nome, style: NB.legenda(cor: NB.preto, peso: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

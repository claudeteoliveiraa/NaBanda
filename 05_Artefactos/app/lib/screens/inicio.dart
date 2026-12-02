import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../controllers/address_controller.dart';
import '../controllers/grupo_controller.dart';
import '../controllers/tema_controller.dart';
import '../models/morada.dart';
import '../services/localizacao_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/grupos_ui.dart';
import 'detalhes_morada.dart';
import 'moradas_guardadas.dart' show AdicionarPorCodigo;
import 'partilhar_morada.dart';
import '../widgets/camadas_mapa.dart';
import '../i18n/traducoes.dart';

/// Início (estilo apps de banco): moradas como cartões, ações rápidas e lista.
class HomeScreen extends StatefulWidget {
  final String? userName;
  final VoidCallback onCreate, onOpenMap, onOpenSaved, onPerfil;
  const HomeScreen({
    super.key,
    required this.userName,
    required this.onCreate,
    required this.onOpenMap,
    required this.onOpenSaved,
    required this.onPerfil,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final paginas = PageController(viewportFraction: .86);
  double pagina = 0;
  bool aCarregar = AddressController.instance.addresses.isEmpty;
  Position? posicao = LocalizacaoService.ultima;

  // Os cartões mostram só as moradas que EU criei (as guardadas de outras pessoas estão em Guardados).
  List<Address> get moradas => AddressController.instance.addresses.where((a) => a.minha).toList();
  String get primeiroNome => (widget.userName ?? '').trim().split(' ').first;

  @override
  void initState() {
    super.initState();
    paginas.addListener(() {
      if (mounted) setState(() => pagina = paginas.page ?? 0);
    });
    if (aCarregar) {
      recarregar();
    } else {
      GrupoController.instance.carregarSeFaltar().then((_) {
        if (mounted) setState(() {});
      }).ignore();
    }
    LocalizacaoService.obterSemPedir().then((p) {
      if (mounted && p != null) setState(() => posicao = p);
    });
  }

  @override
  void dispose() {
    paginas.dispose();
    super.dispose();
  }

  Future<void> recarregar() async {
    try {
      await Future.wait([AddressController.instance.loadFromApi(), GrupoController.instance.carregar()]);
    } catch (_) {}
    if (mounted) setState(() => aCarregar = false);
  }

  void abrir(Address m) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => AddressDetailScreen(address: m)));

  void partilharAtual() {
    final i = pagina.round();
    if (i < moradas.length) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PartilharMoradaScreen(address: moradas[i])));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('Cria primeiro uma morada para a poderes partilhar.'))));
    }
  }

  /// Guardar a morada de outra pessoa: cola o link (ou o código) que ela te enviou.
  Future<void> adicionarPorLink() async {
    final guardada = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: NB.cartao,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => const AdicionarPorCodigo(),
    );
    if (guardada != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('"{0}" guardada em {1}.', [guardada.name, GrupoController.instance.caminho(guardada.grupoId)]))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lista = moradas;
    final topo = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: NB.fundo,
      body: RefreshIndicator(
        color: NB.vermelho,
        onRefresh: recarregar,
        child: ListView(padding: EdgeInsets.zero, children: [
          // ---------------- Topo colorido ----------------
          Stack(children: [
            const Positioned.fill(child: FundoMarca()),
            Padding(
              padding: EdgeInsets.fromLTRB(0, topo + 12, 0, 48),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Pressionavel(
                      child: GestureDetector(
                        onTap: widget.onPerfil,
                        child: AvatarIniciais(nome: widget.userName, tamanho: 42),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: widget.onOpenSaved,
                        child: Vidro(
                          raio: 999,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          child: Row(children: [
                            const Icon(Icons.search, color: NB.branco, size: 20),
                            const SizedBox(width: 8),
                            Text(tr('Pesquisar moradas'), style: NB.corpoPequeno(cor: Colors.white.withValues(alpha: .8))),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: NB.escuro ? tr('Modo claro') : tr('Modo escuro'),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (c, a) => RotationTransition(turns: a, child: FadeTransition(opacity: a, child: c)),
                        child: Icon(
                          NB.escuro ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          key: ValueKey(NB.escuro),
                          color: NB.branco,
                        ),
                      ),
                      onPressed: () => ControladorTema.instance.alternar(),
                    ),
                  ]),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Aparecer(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(primeiroNome.isEmpty ? tr('Olá!') : tr('Olá, {0} 👋', [primeiroNome]),
                          style: NB.corpo(cor: Colors.white.withValues(alpha: .85))),
                      const SizedBox(height: 2),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('${lista.length}', style: NB.display(cor: NB.branco).copyWith(fontSize: 44, height: 1)),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(lista.length == 1 ? tr('morada digital') : tr('moradas digitais'),
                              style: NB.corpo(cor: NB.branco, peso: FontWeight.w500)),
                        ),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 18),
                // Cartões das moradas
                SizedBox(
                  height: 196,
                  child: aCarregar
                      ? const Center(child: CircularProgressIndicator(color: NB.branco))
                      : PageView.builder(
                          controller: paginas,
                          itemCount: lista.length + 1,
                          itemBuilder: (_, i) {
                            final distancia = (pagina - i).abs().clamp(0.0, 1.0);
                            final escala = 1 - distancia * .07;
                            return Transform.scale(
                              scale: escala,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: i < lista.length
                                    ? _CartaoMorada(morada: lista[i], estilo: i % 3, onTap: () => abrir(lista[i]))
                                    : _CartaoNovaMorada(onTap: widget.onCreate),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                if (!aCarregar)
                  Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < lista.length + 1; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: pagina.round() == i ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: pagina.round() == i ? 1 : .4),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ]),
                  ),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  Aparecer(ordem: 1, child: BotaoCircular(icone: Icons.add_location_alt_outlined, texto: tr('Criar'), onTap: widget.onCreate)),
                  Aparecer(ordem: 2, child: BotaoCircular(icone: Icons.ios_share, texto: tr('Partilhar'), onTap: partilharAtual)),
                  Aparecer(
                    ordem: 3,
                    child: BotaoCircular(
                      icone: Icons.person_add_alt_1_outlined,
                      texto: tr('Adicionar'),
                      onTap: adicionarPorLink,
                    ),
                  ),
                  Aparecer(ordem: 4, child: BotaoCircular(icone: Icons.map_outlined, texto: tr('Mapa'), onTap: widget.onOpenMap)),
                ]),
              ]),
            ),
          ]),
          // ---------------- Folha branca ----------------
          Transform.translate(
            offset: const Offset(0, -26),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
              decoration: BoxDecoration(
                color: NB.fundo,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(tr('Os teus grupos'), style: NB.titulo1())),
                  TextButton(onPressed: widget.onOpenSaved, child: Text(tr('Ver todos'))),
                ]),
                const SizedBox(height: 8),
                if (!aCarregar && lista.isEmpty)
                  CaixaTracejada(
                    altura: 90,
                    onTap: widget.onCreate,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.add_home_outlined, color: NB.vermelho),
                      const SizedBox(height: 4),
                      Text(tr('Cria a tua primeira morada'), style: NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
                    ]),
                  )
                else
                  Aparecer(ordem: 2, child: _GruposInicio(onTap: widget.onOpenSaved)),
                const SizedBox(height: 24),
                Text(tr('Perto de ti'), style: NB.titulo1()),
                const SizedBox(height: 12),
                Aparecer(ordem: 4, child: _MapaPerto(posicao: posicao, onTap: widget.onOpenMap)),
                const SizedBox(height: 24),
                Aparecer(ordem: 5, child: _CartaoDica(onTap: partilharAtual)),
                const SizedBox(height: 16),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Morada como cartão "bancário".
class _CartaoMorada extends StatelessWidget {
  final Address morada;
  final int estilo;
  final VoidCallback onTap;
  const _CartaoMorada({required this.morada, required this.estilo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final grupo = GrupoController.instance.porId(morada.grupoId);
    final (Gradient fundo, Color texto) = grupo != null ? (grupo.degrade, NB.branco) : switch (estilo) {
      0 => (NB.degradeCartao, NB.branco),
      1 => (NB.degradeMarca, NB.branco),
      _ => (const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFD84D), Color(0xFFF4C20D), Color(0xFFDDA600)],
          ), NB.preto),
    };
    return Pressionavel(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            gradient: fundo,
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 10))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            // Brilho diagonal e pin grande (decoração)
            Positioned(
              right: -40,
              top: -60,
              child: Transform.rotate(
                angle: .5,
                child: Container(width: 160, height: 320, color: Colors.white.withValues(alpha: .07)),
              ),
            ),
            Positioned(
              right: -18,
              bottom: -26,
              child: Icon(Icons.location_on, size: 150, color: texto.withValues(alpha: .07)),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Image.asset('assets/imagens/logo_icone.png', width: 34, height: 34, fit: BoxFit.contain),
                  const SizedBox(width: 8),
                  Text(tr('NaBanda'), style: NB.marca(cor: texto, tamanho: 18)),
                  const Spacer(),
                  if (grupo != null)
                    Flexible(child: ChipGrupo(grupoId: grupo.id, claro: true))
                  else
                    Icon(Icons.lock_outline, size: 16, color: texto.withValues(alpha: .8)),
                ]),
                const Spacer(),
                Text(morada.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.titulo1(cor: texto).copyWith(fontSize: 22)),
                Text(morada.references,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NB.corpoPequeno(cor: texto.withValues(alpha: .75))),
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Text(morada.displayCode,
                        style: NB.corpo(cor: texto, peso: FontWeight.w600).copyWith(letterSpacing: 2)),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    // QR com o deep link: a câmara do telemóvel abre a morada no NaBanda
                    child: QrImageView(
                        data: morada.linkApp,
                        size: 52,
                        padding: const EdgeInsets.all(4),
                        backgroundColor: NB.branco),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CartaoNovaMorada extends StatelessWidget {
  final VoidCallback onTap;
  const _CartaoNovaMorada({required this.onTap});

  @override
  Widget build(BuildContext context) => Pressionavel(
        child: GestureDetector(
          onTap: onTap,
          child: Vidro(
            raio: 26,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), shape: BoxShape.circle),
                  child: const Icon(Icons.add, color: NB.branco, size: 30),
                ),
                const SizedBox(height: 10),
                Text(tr('Nova morada'), style: NB.titulo3(cor: NB.branco)),
                Text(tr('GPS, referências e fotos'), style: NB.legenda(cor: Colors.white.withValues(alpha: .75))),
              ]),
            ),
          ),
        ),
      );
}

/// Grupos (Casa, Família, Amigos...) com quantas moradas tem cada um.
class _GruposInicio extends StatelessWidget {
  final VoidCallback onTap;
  const _GruposInicio({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final gc = GrupoController.instance;
    final todas = AddressController.instance.addresses;
    final grupos = gc.principais;
    if (grupos.isEmpty) {
      return Text(tr('A carregar os grupos…'), style: NB.corpoPequeno());
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: grupos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final g = grupos[i];
          final n = todas.where((a) => gc.pertence(a, g)).length;
          return Pressionavel(
            child: Material(
              color: NB.cartao,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: onTap,
                child: SizedBox(
                  width: 104,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    BolaGrupo(grupo: g, tamanho: 46),
                    const SizedBox(height: 8),
                    Text(g.nomeMostrado,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600)),
                    Text(n == 1 ? tr('1 morada') : tr('{0} moradas', [n]), style: NB.legenda()),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MapaPerto extends StatelessWidget {
  final Position? posicao;
  final VoidCallback onTap;
  const _MapaPerto({required this.posicao, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = posicao;
    final centro = p == null ? LocalizacaoService.centroPadrao : LocalizacaoService.paraLatLng(p);
    return Pressionavel(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 170,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(NB.raioGrande),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            IgnorePointer(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: centro,
                  initialZoom: p == null ? 13 : 16,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  ...camadasMapa(),
                  if (p != null)
                    CircleLayer(circles: [
                      CircleMarker(
                        point: centro,
                        radius: p.accuracy,
                        useRadiusInMeter: true,
                        color: NB.vermelho.withAlpha(35),
                        borderColor: NB.vermelho.withAlpha(110),
                        borderStrokeWidth: 1,
                      ),
                    ]),
                  MarkerLayer(markers: [
                    if (p != null) Marker(point: centro, width: 22, height: 22, child: const PontoAtual()),
                  ]),
                ],
              ),
            ),
            Positioned(left: 12, top: 12, child: EtiquetaGps(precisaoMetros: p?.accuracy)),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: NB.preto, borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('Abrir mapa'), style: NB.legenda(cor: NB.branco, peso: FontWeight.w600)),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded, color: NB.branco, size: 16),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CartaoDica extends StatelessWidget {
  final VoidCallback onTap;
  const _CartaoDica({required this.onTap});

  @override
  Widget build(BuildContext context) => Pressionavel(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFFE27A), NB.amarelo]),
              borderRadius: BorderRadius.circular(NB.raioGrande),
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Partilha em segundos'), style: NB.titulo3(cor: NB.pretoFixo)),
                  const SizedBox(height: 4),
                  Text(tr('Envia o código por WhatsApp e quem vem ter contigo chega à porta certa.'),
                      style: NB.corpoPequeno(cor: const Color(0xFF412402))),
                ]),
              ),
              const SizedBox(width: 12),
              const IconeBola(Icons.send_rounded, tamanho: 52, gradiente: NB.degradeCartao),
            ]),
          ),
        ),
      );
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/address_controller.dart';
import '../controllers/grupo_controller.dart';
import '../models/fotografia.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../services/geocodificacao_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../widgets/grupos_ui.dart';
import 'editar_morada.dart';
import 'moradas_guardadas.dart' show AdicionarPorCodigo;
import 'partilhar_morada.dart';
import '../widgets/foto_rede.dart';
import '../widgets/camadas_mapa.dart';
import '../i18n/traducoes.dart';

class AddressDetailScreen extends StatefulWidget {
  final Address address;
  const AddressDetailScreen({super.key, required this.address});

  @override
  State<AddressDetailScreen> createState() => _AddressDetailScreenState();
}

class _AddressDetailScreenState extends State<AddressDetailScreen> {
  final ac = AddressController.instance;
  late Address address = widget.address;

  /// Está na minha lista (é minha ou já a guardei)? Uma morada aberta por QR pode não estar.
  bool get naLista => address.minha || ac.naMinhaLista(address);

  LatLng get ponto => LatLng(address.latitude, address.longitude);

  @override
  void initState() {
    super.initState();
    GrupoController.instance.carregarSeFaltar().then((_) {
      if (mounted) setState(() {});
    }).ignore();
  }

  bool _sessaoTerminou(Object e) => e is ApiException && e.status == 401;

  Future<void> editar() async {
    final nova = await Navigator.push<Address>(context, MaterialPageRoute(builder: (_) => EditarMoradaScreen(address: address)));
    if (nova != null && mounted) setState(() => address = nova);
  }

  Future<void> eliminar() async {
    final minha = address.minha;
    final ok = await perguntar(context,
        titulo: minha ? tr('Eliminar "{0}"?', [address.name]) : tr('Retirar "{0}" da tua lista?', [address.name]),
        mensagem: minha
            ? tr('A morada, as fotografias e os links de partilha deixam de existir. Não é possível desfazer.')
            : tr('A morada continua a existir para {0}.', [address.ownerName ?? tr('quem a criou')]),
        sim: minha ? tr('Eliminar') : tr('Retirar'));
    if (!ok || !mounted) return;
    try {
      if (minha) {
        await ac.eliminar(address);
      } else {
        await ac.retirar(address);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(minha ? tr('"{0}" foi eliminada.', [address.name]) : tr('"{0}" saiu da tua lista.', [address.name]))));
      Navigator.pop(context);
    } catch (e) {
      if (mounted && !_sessaoTerminou(e)) await mostrarErro(context, e, titulo: tr('Não foi possível concluir'));
    }
  }

  Future<void> mover() async {
    final escolha = await escolherGrupo(context, atual: address.grupoId);
    if (escolha == null || escolha.id == address.grupoId) return;
    try {
      final nova = await ac.mudarGrupo(address, escolha.id);
      if (!mounted) return;
      setState(() => address = nova);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('Movida para {0}.', [GrupoController.instance.caminho(escolha.id)]))));
    } catch (e) {
      if (mounted && !_sessaoTerminou(e)) await mostrarErro(context, e, titulo: tr('Não foi possível mover'));
    }
  }

  Future<void> estrela() async {
    HapticFeedback.lightImpact();
    try {
      final nova = await ac.alternarFavorita(address);
      if (mounted) setState(() => address = nova);
    } catch (e) {
      if (mounted && !_sessaoTerminou(e)) await mostrarErro(context, e);
    }
  }

  Future<void> guardarNaLista() async {
    final guardada = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: NB.cartao,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => AdicionarPorCodigo(codigoInicial: address.displayCode),
    );
    if (guardada != null && mounted) {
      setState(() => address = guardada);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Guardada em {0}.', [GrupoController.instance.caminho(guardada.grupoId)]))));
    }
  }

  Future<void> navegar() async {
    final url = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${address.latitude}%2C${address.longitude}');
    var abriu = false;
    try {
      abriu = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      abriu = false;
    }
    if (!abriu && mounted) {
      await mostrarErro(context, tr('Não foi possível abrir o mapa neste telemóvel. Confirma se tens o Google Maps ou um browser.'),
          titulo: tr('Navegação'));
    }
  }

  Future<void> copiarCodigo() async {
    await Clipboard.setData(ClipboardData(text: address.displayCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Código {0} copiado.', [address.displayCode]))));
  }

  void verFoto(Fotografia foto) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NB.raioGrande)),
        child: Stack(children: [
          InteractiveViewer(
            child: FotoRede(ApiService.fotoUrl(foto.url),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => SizedBox(height: 200, child: Center(child: Text(tr('Imagem indisponível'))))),
          ),
          Positioned(left: 12, bottom: 12, child: Etiqueta(tr(foto.categoria.nome), icone: foto.categoria.icone, tipo: TipoEtiqueta.realce)),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: NB.branco, foregroundColor: NB.pretoFixo),
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close),
            ),
          ),
        ]),
      ),
    );
  }

  // ---------- Peças ----------

  Widget _mapa({bool interativo = false}) => FlutterMap(
        options: MapOptions(
          initialCenter: ponto,
          initialZoom: 16,
          interactionOptions: InteractionOptions(flags: interativo ? InteractiveFlag.all : InteractiveFlag.none),
        ),
        children: [
          ...camadasMapa(),
          CircleLayer(circles: [
            CircleMarker(
              point: ponto,
              radius: 40,
              useRadiusInMeter: true,
              color: NB.vermelho.withAlpha(40),
              borderColor: NB.vermelho.withAlpha(110),
              borderStrokeWidth: 1,
            ),
          ]),
          MarkerLayer(markers: [
            Marker(point: ponto, width: 48, height: 48, alignment: Alignment.topCenter, child: const PinMapa(tamanho: 48)),
          ]),
        ],
      );

  Widget _topo() {
    final foto = address.fotografias.isEmpty ? null : address.fotografias.first;
    final topo = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 330 + topo,
      child: Stack(fit: StackFit.expand, children: [
        // Fotografia de capa (ou o mapa, se não houver fotos)
        if (foto != null)
          FotoRede(ApiService.fotoUrl(foto.url),
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => IgnorePointer(child: _mapa()))
        else if (address.pendente && address.photoPath != null)
          Image.file(File(address.photoPath!),
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => IgnorePointer(child: _mapa()))
        else
          IgnorePointer(child: _mapa()),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x99000000), Color(0x00000000), Color(0xCC240A0F)],
              stops: [0, .35, 1],
            ),
          ),
        ),
        Positioned(
          top: topo + 8,
          left: 12,
          right: 12,
          child: Row(children: [
            _BotaoTopo(icone: Icons.arrow_back, dica: tr('Voltar'), onTap: () => Navigator.maybePop(context)),
            const Spacer(),
            if (naLista)
              _BotaoTopo(
                icone: address.favorita ? Icons.star_rounded : Icons.star_outline_rounded,
                cor: address.favorita ? const Color(0xFFF4C20D) : NB.branco,
                dica: tr('Favorita'),
                onTap: estrela,
              ),
            if (address.minha && !address.pendente) ...[
              const SizedBox(width: 8),
              _BotaoTopo(icone: Icons.edit_outlined, dica: tr('Editar'), onTap: editar),
            ],
          ]),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 22,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (naLista && address.grupoId != null) ChipGrupo(grupoId: address.grupoId, claro: true),
              if (!address.minha) ...[
                if (naLista && address.grupoId != null) const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(99)),
                  child: Text(tr('De {0}', [address.ownerName ?? tr('outra pessoa')]), style: NB.legenda(cor: NB.branco, peso: FontWeight.w700)),
                ),
              ],
            ]),
            const SizedBox(height: 8),
            Text(address.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: NB.display(cor: NB.branco)),
            const SizedBox(height: 2),
            GestureDetector(
              onTap: copiarCodigo,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.tag, size: 16, color: Colors.white70),
                const SizedBox(width: 4),
                Text(address.displayCode, style: NB.corpoPequeno(cor: Colors.white70, peso: FontWeight.w600)),
                const SizedBox(width: 4),
                const Icon(Icons.copy_rounded, size: 14, color: Colors.white54),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _acoes() => Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: NB.cartao,
          borderRadius: BorderRadius.circular(NB.raioGrande),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          BotaoCircular(icone: Icons.navigation_rounded, texto: tr('Ir'), claro: false, onTap: navegar),
          if (address.minha && !address.pendente)
            BotaoCircular(
              icone: Icons.send_rounded,
              texto: tr('Partilhar'),
              claro: false,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartilharMoradaScreen(address: address))),
            ),
          if (naLista)
            BotaoCircular(icone: Icons.folder_open_rounded, texto: tr('Grupo'), claro: false, onTap: mover)
          else
            BotaoCircular(icone: Icons.bookmark_add_rounded, texto: tr('Guardar'), claro: false, onTap: guardarNaLista),
          BotaoCircular(icone: Icons.copy_rounded, texto: tr('Código'), claro: false, onTap: copiarCodigo),
        ]),
      );

  Widget _cartao({required Widget child}) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(NB.raioGrande)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final fotos = address.fotografias;
    return Scaffold(
      backgroundColor: NB.fundo,
      body: ListView(padding: EdgeInsets.zero, children: [
        _topo(),
        Transform.translate(
          offset: const Offset(0, -18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Aparecer(child: _acoes()),
              if (address.pendente)
                Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: MensagemEstado(
                      tr('Criada sem internet: está guardada no telemóvel e é enviada sozinha quando houver rede. Até lá não dá para partilhar nem editar.')),
                ),
              Aparecer(
                ordem: 1,
                child: _cartao(
                  child: Column(children: [
                    LinhaInfo(
                      icone: Icons.signpost_outlined,
                      rotulo: tr('Como chegar'),
                      valor: address.references.isEmpty ? tr('Sem referências locais.') : address.references,
                    ),
                    const Divider(),
                    FutureBuilder<EnderecoCurto?>(
                      future: GeocodificacaoService.endereco(ponto),
                      builder: (context, snap) => LinhaInfo(
                        icone: Icons.place_outlined,
                        rotulo: tr('Morada aproximada'),
                        valor: snap.connectionState == ConnectionState.waiting
                            ? tr('A procurar…')
                            : (snap.data?.toString() ?? tr('Sem morada escrita para este ponto')),
                      ),
                    ),
                    const Divider(),
                    LinhaInfo(
                      icone: Icons.location_on_outlined,
                      rotulo: tr('Coordenadas'),
                      valor: '${address.latitude.toStringAsFixed(6)}, ${address.longitude.toStringAsFixed(6)}',
                    ),
                    if (naLista) ...[
                      const Divider(),
                      LinhaInfo(
                        icone: Icons.account_tree_outlined,
                        rotulo: tr('Grupo'),
                        valor: GrupoController.instance.caminho(address.grupoId),
                        acao: TextButton(onPressed: mover, child: Text(tr('Mudar'))),
                      ),
                    ],
                  ]),
                ),
              ),
              const SizedBox(height: 22),
              Row(children: [
                Text(tr('Fotografias'), style: NB.titulo3()),
                const Spacer(),
                Etiqueta(tr('Privada'), icone: Icons.lock_outline, tipo: TipoEtiqueta.privado),
              ]),
              const SizedBox(height: 10),
              if (fotos.isEmpty)
                Text(tr('Esta morada não tem fotografias.'), style: NB.corpoPequeno())
              else
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: fotos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final foto = fotos[i];
                      return Aparecer(
                        ordem: i + 2,
                        child: Pressionavel(
                          child: GestureDetector(
                            onTap: () => verFoto(foto),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: SizedBox(
                                width: 190,
                                child: Stack(fit: StackFit.expand, children: [
                                  FotoRede(
                                    ApiService.fotoUrl(foto.url),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: NB.desativado,
                                      child: Icon(Icons.broken_image_outlined, color: NB.cinzento),
                                    ),
                                  ),
                                  Positioned(
                                    left: 8,
                                    bottom: 8,
                                    child: Etiqueta(tr(foto.categoria.nome), icone: foto.categoria.icone),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (fotos.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(tr('No mapa'), style: NB.titulo3()),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(NB.raioGrande),
                  child: SizedBox(height: 190, child: _mapa(interativo: true)),
                ),
              ],
              const SizedBox(height: 18),
              if (naLista)
                Center(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: NB.erro),
                    onPressed: eliminar,
                    icon: Icon(address.minha ? Icons.delete_outline : Icons.bookmark_remove_outlined, size: 18),
                    label: Text(address.minha ? tr('Eliminar morada') : tr('Retirar da minha lista')),
                  ),
                ),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _BotaoTopo extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback onTap;
  final Color cor;
  const _BotaoTopo({required this.icone, required this.dica, required this.onTap, this.cor = NB.branco});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: dica,
        child: Vidro(
          raio: 99,
          padding: EdgeInsets.zero,
          opacidade: .2,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(width: 44, height: 44, child: Icon(icone, color: cor)),
            ),
          ),
        ),
      );
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/address_controller.dart';
import '../models/morada.dart';
import '../services/geocodificacao_service.dart';
import '../services/localizacao_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../widgets/nabanda_logo.dart';
import 'detalhes_morada.dart';
import '../widgets/camadas_mapa.dart';
import '../i18n/traducoes.dart';

/// Mapa com a posição real do telemóvel, pesquisa de sítios, as moradas do utilizador
/// e o ponto escolhido. Em [modoEscolha] devolve o ponto escolhido (Navigator.pop).
class MapScreen extends StatefulWidget {
  final void Function(LatLng ponto)? onCreate;
  final VoidCallback? onBack;
  final LatLng? pontoInicial;
  final bool modoEscolha;

  /// Ecrã inicial: mostra o cabeçalho com o logótipo e o avatar.
  final bool inicio;
  final String? nomeUtilizador;
  final VoidCallback? onPerfil;

  const MapScreen({
    super.key,
    this.onCreate,
    this.onBack,
    this.pontoInicial,
    this.modoEscolha = false,
    this.inicio = false,
    this.nomeUtilizador,
    this.onPerfil,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final mapa = MapController();
  final pesquisa = TextEditingController();
  Position? posicao = LocalizacaoService.ultima;
  late LatLng? escolhido = widget.pontoInicial ?? LocalizacaoService.ultimaLatLng;
  EnderecoCurto? endereco;
  bool aProcurarEndereco = false;
  bool aProcurar = false;
  bool aPesquisar = false;
  bool mapaPronto = false;
  String? avisoGps;
  List<ResultadoPesquisa> resultados = [];
  StreamSubscription<Position>? acompanhamento;
  Timer? atraso;

  @override
  void initState() {
    super.initState();
    localizar(primeiraVez: true);
    carregarMoradas();
    if (escolhido != null) atualizarEndereco();
  }

  @override
  void dispose() {
    acompanhamento?.cancel();
    atraso?.cancel();
    pesquisa.dispose();
    mapa.dispose();
    super.dispose();
  }

  Future<void> carregarMoradas() async {
    if (widget.modoEscolha || AddressController.instance.addresses.isNotEmpty) return;
    try {
      await AddressController.instance.loadFromApi();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> localizar({bool primeiraVez = false}) async {
    setState(() {
      aProcurar = true;
      avisoGps = null;
    });
    try {
      final p = await LocalizacaoService.obter();
      if (!mounted) return;
      final ponto = LocalizacaoService.paraLatLng(p);
      final mover = !primeiraVez || widget.pontoInicial == null;
      setState(() => posicao = p);
      if (mover) escolher(ponto);
      acompanhamento ??= LocalizacaoService.acompanhar().listen(
        (nova) {
          if (mounted) setState(() => posicao = nova);
        },
        onError: (_) {},
      );
    } on ErroLocalizacao catch (e) {
      if (!mounted) return;
      setState(() => avisoGps = e.mensagem);
      if (!primeiraVez) {
        final abrir = e.abrirDefinicoes;
        await mostrarErro(context, e.mensagem,
            titulo: tr('Localização indisponível'),
            acao: abrir == null ? null : tr('Abrir definições'),
            aoCarregarAcao: abrir == null ? null : () => abrir());
      }
    } catch (_) {
      if (mounted) setState(() => avisoGps = tr('Não foi possível obter a localização.'));
    } finally {
      if (mounted) setState(() => aProcurar = false);
    }
  }

  /// Muda o ponto escolhido, centra o mapa e procura a morada por extenso.
  void escolher(LatLng ponto, {bool centrar = true}) {
    setState(() {
      escolhido = ponto;
      resultados = [];
    });
    if (centrar && mapaPronto) mapa.move(ponto, 17);
    atualizarEndereco();
  }

  void atualizarEndereco() {
    atraso?.cancel();
    final ponto = escolhido;
    if (ponto == null) return;
    setState(() => aProcurarEndereco = true);
    atraso = Timer(const Duration(milliseconds: 600), () async {
      final e = await GeocodificacaoService.endereco(ponto);
      if (!mounted || escolhido != ponto) return;
      setState(() {
        endereco = e;
        aProcurarEndereco = false;
      });
    });
  }

  Future<void> pesquisar(String texto) async {
    FocusScope.of(context).unfocus();
    if (texto.trim().length < 3) return;
    setState(() => aPesquisar = true);
    final lista = await GeocodificacaoService.pesquisar(texto);
    if (!mounted) return;
    setState(() {
      aPesquisar = false;
      resultados = lista;
    });
    if (lista.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Não encontrámos esse sítio em Portugal. Tenta outro nome.'))),
      );
    }
  }

  void confirmar() {
    final ponto = escolhido;
    if (ponto == null) return;
    if (widget.modoEscolha) {
      Navigator.pop(context, ponto);
    } else {
      widget.onCreate?.call(ponto);
    }
  }

  void voltar() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = posicao;
    final aqui = p == null ? null : LocalizacaoService.paraLatLng(p);
    final ponto = escolhido;
    final moradas = widget.modoEscolha ? const <Address>[] : AddressController.instance.addresses;
    final mostrarVoltar = widget.modoEscolha || widget.onBack != null;
    final topo = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Column(children: [
        if (widget.inicio)
          Container(
            color: NB.cartao,
            padding: EdgeInsets.fromLTRB(16, topo + 8, 8, 8),
            child: Row(children: [
              const NaBandaLogo(size: 36),
              const Spacer(),
              InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onPerfil,
                child: AvatarIniciais(nome: widget.nomeUtilizador, tamanho: 40),
              ),
              const SizedBox(width: NB.e8),
            ]),
          ),
        Expanded(
          child: Stack(children: [
            FlutterMap(
              mapController: mapa,
              options: MapOptions(
                initialCenter: ponto ?? aqui ?? LocalizacaoService.centroPadrao,
                initialZoom: (ponto ?? aqui) == null ? 13 : 17,
                onMapReady: () => mapaPronto = true,
                onTap: (_, toque) => escolher(toque, centrar: false),
              ),
              children: [
                ...camadasMapa(),
                if (p != null && aqui != null)
                  CircleLayer(circles: [
                    CircleMarker(
                      point: aqui,
                      radius: p.accuracy,
                      useRadiusInMeter: true,
                      color: NB.vermelho.withAlpha(30),
                      borderColor: NB.vermelho.withAlpha(110),
                      borderStrokeWidth: 1,
                    ),
                  ]),
                MarkerLayer(markers: [
                  for (final m in moradas)
                    Marker(
                      point: LatLng(m.latitude, m.longitude),
                      width: 34,
                      height: 34,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => AddressDetailScreen(address: m))),
                        child: Tooltip(message: m.name, child: PinMapa(tamanho: 34, cor: NB.vermelhoEscuro)),
                      ),
                    ),
                  if (aqui != null) Marker(point: aqui, width: 22, height: 22, child: const PontoAtual()),
                  if (ponto != null)
                    Marker(
                        point: ponto, width: 52, height: 52, alignment: Alignment.topCenter, child: const PinMapa(tamanho: 52)),
                ]),
                RichAttributionWidget(attributions: [
                  TextSourceAttribution(tr('© OpenStreetMap contributors')),
                  TextSourceAttribution(tr('Tiles © Esri')),
                ]),
              ],
            ),
            // Barra de pesquisa
            Positioned(
              left: 12,
              right: 12,
              top: (widget.inicio ? 0 : topo) + 12,
              child: Column(children: [
                Row(children: [
                  if (mostrarVoltar) ...[
                    _BotaoRedondo(icone: Icons.arrow_back, dica: tr('Voltar'), onTap: voltar),
                    const SizedBox(width: NB.e8),
                  ],
                  Expanded(
                    child: Material(
                      elevation: 3,
                      shadowColor: const Color(0x33000000),
                      borderRadius: BorderRadius.circular(NB.raioBotao),
                      child: TextField(
                        controller: pesquisa,
                        textInputAction: TextInputAction.search,
                        onSubmitted: pesquisar,
                        decoration: InputDecoration(
                          hintText: tr('Pesquisar localização'),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: aPesquisar
                              ? const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                                )
                              : IconButton(
                                  tooltip: tr('Pesquisar'),
                                  icon: const Icon(Icons.arrow_forward),
                                  onPressed: () => pesquisar(pesquisa.text),
                                ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(NB.raioBotao),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
                if (resultados.isNotEmpty)
                  Card(
                    margin: const EdgeInsets.only(top: NB.e8),
                    child: Column(children: [
                      for (final r in resultados)
                        ListTile(
                          leading: const Icon(Icons.place_outlined, color: NB.vermelho),
                          title: Text(r.nome, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: r.detalhe.isEmpty ? null : Text(r.detalhe, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () {
                            pesquisa.text = r.nome;
                            escolher(r.ponto);
                          },
                        ),
                    ]),
                  ),
              ]),
            ),
            // Botões do lado direito
            Positioned(
              right: 12,
              top: (widget.inicio ? 0 : topo) + 76,
              child: Column(children: [
                _BotaoRedondo(
                  icone: Icons.my_location,
                  dica: tr('A minha localização'),
                  onTap: aProcurar
                      ? null
                      : () {
                          if (aqui != null) {
                            escolher(aqui);
                          } else {
                            localizar();
                          }
                        },
                ),
              ]),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: EtiquetaGps(precisaoMetros: p?.accuracy, aProcurar: aProcurar),
            ),
          ]),
        ),
        // Painel "Localização selecionada"
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          decoration: BoxDecoration(
            color: NB.cartao,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, -2))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: NB.bordaCartao, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: NB.e12),
            Text(tr('Localização selecionada'), style: NB.legenda(cor: NB.preto, peso: FontWeight.w600)),
            const SizedBox(height: NB.e4),
            if (ponto == null)
              Text(avisoGps ?? tr('Toca no mapa para escolher o ponto.'),
                  style: NB.corpoPequeno(cor: avisoGps == null ? NB.cinzento : NB.erro))
            else ...[
              Text(
                aProcurarEndereco && endereco == null ? tr('A procurar a morada…') : (endereco?.linha1 ?? tr('Ponto no mapa')),
                style: NB.titulo3(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if ((endereco?.linha2 ?? '').isNotEmpty)
                Text(endereco!.linha2, style: NB.corpoPequeno(), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: NB.e4),
              Row(children: [
                Icon(Icons.gps_fixed, size: 14, color: NB.cinzento),
                const SizedBox(width: 6),
                Text('${ponto.latitude.toStringAsFixed(5)}, ${ponto.longitude.toStringAsFixed(5)}',
                    style: NB.legenda()),
              ]),
            ],
            const SizedBox(height: 2),
            Text(tr('Toca no mapa para pôr o pin exatamente na entrada.'), style: NB.legenda()),
            const SizedBox(height: NB.e12),
            PrimaryActionButton(
              label: widget.modoEscolha || widget.inicio ? tr('Confirmar localização') : tr('Criar morada aqui'),
              icon: Icons.check,
              seta: true,
              onPressed: ponto == null ? null : confirmar,
            ),
          ]),
        ),
      ]),
    );
  }
}

class _BotaoRedondo extends StatelessWidget {
  final IconData icone;
  final String dica;
  final VoidCallback? onTap;
  const _BotaoRedondo({required this.icone, required this.dica, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: NB.cartao,
        elevation: 3,
        shadowColor: const Color(0x33000000),
        shape: const CircleBorder(),
        child: IconButton(tooltip: dica, icon: Icon(icone), onPressed: onTap),
      );
}

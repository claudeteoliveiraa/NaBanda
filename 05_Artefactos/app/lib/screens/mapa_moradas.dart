import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/address_controller.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../services/localizacao_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import 'detalhes_morada.dart';
import '../widgets/foto_rede.dart';
import '../widgets/camadas_mapa.dart';
import '../i18n/traducoes.dart';

/// Separador "Mapa": todas as moradas do utilizador no mapa, com cartões para deslizar.
class MapaMoradasScreen extends StatefulWidget {
  final VoidCallback onCreate;
  final VoidCallback? onBack;
  const MapaMoradasScreen({super.key, required this.onCreate, this.onBack});

  @override
  State<MapaMoradasScreen> createState() => _MapaMoradasScreenState();
}

class _MapaMoradasScreenState extends State<MapaMoradasScreen> {
  final mapa = MapController();
  final paginas = PageController(viewportFraction: .86);
  Position? posicao = LocalizacaoService.ultima;
  bool aCarregar = AddressController.instance.addresses.isEmpty;
  bool mapaPronto = false;
  int atual = 0;

  List<Address> get moradas => AddressController.instance.addresses;

  @override
  void initState() {
    super.initState();
    LocalizacaoService.obterSemPedir().then((p) {
      if (mounted && p != null) setState(() => posicao = p);
    });
    if (aCarregar) {
      AddressController.instance.loadFromApi().catchError((_) {}).whenComplete(() {
        if (!mounted) return;
        setState(() => aCarregar = false);
        enquadrar();
      });
    }
  }

  @override
  void dispose() {
    paginas.dispose();
    mapa.dispose();
    super.dispose();
  }

  LatLng ponto(Address m) => LatLng(m.latitude, m.longitude);

  /// Mostra todas as moradas no ecrã.
  void enquadrar() {
    if (!mapaPronto || moradas.isEmpty) return;
    if (moradas.length == 1) {
      mapa.move(ponto(moradas.first), 16);
      return;
    }
    mapa.fitCamera(CameraFit.coordinates(
      coordinates: moradas.map(ponto).toList(),
      padding: const EdgeInsets.fromLTRB(48, 120, 48, 200),
    ));
  }

  void irPara(int i) {
    if (i < 0 || i >= moradas.length) return;
    setState(() => atual = i);
    if (mapaPronto) mapa.move(ponto(moradas[i]), 17);
  }

  void abrir(Address m) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => AddressDetailScreen(address: m)));

  @override
  Widget build(BuildContext context) {
    final p = posicao;
    final aqui = p == null ? null : LocalizacaoService.paraLatLng(p);
    final lista = moradas;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : IconButton(tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
        title: Text(tr('Mapa')),
        actions: [
          IconButton(tooltip: tr('Ver todas'), icon: const Icon(Icons.zoom_out_map), onPressed: enquadrar),
          IconButton(
            tooltip: tr('A minha localização'),
            icon: const Icon(Icons.my_location),
            onPressed: aqui == null || !mapaPronto ? null : () => mapa.move(aqui, 16),
          ),
        ],
      ),
      body: Stack(children: [
        FlutterMap(
          mapController: mapa,
          options: MapOptions(
            initialCenter: lista.isNotEmpty ? ponto(lista.first) : (aqui ?? LocalizacaoService.centroPadrao),
            initialZoom: 13,
            onMapReady: () {
              mapaPronto = true;
              enquadrar();
            },
          ),
          children: [
            ...camadasMapa(),
            MarkerLayer(markers: [
              if (aqui != null) Marker(point: aqui, width: 22, height: 22, child: const PontoAtual()),
              for (var i = 0; i < lista.length; i++)
                Marker(
                  point: ponto(lista[i]),
                  width: i == atual ? 52 : 38,
                  height: i == atual ? 52 : 38,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () {
                      paginas.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                      irPara(i);
                    },
                    child: PinMapa(tamanho: i == atual ? 52 : 38, cor: i == atual ? NB.vermelho : NB.vermelhoEscuro),
                  ),
                ),
            ]),
            RichAttributionWidget(attributions: [
              TextSourceAttribution(tr('© OpenStreetMap contributors')),
              TextSourceAttribution(tr('Tiles © Esri')),
            ]),
          ],
        ),
        Positioned(
          left: 12,
          top: 12,
          child: Etiqueta(
            aCarregar ? tr('A carregar…') : (lista.length == 1 ? tr('1 morada') : tr('{0} moradas', [lista.length])),
            icone: Icons.location_on_outlined,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          height: 120,
          child: lista.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Card(
                    child: InkWell(
                      onTap: widget.onCreate,
                      borderRadius: BorderRadius.circular(NB.raioCartao),
                      child: Center(
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.add_location_alt_outlined, color: NB.vermelho),
                          const SizedBox(width: NB.e8),
                          Text(aCarregar ? tr('A carregar as tuas moradas…') : tr('Ainda não tens moradas. Cria a primeira!'),
                              style: NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                )
              : PageView.builder(
                  controller: paginas,
                  itemCount: lista.length,
                  onPageChanged: irPara,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _CartaoMapa(morada: lista[i], aoAbrir: () => abrir(lista[i])),
                  ),
                ),
        ),
      ]),
    );
  }
}

class _CartaoMapa extends StatelessWidget {
  final Address morada;
  final VoidCallback aoAbrir;
  const _CartaoMapa({required this.morada, required this.aoAbrir});

  @override
  Widget build(BuildContext context) {
    final foto = morada.fotografias.isEmpty ? null : morada.fotografias.first;
    final semFoto = Container(color: NB.tinta, child: const Icon(Icons.home_outlined, color: NB.vermelho, size: 30));
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoAbrir,
        child: Row(children: [
          SizedBox(
            width: 110,
            height: double.infinity,
            child: foto == null
                ? semFoto
                : FotoRede(ApiService.fotoUrl(foto.url), fit: BoxFit.cover, errorBuilder: (_, __, ___) => semFoto),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(NB.e12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(morada.name, style: NB.titulo3(), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(morada.references, style: NB.corpoPequeno(), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.tag, size: 14, color: NB.vermelho),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(morada.displayCode,
                        style: NB.legenda(cor: NB.preto, peso: FontWeight.w600), overflow: TextOverflow.ellipsis),
                  ),
                  Icon(Icons.chevron_right, color: NB.cinzento),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

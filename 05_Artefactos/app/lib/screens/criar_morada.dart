import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/address_controller.dart';
import '../models/fotografia.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../services/geocodificacao_service.dart';
import '../services/localizacao_service.dart';
import '../services/estatistica_gps.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/grupos_ui.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import 'mapa.dart';
import '../widgets/camadas_mapa.dart';
import '../i18n/traducoes.dart';

class CreateAddressScreen extends StatefulWidget {
  /// Ponto escolhido no Mapa (opcional). Sem ele, usa o GPS do telemóvel.
  final LatLng? pontoInicial;
  const CreateAddressScreen({super.key, this.pontoInicial});

  @override
  State<CreateAddressScreen> createState() => _CreateAddressScreenState();
}

class _CreateAddressScreenState extends State<CreateAddressScreen> {
  static const int maxFotos = 6;

  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final references = TextEditingController();
  final picker = ImagePicker();
  final List<FotoNova> fotos = [];
  int? grupo;
  EnderecoCurto? endereco;

  LatLng? ponto;
  double? precisaoGps;
  AnaliseGps? analiseGps; // estatística + Monte Carlo das leituras do GPS
  int leiturasFeitas = 0;
  bool pontoAjustado = false;
  Map<String, String> errosServidor = {};
  bool tentouGuardar = false;
  bool saving = false;
  bool aObterGps = false;
  String? avisoGps;

  @override
  void initState() {
    super.initState();
    if (widget.pontoInicial != null) {
      ponto = widget.pontoInicial;
      pontoAjustado = true;
      precisaoGps = LocalizacaoService.ultima?.accuracy;
      procurarEndereco();
    } else {
      // Sem ponto do Mapa: pede logo a posição ao GPS do telemóvel.
      WidgetsBinding.instance.addPostFrameCallback((_) => obterLocalizacao(silencioso: true));
    }
  }

  @override
  void dispose() {
    name.dispose();
    references.dispose();
    super.dispose();
  }

  bool get temDados =>
      name.text.trim().isNotEmpty || references.text.trim().isNotEmpty || fotos.isNotEmpty;

  void revalidar() {
    if (tentouGuardar) formKey.currentState?.validate();
  }

  // ---------------- GPS ----------------

  Future<void> obterLocalizacao({bool silencioso = false}) async {
    if (aObterGps) return;
    setState(() {
      aObterGps = true;
      avisoGps = null;
    });
    try {
      // Várias leituras → média, desvio padrão, outliers e raio 95 % por Monte Carlo
      setState(() => leiturasFeitas = 0);
      final leituras = await LocalizacaoService.obterLeituras(
        aoLer: (n) {
          if (mounted) setState(() => leiturasFeitas = n);
        },
      );
      final analise = EstatisticaGps.analisar(leituras);
      if (!mounted) return;
      final novo = LatLng(analise.latitude, analise.longitude);
      setState(() {
        ponto = novo;
        analiseGps = analise;
        precisaoGps = analise.raio95MonteCarlo;
        pontoAjustado = false;
        errosServidor.remove('latitude');
        errosServidor.remove('longitude');
      });
      procurarEndereco();
      revalidar();
    } on ErroLocalizacao catch (e) {
      if (!mounted) return;
      setState(() => avisoGps = e.mensagem);
      if (!silencioso) {
        final abrir = e.abrirDefinicoes;
        await mostrarErro(context, e.mensagem,
            titulo: tr('Localização indisponível'),
            acao: abrir == null ? null : tr('Abrir definições'),
            aoCarregarAcao: abrir == null ? null : () => abrir());
      }
    } catch (_) {
      if (mounted) setState(() => avisoGps = tr('Não foi possível obter a localização do telemóvel.'));
    } finally {
      if (mounted) setState(() => aObterGps = false);
    }
  }

  Future<void> procurarEndereco() async {
    final p = ponto;
    if (p == null) return;
    setState(() => endereco = null);
    final e = await GeocodificacaoService.endereco(p);
    if (mounted && ponto == p) setState(() => endereco = e);
  }

  /// Abre o mapa em ecrã inteiro para escolher/ajustar o ponto.
  Future<void> alterarLocalizacao() async {
    final novo = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => MapScreen(modoEscolha: true, pontoInicial: ponto)),
    );
    if (novo == null || !mounted) return;
    setState(() {
      ponto = novo;
      pontoAjustado = true;
      errosServidor.remove('latitude');
      errosServidor.remove('longitude');
    });
    procurarEndereco();
    revalidar();
  }

  // ---------------- Fotografias ----------------

  void mostrarOpcoesFoto() {
    if (fotos.length >= maxFotos) {
      mostrarErro(context, tr('Podes adicionar no máximo {0} fotografias.', [maxFotos]), titulo: tr('Fotografias'));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(tr('Tirar fotografia')),
            onTap: () {
              Navigator.pop(sheetContext);
              adicionarFoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(tr('Escolher da galeria')),
            onTap: () {
              Navigator.pop(sheetContext);
              adicionarFoto(ImageSource.gallery);
            },
          ),
          const SizedBox(height: NB.e8),
        ]),
      ),
    );
  }

  Future<void> adicionarFoto(ImageSource origem) async {
    try {
      final XFile? foto = await picker.pickImage(source: origem, imageQuality: 75, maxWidth: 1600);
      if (foto == null || !mounted) return;
      final categoria = await escolherCategoria();
      if (!mounted) return;
      setState(() {
        fotos.add(FotoNova(foto.path, categoria));
        errosServidor.remove('fotos');
      });
      revalidar();
    } catch (_) {
      if (!mounted) return;
      await mostrarErro(
        context,
        tr('Não foi possível abrir {0}. Verifica as permissões do telemóvel.', [origem == ImageSource.camera ? tr('a câmara') : tr('a galeria')]),
        titulo: tr('Fotografia'),
      );
    }
  }

  Future<CategoriaFoto?> escolherCategoria({CategoriaFoto? atual}) {
    return showModalBottomSheet<CategoriaFoto>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(tr('O que mostra esta fotografia?'), style: NB.titulo1()),
            const SizedBox(height: NB.e4),
            Text(tr('Ajuda quem chega a reconhecer o sítio.'), style: NB.corpoPequeno()),
            const SizedBox(height: NB.e16),
            Wrap(spacing: NB.e8, runSpacing: NB.e8, children: [
              for (final c in CategoriaFoto.values)
                ChoiceChip(
                  avatar: c == atual ? null : Icon(c.icone, size: 18),
                  label: Text(tr(c.nome)),
                  selected: c == atual,
                  onSelected: (_) => Navigator.pop(ctx, c),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> mudarCategoria(FotoNova foto) async {
    final c = await escolherCategoria(atual: foto.categoria);
    if (c == null || !mounted) return;
    setState(() => foto.categoria = c);
    revalidar();
  }

  void removerFoto(FotoNova foto) {
    setState(() => fotos.remove(foto));
    revalidar();
  }

  // ---------------- Validação ----------------

  String? validarNome(String? v) {
    if (v == null || v.trim().length < 2) return tr('Dá um nome à morada para continuar (mín. 2 letras).');
    return errosServidor['nome'];
  }

  String? validarReferencias(String? v) {
    if (v == null || v.trim().length < 3) return tr('Indica pelo menos um ponto de referência (ex.: portão azul).');
    return errosServidor['referencias'];
  }

  String? validarLocalizacao() {
    if (ponto == null) return tr('Usa o GPS ou toca no mapa para marcar a entrada.');
    return errosServidor['latitude'] ?? errosServidor['longitude'];
  }

  String? validarFotos() {
    if (fotos.isEmpty) return tr('Adiciona pelo menos uma fotografia (de preferência da entrada).');
    if (fotos.any((f) => f.categoria == null)) return tr('Escolhe a categoria de cada fotografia.');
    return errosServidor['fotos'];
  }

  // ---------------- Guardar ----------------

  Future<void> save() async {
    if (saving) return;
    setState(() {
      tentouGuardar = true;
      errosServidor = {};
    });
    if (!formKey.currentState!.validate()) {
      await mostrarErro(context,
          tr('Há campos obrigatórios em falta ou inválidos. Corrige os campos assinalados a vermelho.'),
          titulo: tr('Verifica o formulário'));
      return;
    }

    setState(() => saving = true);
    try {
      final address = await AddressController.instance.create(
        name: name.text.trim(),
        references: references.text.trim(),
        latitude: ponto!.latitude,
        longitude: ponto!.longitude,
        fotos: List.of(fotos),
        grupo: grupo,
      );
      if (!mounted) return;
      Navigator.pop<Address>(context, address);
    } on ApiException catch (e) {
      if (!mounted || e.status == 401) return; // sessão terminou: a app volta ao login
      setState(() => errosServidor = e.campos);
      formKey.currentState!.validate();
      await mostrarErro(context, e, titulo: tr('Não foi possível guardar'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e, titulo: tr('Não foi possível guardar'));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> voltar() async {
    if (saving) return;
    if (!temDados) {
      Navigator.pop(context);
      return;
    }
    final sair = await perguntar(context,
        titulo: tr('Sair sem guardar?'),
        mensagem: tr('Os dados desta morada vão perder-se.'),
        sim: tr('Sair'),
        nao: tr('Continuar a editar'));
    if (sair && mounted) Navigator.pop(context);
  }

  // ---------------- Ecrã ----------------

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) voltar();
        },
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: voltar),
            title: Text(tr('Criar morada')),
          ),
          body: Form(
            key: formKey,
            autovalidateMode: tentouGuardar ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
              Text(tr('Os campos com * são obrigatórios.'), style: NB.legenda()),
              const SizedBox(height: NB.e16),
              _seccaoLocalizacao(),
              const SizedBox(height: NB.e24),
              CampoTexto(
                rotulo: tr('Nome da morada *'),
                icone: Icons.home_outlined,
                controller: name,
                dica: tr('Ex.: Casa, Trabalho, Loja'),
                textCapitalization: TextCapitalization.sentences,
                validator: validarNome,
                onChanged: (_) => errosServidor.remove('nome'),
              ),
              const SizedBox(height: NB.e24),
              CampoTexto(
                rotulo: tr('Referências locais *'),
                icone: Icons.signpost_outlined,
                controller: references,
                dica: tr('Ex.: junto à farmácia, portão azul, 2.º à direita'),
                ajuda: tr('Ajuda quem te visita a encontrar a entrada.'),
                minLines: 3,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                validator: validarReferencias,
                onChanged: (_) => errosServidor.remove('referencias'),
              ),
              const SizedBox(height: NB.e24),
              _seccaoFotos(),
              const SizedBox(height: NB.e24),
              _rotulo(tr('Grupo'), errosServidor['grupo'] != null),
              const SizedBox(height: 2),
              Text(tr('Onde queres guardar esta morada? (podes mudar depois)'), style: NB.legenda()),
              const SizedBox(height: NB.e8),
              SeletorGrupo(valor: grupo, onChanged: (v) => setState(() {
                grupo = v;
                errosServidor.remove('grupo');
              })),
              if (errosServidor['grupo'] != null) _textoErro(errosServidor['grupo']!),
              const SizedBox(height: NB.e32),
              PrimaryActionButton(
                label: tr('Guardar morada'),
                icon: Icons.check,
                seta: true,
                onPressed: save,
                aCarregar: saving,
                textoACarregar: tr('A guardar…'),
              ),
              const SizedBox(height: NB.e12),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: saving ? null : voltar,
                  icon: const Icon(Icons.arrow_back),
                  label: Text(tr('Voltar')),
                ),
              ),
            ]),
          ),
        ),
      );

  /// Rótulo de secção com erro a vermelho.
  Widget _rotulo(String texto, bool erro) => RotuloCampo(texto, erro: erro);

  Widget _textoErro(String texto) => Padding(
        padding: const EdgeInsets.only(top: NB.e8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.warning_amber_rounded, size: 16, color: NB.erro),
          const SizedBox(width: 6),
          Expanded(child: Text(texto, style: NB.legenda(cor: NB.erro, peso: FontWeight.w600))),
        ]),
      );

  Widget _seccaoLocalizacao() => FormField<LatLng>(
        validator: (_) => validarLocalizacao(),
        builder: (state) {
          final erro = state.hasError;
          final p = ponto;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _rotulo(tr('Localização *'), erro),
            const SizedBox(height: NB.e8),
            if (p == null)
              CaixaTracejada(
                erro: erro,
                altura: 96,
                onTap: aObterGps ? null : alterarLocalizacao,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  aObterGps
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                      : const Icon(Icons.add_location_alt_outlined, color: NB.vermelho, size: 28),
                  const SizedBox(height: 6),
                  Text(aObterGps ? tr('A procurar GPS…') : tr('Escolher localização no mapa'),
                      style: NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
                  if (avisoGps != null && !aObterGps)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: Text(avisoGps!, textAlign: TextAlign.center, maxLines: 2, style: NB.legenda()),
                    ),
                ]),
              )
            else
              Container(
                padding: const EdgeInsets.all(NB.e12),
                decoration: BoxDecoration(
                  color: NB.cartao,
                  borderRadius: BorderRadius.circular(NB.raioCartao),
                  border: Border.all(color: erro ? NB.erro : NB.bordaCartao, width: erro ? 2 : 1),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Mini-mapa com o pin
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 92,
                      height: 92,
                      child: IgnorePointer(
                        child: FlutterMap(
                          key: ValueKey(p),
                          options: MapOptions(
                            initialCenter: p,
                            initialZoom: 16,
                            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                          ),
                          children: [
                            ...camadasMapa(),
                            CircleLayer(circles: [
                              CircleMarker(
                                point: p,
                                radius: 16,
                                color: NB.vermelho.withAlpha(45),
                                borderColor: NB.vermelho.withAlpha(110),
                                borderStrokeWidth: 1,
                              ),
                            ]),
                            MarkerLayer(markers: [
                              Marker(point: p, width: 30, height: 30, alignment: Alignment.topCenter, child: const PinMapa(tamanho: 30)),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: NB.e12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(endereco?.linha1 ?? tr('Ponto no mapa'),
                          style: NB.titulo3(), maxLines: 2, overflow: TextOverflow.ellipsis),
                      if ((endereco?.linha2 ?? '').isNotEmpty)
                        Text(endereco!.linha2, style: NB.corpoPequeno(), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(Icons.gps_fixed, size: 13, color: NB.cinzento),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}',
                              style: NB.legenda(), overflow: TextOverflow.ellipsis),
                        ),
                      ]),
                      const SizedBox(height: NB.e8),
                      Wrap(spacing: NB.e8, runSpacing: NB.e8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        if (pontoAjustado)
                          Etiqueta(tr('Ajustado no mapa'), icone: Icons.touch_app_outlined)
                        else
                          EtiquetaGps(precisaoMetros: precisaoGps, aProcurar: aObterGps, leituras: leiturasFeitas),
                        if (!pontoAjustado && !aObterGps && analiseGps != null)
                          SizedBox(
                            height: 36,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                              onPressed: () => mostrarCalculoGps(context, analiseGps!),
                              icon: const Icon(Icons.functions_rounded, size: 16),
                              label: Text(tr('Como foi calculado')),
                            ),
                          ),
                        SizedBox(
                          height: 36,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              side: BorderSide(color: NB.bordaCartao, width: 1.5),
                              textStyle: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600),
                            ),
                            onPressed: alterarLocalizacao,
                            icon: const Icon(Icons.near_me_outlined, size: 16),
                            label: Text(tr('Alterar')),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ]),
              ),
            if (p != null && !aObterGps)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => obterLocalizacao(),
                  icon: const Icon(Icons.my_location, size: 18),
                  label: Text(tr('Usar o meu GPS')),
                ),
              ),
            if (erro) _textoErro(state.errorText!),
          ]);
        },
      );

  Widget _seccaoFotos() => FormField<int>(
        validator: (_) => validarFotos(),
        builder: (state) {
          final erro = state.hasError;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _rotulo(tr('Fotografias * ({0}/{1})', [fotos.length, maxFotos]), erro),
            const SizedBox(height: 2),
            Text(tr('Adiciona fotografias da entrada e de pontos de referência. Toca na etiqueta para mudar a categoria.'),
                style: NB.legenda()),
            const SizedBox(height: NB.e12),
            if (fotos.isNotEmpty) ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: NB.e8,
                crossAxisSpacing: NB.e8,
                childAspectRatio: 4 / 3,
                children: [
                  for (final foto in fotos)
                    _MosaicoFoto(
                      foto: foto,
                      semCategoriaAssinalar: tentouGuardar && foto.categoria == null,
                      aoMudarCategoria: () => mudarCategoria(foto),
                      aoRemover: () => removerFoto(foto),
                    ),
                ],
              ),
              const SizedBox(height: NB.e8),
            ],
            if (fotos.length < maxFotos)
              CaixaTracejada(
                erro: erro && fotos.isEmpty,
                onTap: mostrarOpcoesFoto,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.photo_camera, color: NB.vermelho),
                  const SizedBox(width: NB.e8),
                  Text(fotos.isEmpty ? tr('Adicionar fotografias') : tr('Adicionar mais fotografias'),
                      style: NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
                ]),
              ),
            if (erro) _textoErro(state.errorText!),
          ]);
        },
      );
}

/// Fotografia escolhida, com a categoria por cima e botão para remover.
class _MosaicoFoto extends StatelessWidget {
  final FotoNova foto;
  final bool semCategoriaAssinalar;
  final VoidCallback aoMudarCategoria;
  final VoidCallback aoRemover;

  const _MosaicoFoto({
    required this.foto,
    required this.semCategoriaAssinalar,
    required this.aoMudarCategoria,
    required this.aoRemover,
  });

  @override
  Widget build(BuildContext context) {
    final categoria = foto.categoria;
    return ClipRRect(
      borderRadius: BorderRadius.circular(NB.raioCartao),
      child: Stack(fit: StackFit.expand, children: [
        Image.file(File(foto.caminho),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: NB.desativado, child: const Icon(Icons.broken_image_outlined))),
        if (semCategoriaAssinalar)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: NB.erro, width: 3),
              borderRadius: BorderRadius.circular(NB.raioCartao),
            ),
          ),
        Positioned(
          top: 6,
          right: 6,
          child: Material(
            color: NB.cartao,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: aoRemover,
              child: Padding(
                padding: EdgeInsets.all(5),
                child: Icon(Icons.close, size: 18, color: NB.preto),
              ),
            ),
          ),
        ),
        Positioned(
          left: 6,
          bottom: 6,
          right: 6,
          child: Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: aoMudarCategoria,
              child: categoria == null
                  ? Etiqueta(semCategoriaAssinalar ? tr('Escolher categoria *') : tr('Escolher categoria'),
                      icone: Icons.label_outline,
                      tipo: semCategoriaAssinalar ? TipoEtiqueta.erro : TipoEtiqueta.neutro)
                  : Etiqueta(tr(categoria.nome), icone: categoria.icone, tipo: TipoEtiqueta.neutro),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Mostra os cálculos da precisão (Matemática Discreta: estatística + Monte Carlo).
void mostrarCalculoGps(BuildContext context, AnaliseGps a) {
  String m(double v) => '${v.toStringAsFixed(1)} m';
  Widget linha(String rotulo, String valor, {bool destaque = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(rotulo, style: NB.corpoPequeno())),
          Text(valor, style: NB.corpo(cor: destaque ? NB.vermelho : NB.preto, peso: FontWeight.w700)),
        ]),
      );
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: NB.cartao,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('Precisão da localização'), style: NB.titulo2()),
          const SizedBox(height: 4),
          Text(tr('Em vez de confiar numa só leitura, o NaBanda mede várias vezes e usa estatística para encontrar o ponto mais provável da entrada.'),
              style: NB.corpoPequeno()),
          const SizedBox(height: 12),
          linha(tr('Leituras do GPS usadas'), '${a.leituras}'),
          linha(tr('Leituras descartadas (outliers)'), '${a.descartadas}'),
          linha(tr('Desvio padrão entre leituras'), m(a.desvioPadrao)),
          linha(tr('Precisão média indicada pelo GPS'), m(a.precisaoMediaGps)),
          linha(tr('Simulações de Monte Carlo'), '${a.simulacoes}'),
          linha(tr('Raio de confiança 95 % (Monte Carlo)'), m(a.raio95MonteCarlo), destaque: true),
          linha(tr('Confirmação pela fórmula exata'), m(a.raio95Formula)),
          const SizedBox(height: 8),
          MensagemEstado(tr('Em 95 % dos casos, a entrada está a menos de {0} deste ponto.', [m(a.raio95MonteCarlo)])),
        ]),
      ),
    ),
  );
}

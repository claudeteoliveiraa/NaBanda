import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/address_controller.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../services/geocodificacao_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../widgets/grupos_ui.dart';
import 'mapa.dart';
import '../i18n/traducoes.dart';

/// Editar nome, referências e localização de uma morada. Devolve a morada atualizada.
class EditarMoradaScreen extends StatefulWidget {
  final Address address;
  const EditarMoradaScreen({super.key, required this.address});

  @override
  State<EditarMoradaScreen> createState() => _EditarMoradaScreenState();
}

class _EditarMoradaScreenState extends State<EditarMoradaScreen> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.address.name);
  late final references = TextEditingController(text: widget.address.references);
  late LatLng ponto = LatLng(widget.address.latitude, widget.address.longitude);
  bool pontoMudou = false;
  late int? grupo = widget.address.grupoId;
  EnderecoCurto? endereco;
  bool aGuardar = false;
  bool tentou = false;
  Map<String, String> errosServidor = {};

  @override
  void initState() {
    super.initState();
    procurarEndereco();
  }

  @override
  void dispose() {
    name.dispose();
    references.dispose();
    super.dispose();
  }

  Future<void> procurarEndereco() async {
    final p = ponto;
    final e = await GeocodificacaoService.endereco(p);
    if (mounted && p == ponto) setState(() => endereco = e);
  }

  Future<void> alterarLocalizacao() async {
    final novo = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => MapScreen(modoEscolha: true, pontoInicial: ponto)),
    );
    if (novo == null || !mounted) return;
    setState(() {
      ponto = novo;
      pontoMudou = true;
      endereco = null;
    });
    procurarEndereco();
  }

  String? validarNome(String? v) {
    if (v == null || v.trim().length < 2) return tr('Dá um nome à morada para continuar (mín. 2 letras).');
    return errosServidor['nome'];
  }

  String? validarReferencias(String? v) {
    if (v == null || v.trim().length < 3) return tr('Indica pelo menos um ponto de referência.');
    return errosServidor['referencias'];
  }

  Future<void> guardar() async {
    if (aGuardar) return;
    setState(() {
      tentou = true;
      errosServidor = {};
    });
    if (!formKey.currentState!.validate()) return;
    setState(() => aGuardar = true);
    try {
      final nova = await AddressController.instance.atualizar(
        widget.address,
        name: name.text.trim(),
        references: references.text.trim(),
        latitude: pontoMudou ? ponto.latitude : null,
        longitude: pontoMudou ? ponto.longitude : null,
        mudarGrupo: grupo != widget.address.grupoId,
        grupo: grupo,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Alterações guardadas.'))));
      Navigator.pop(context, nova);
    } on ApiException catch (e) {
      if (!mounted || e.status == 401) return;
      setState(() => errosServidor = e.campos);
      formKey.currentState!.validate();
      await mostrarErro(context, e, titulo: tr('Não foi possível guardar'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e, titulo: tr('Não foi possível guardar'));
    } finally {
      if (mounted) setState(() => aGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NB.fundo,
        appBar: AppBar(
          backgroundColor: NB.fundo,
          leading: IconButton(
              tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
          title: Text(tr('Editar morada')),
        ),
        body: Form(
          key: formKey,
          autovalidateMode: tentou ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            RotuloCampo(tr('Localização *')),
            const SizedBox(height: NB.e8),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                leading: const PinMapa(tamanho: 36),
                title: Text(endereco?.linha1 ?? tr('Ponto no mapa'), style: NB.titulo3()),
                subtitle: Text(
                  '${endereco?.linha2.isNotEmpty == true ? '${endereco!.linha2}\n' : ''}'
                  '${ponto.latitude.toStringAsFixed(5)}, ${ponto.longitude.toStringAsFixed(5)}'
                  '${pontoMudou ? tr(' · alterado') : ''}',
                ),
                isThreeLine: endereco?.linha2.isNotEmpty == true,
                trailing: TextButton.icon(
                  onPressed: alterarLocalizacao,
                  icon: const Icon(Icons.near_me_outlined, size: 18),
                  label: Text(tr('Alterar')),
                ),
              ),
            ),
            const SizedBox(height: NB.e16),
            CampoTexto(
              rotulo: tr('Nome da morada *'),
              icone: Icons.home_outlined,
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              validator: validarNome,
              onChanged: (_) => errosServidor.remove('nome'),
            ),
            const SizedBox(height: NB.e16),
            CampoTexto(
              rotulo: tr('Referências locais *'),
              icone: Icons.signpost_outlined,
              controller: references,
              minLines: 3,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              validator: validarReferencias,
              onChanged: (_) => errosServidor.remove('referencias'),
            ),
            const SizedBox(height: NB.e16),
            RotuloCampo(tr('Grupo')),
            const SizedBox(height: NB.e8),
            SeletorGrupo(valor: grupo, onChanged: (v) => setState(() => grupo = v)),
            if (errosServidor['grupo'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(errosServidor['grupo']!, style: NB.legenda(cor: NB.erro)),
              ),
            const SizedBox(height: NB.e16),
            MensagemEstado(tr('As fotografias e o código da morada mantêm-se.')),
            const SizedBox(height: NB.e32),
            PrimaryActionButton(
              label: tr('Guardar alterações'),
              icon: Icons.check,
              seta: true,
              onPressed: guardar,
              aCarregar: aGuardar,
              textoACarregar: tr('A guardar…'),
            ),
            const SizedBox(height: NB.e12),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: aGuardar ? null : () => Navigator.maybePop(context),
                child: Text(tr('Cancelar')),
              ),
            ),
          ]),
        ),
      );
}

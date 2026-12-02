import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'inicio.dart';
import 'mapa.dart';
import 'moradas_guardadas.dart';
import 'perfil.dart';
import 'criar_morada.dart';
import 'detalhes_morada.dart';
import '../models/morada.dart';
import '../controllers/address_controller.dart';
import '../controllers/session_controller.dart';
import '../services/ligacoes_app.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../i18n/traducoes.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selected = 0;
  final session = SessionController.instance;

  @override
  void initState() {
    super.initState();
    // Deep links: se a app foi aberta por um link (nabanda://morada/...), abre essa morada.
    LigacoesApp.instance.addListener(abrirLinkPendente);
    WidgetsBinding.instance.addPostFrameCallback((_) => abrirLinkPendente());
  }

  @override
  void dispose() {
    LigacoesApp.instance.removeListener(abrirLinkPendente);
    super.dispose();
  }

  Future<void> abrirLinkPendente() async {
    if (!mounted) return;
    final codigo = LigacoesApp.instance.tirarPendente();
    if (codigo == null) return;
    try {
      final a = await AddressController.instance.procurarPorCodigo(codigo);
      if (!mounted) return;
      if (a == null) {
        await mostrarErro(context, tr('Este link não corresponde a nenhuma morada NaBanda (ou já expirou).'),
            titulo: tr('Morada não encontrada'));
        return;
      }
      await Navigator.push(context, MaterialPageRoute(builder: (_) => AddressDetailScreen(address: a)));
    } catch (e) {
      if (mounted) await mostrarErro(context, e, titulo: tr('Não foi possível abrir o link'));
    }
  }

  /// Abre "Criar morada" — no ponto escolhido no Mapa ou, sem ponto, com o GPS.
  Future<void> createAddress({LatLng? ponto}) async {
    final a = await Navigator.push<Address>(
        context, MaterialPageRoute(builder: (_) => CreateAddressScreen(pontoInicial: ponto)));
    if (a != null && mounted) {
      if (a.pendente) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Sem internet: a morada ficou guardada no telemóvel e é enviada assim que houver rede.')),
        ));
      }
      setState(() => selected = 2);
      await Navigator.push(context, MaterialPageRoute(builder: (_) => AddressDetailScreen(address: a)));
      if (mounted) setState(() => selected = 2);
    }
  }

  void irPara(int i) => setState(() => selected = i);
  void irParaInicio() => irPara(0);

  Future<void> logout() async {
    final sair = await perguntar(context,
        titulo: tr('Terminar sessão?'),
        mensagem: tr('Vais ter de voltar a entrar para ver as tuas moradas.'),
        sim: tr('Terminar sessão'));
    if (sair) await session.sair();
  }

  Widget pagina() {
    switch (selected) {
      case 1:
        return MapScreen(onCreate: (ponto) => createAddress(ponto: ponto), onBack: irParaInicio);
      case 2:
        return SavedAddressesScreen(onCreate: createAddress, onBack: irParaInicio);
      case 3:
        return ProfileScreen(
            userName: session.name, email: session.email, onLogin: () {}, onLogout: logout, onBack: irParaInicio);
      default:
        return HomeScreen(
          userName: session.name,
          onCreate: createAddress,
          onOpenMap: () => irPara(1),
          onOpenSaved: () => irPara(2),
          onPerfil: () => irPara(3),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Botão "voltar" do telemóvel: nos separadores volta ao Início em vez de fechar a app.
    return PopScope<Object?>(
      canPop: selected == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) irParaInicio();
      },
      child: Scaffold(
        extendBody: true,
        body: SafeArea(
          top: selected != 0 && selected != 2, // Início e Guardados pintam por baixo da barra de estado
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (filho, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .02), end: Offset.zero).animate(anim),
                child: filho,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(selected), child: pagina()),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const _AvisoOffline(),
            _BarraNavegacao(selecionado: selected, onSelecionar: irPara),
          ]),
        ),
      ),
    );
  }
}

/// Barra de navegação flutuante, em vidro, com o separador ativo numa pílula.
class _BarraNavegacao extends StatelessWidget {
  final int selecionado;
  final ValueChanged<int> onSelecionar;
  const _BarraNavegacao({required this.selecionado, required this.onSelecionar});

  // getter (e não variável) para os nomes mudarem logo quando se troca de idioma
  static List<(IconData, IconData, String)> get _itens => [
    (Icons.home_outlined, Icons.home_rounded, tr('Início')),
    (Icons.map_outlined, Icons.map_rounded, tr('Mapa')),
    (Icons.bookmark_border_rounded, Icons.bookmark_rounded, tr('Guardados')),
    (Icons.person_outline_rounded, Icons.person_rounded, tr('Perfil')),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: NB.cartao.withValues(alpha: .88),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.withValues(alpha: NB.escuro ? .08 : .7)),
              ),
              child: Row(children: [
                for (var i = 0; i < _itens.length; i++)
                  Expanded(
                    flex: i == selecionado ? 3 : 2,
                    child: _ItemNavegacao(
                      icone: _itens[i].$1,
                      iconeAtivo: _itens[i].$2,
                      texto: _itens[i].$3,
                      ativo: i == selecionado,
                      onTap: () => onSelecionar(i),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      );
}

class _ItemNavegacao extends StatelessWidget {
  final IconData icone, iconeAtivo;
  final String texto;
  final bool ativo;
  final VoidCallback onTap;
  const _ItemNavegacao({
    required this.icone,
    required this.iconeAtivo,
    required this.texto,
    required this.ativo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: ativo,
        label: texto,
        child: Pressionavel(
          escala: .92,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(horizontal: ativo ? 12 : 8, vertical: 9),
                decoration: BoxDecoration(
                  gradient: ativo ? NB.degradeMarca : null,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(ativo ? iconeAtivo : icone, color: ativo ? NB.branco : NB.cinzento, size: 24),
                  // Flexible: se o nome não couber (ex.: "Guardados" em ecrãs estreitos) corta com fade em vez de dar erro
                  Flexible(
                   child: AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    child: ativo
                        ? Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(texto,
                                maxLines: 1,
                                overflow: TextOverflow.fade,
                                softWrap: false,
                                style: NB.legenda(cor: NB.branco, peso: FontWeight.w700)),
                          )
                        : const SizedBox.shrink(),
                   ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}


/// Aviso por cima da barra de navegação quando não há internet
/// (ou quando ainda há moradas criadas offline por enviar).
class _AvisoOffline extends StatelessWidget {
  const _AvisoOffline();

  String _haQuanto(DateTime? d) {
    if (d == null) return '';
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 1) return tr(' · atualizado agora');
    if (m < 60) return tr(' · atualizado há {0} min', [m]);
    if (m < 60 * 24) return tr(' · atualizado há {0} h', [m ~/ 60]);
    return tr(' · atualizado há {0} dias', [m ~/ (60 * 24)]);
  }

  @override
  Widget build(BuildContext context) {
    final ac = AddressController.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([ac.semRede, ac.porEnviar]),
      builder: (context, _) {
        final semRede = ac.semRede.value;
        final porEnviar = ac.porEnviar.value;
        final mostrar = semRede || porEnviar > 0;
        final texto = semRede
            ? tr('Sem internet — a mostrar o que está no telemóvel{0}', [_haQuanto(ac.ultimaSincronizacao)])
            : (porEnviar == 1 ? tr('A enviar 1 morada criada sem internet…') : tr('A enviar {0} moradas criadas sem internet…', [porEnviar]));
        return AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: !mostrar
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: NB.avisoBarra,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(children: [
                    Icon(semRede ? Icons.cloud_off_rounded : Icons.cloud_upload_rounded, color: NB.amarelo, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(texto, maxLines: 2, style: NB.legenda(cor: NB.branco, peso: FontWeight.w600)),
                    ),
                    if (porEnviar > 0 && semRede)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: NB.amarelo, borderRadius: BorderRadius.circular(99)),
                        child: Text(tr('{0} por enviar', [porEnviar]), style: NB.legenda(cor: NB.pretoFixo, peso: FontWeight.w700)),
                      ),
                  ]),
                ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import '../controllers/session_controller.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import 'iniciar_sessao.dart';
import '../i18n/traducoes.dart';

/// Boas-vindas: fotografia em ecrã inteiro, degradê escuro e texto grande.
class BoasVindasScreen extends StatefulWidget {
  const BoasVindasScreen({super.key});

  @override
  State<BoasVindasScreen> createState() => _BoasVindasScreenState();
}

class _BoasVindasScreenState extends State<BoasVindasScreen> with SingleTickerProviderStateMixin {
  // A foto aproxima-se devagar (efeito "Ken Burns")
  late final AnimationController zoom =
      AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat(reverse: true);

  @override
  void dispose() {
    zoom.dispose();
    super.dispose();
  }

  void abrir({required bool criarConta}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => LoginScreen(criarConta: criarConta)));
  }

  @override
  Widget build(BuildContext context) {
    final aviso = SessionController.instance.avisoSaida;
    final margens = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: NB.vinhoNoite,
      body: Stack(fit: StackFit.expand, children: [
        AnimatedBuilder(
          animation: zoom,
          builder: (_, filho) => Transform.scale(scale: 1.05 + zoom.value * .1, child: filho),
          child: Image.asset('assets/imagens/luanda.jpg', fit: BoxFit.cover),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .35, .7, 1],
              colors: [Color(0x99000000), Color(0x22000000), Color(0xCC240A0F), Color(0xFF240A0F)],
            ),
          ),
        ),
        Positioned(
          top: margens.top + 16,
          left: 20,
          child: Aparecer(
            child: Row(children: [
              // Logótipo sem fundo (o PNG já é transparente)
              Image.asset('assets/imagens/logo_icone.png', width: 48, height: 48, fit: BoxFit.contain),
              const SizedBox(width: 10),
              Text(tr('NaBanda'), style: NB.marca(cor: NB.branco, tamanho: 26)),
            ]),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: margens.bottom + 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Aparecer(
              ordem: 1,
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: tr('A tua ')),
                  TextSpan(text: tr('localização'), style: TextStyle(color: NB.amarelo)),
                  TextSpan(text: tr(',\nsempre por perto.')),
                ]),
                style: NB.display(cor: NB.branco).copyWith(fontSize: 38, height: 1.1),
              ),
            ),
            const SizedBox(height: 12),
            Aparecer(
              ordem: 2,
              child: Text(
                tr('Transforma o GPS numa morada digital com fotos e referências. Partilha-a e chegam à porta certa.'),
                style: NB.corpo(cor: Colors.white.withValues(alpha: .82)),
              ),
            ),
            const SizedBox(height: 24),
            if (aviso != null) ...[
              MensagemEstado(aviso, tipo: TipoMensagem.erro),
              const SizedBox(height: 16),
            ],
            Aparecer(
              ordem: 4,
              child: PrimaryActionButton(
                label: tr('Começar'),
                icon: Icons.arrow_forward,
                seta: true,
                onPressed: () => abrir(criarConta: true),
              ),
            ),
            const SizedBox(height: 12),
            Aparecer(
              ordem: 5,
              child: Pressionavel(
                child: GestureDetector(
                  onTap: () => abrir(criarConta: false),
                  child: Vidro(
                    raio: 999,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    opacidade: .16,
                    child: Center(child: Text(tr('Já tenho conta · Entrar'), style: NB.botao())),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

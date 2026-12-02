import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n/traducoes.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import 'portao_sessao.dart';

/// Ecrã de abertura animado (aparece ~2 segundos quando a app abre).
///
/// 1. O logótipo cai e "salta" para o centro.
/// 2. Saem ondas à volta dele, como um sinal de GPS.
/// 3. Aparece o nome NaBanda e a frase.
/// 4. Passa suavemente para as boas-vindas ou para a app (se já houver sessão).
class AberturaScreen extends StatefulWidget {
  const AberturaScreen({super.key});

  @override
  State<AberturaScreen> createState() => _AberturaScreenState();
}

class _AberturaScreenState extends State<AberturaScreen> with TickerProviderStateMixin {
  // Animação principal (logo + textos), uma só vez
  late final AnimationController entrada =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  // Ondas de "sinal GPS", em repetição
  late final AnimationController ondas =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  late final Animation<double> escalaLogo =
      CurvedAnimation(parent: entrada, curve: const Interval(0, .55, curve: Curves.elasticOut));
  late final Animation<double> opacidadeLogo =
      CurvedAnimation(parent: entrada, curve: const Interval(0, .2, curve: Curves.easeOut));
  late final Animation<double> nome =
      CurvedAnimation(parent: entrada, curve: const Interval(.4, .75, curve: Curves.easeOutCubic));
  late final Animation<double> frase =
      CurvedAnimation(parent: entrada, curve: const Interval(.6, 1, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    entrada.forward();
    Future.delayed(const Duration(milliseconds: 2300), _seguir);
  }

  void _seguir() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, __, ___) => const PortaoSessao(),
      transitionsBuilder: (_, anim, __, filho) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 1.04, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
          child: filho,
        ),
      ),
    ));
  }

  @override
  void dispose() {
    entrada.dispose();
    ondas.dispose();
    super.dispose();
  }

  Widget _onda(double atraso) => AnimatedBuilder(
        animation: ondas,
        builder: (_, __) {
          final t = (ondas.value + atraso) % 1.0;
          return Opacity(
            opacity: (1 - t) * .55 * opacidadeLogo.value,
            child: Container(
              width: 120 + t * 170,
              height: 120 + t * 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: NB.branco, width: 2),
              ),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NB.vinhoNoite,
        body: FundoMarca(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 300,
                height: 300,
                child: Stack(alignment: Alignment.center, children: [
                  _onda(0),
                  _onda(.33),
                  _onda(.66),
                  AnimatedBuilder(
                    animation: entrada,
                    builder: (_, filho) => Opacity(
                      opacity: opacidadeLogo.value,
                      child: Transform.translate(
                        offset: Offset(0, -40 * (1 - math.min(1.0, escalaLogo.value))),
                        child: Transform.scale(scale: .3 + .7 * escalaLogo.value, child: filho),
                      ),
                    ),
                    child: Container(
                      width: 128,
                      height: 128,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: .12),
                        border: Border.all(color: Colors.white.withValues(alpha: .25)),
                        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 14))],
                      ),
                      child: Image.asset('assets/imagens/logo_icone.png', fit: BoxFit.contain),
                    ),
                  ),
                ]),
              ),
              AnimatedBuilder(
                animation: entrada,
                builder: (_, __) => Opacity(
                  opacity: nome.value,
                  child: Transform.translate(
                    offset: Offset(0, 16 * (1 - nome.value)),
                    child: Text(tr('NaBanda'), style: NB.marca(cor: NB.branco, tamanho: 44)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: entrada,
                builder: (_, __) => Opacity(
                  opacity: frase.value,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - frase.value)),
                    child: Text(
                      tr('A tua morada digital'),
                      style: NB.corpo(cor: Colors.white.withValues(alpha: .8), peso: FontWeight.w500),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

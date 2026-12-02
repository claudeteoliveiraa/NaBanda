import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../i18n/traducoes.dart';

const Color nabandaRed = Color(0xFFE11D2E);
const Color nabandaBlack = Color(0xFF111111);
const Color nabandaYellow = Color(0xFFF4C20D);
const Color nabandaCream = Color(0xFFFDF6F1);
const Color nabandaWine = Color(0xFF8B0E13);

/// Logótipo NaBanda (imagem oficial).
/// [size] é a altura do símbolo; com [showWordmark] mostra "NaBanda / DESDE 2026" ao lado.
class NaBandaLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool dark;
  const NaBandaLogo({super.key, this.size = 52, this.showWordmark = true, this.dark = false});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/imagens/logo_icone.png', height: size, fit: BoxFit.contain),
          if (showWordmark) ...[
            SizedBox(width: size * .16),
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(tr('NaBanda'),
                  style: GoogleFonts.playfairDisplay(
                      fontSize: size * .5,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      color: dark ? Colors.white : nabandaWine)),
              SizedBox(height: size * .06),
              Text(tr('DESDE 2026'),
                  style: GoogleFonts.poppins(
                      fontSize: size * .15,
                      letterSpacing: size * .05,
                      fontWeight: FontWeight.w500,
                      color: nabandaRed)),
            ]),
          ],
        ],
      );
}

/// Logótipo completo (símbolo por cima do nome), como no ecrã de boas-vindas.
class NaBandaLogoCompleto extends StatelessWidget {
  final double altura;
  const NaBandaLogoCompleto({super.key, this.altura = 160});

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/imagens/logo_nabanda.png', height: altura, fit: BoxFit.contain);
}

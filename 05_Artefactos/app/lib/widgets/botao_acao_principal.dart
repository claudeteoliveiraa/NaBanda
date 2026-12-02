import 'package:flutter/material.dart';
import '../tema/nabanda_tema.dart';
import 'componentes.dart';
import '../i18n/traducoes.dart';

/// Botão principal: pílula com degradê vermelho, sombra e animação ao tocar.
/// Com [seta], mostra o texto ao centro e uma seta à direita.
class PrimaryActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool expanded;
  final bool aCarregar;
  final String? textoACarregar;
  final bool seta;

  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.expanded = true,
    this.aCarregar = false,
    this.textoACarregar,
    this.seta = false,
  });

  @override
  Widget build(BuildContext context) {
    final ativo = onPressed != null && !aCarregar;
    final cor = ativo ? NB.branco : NB.bordo;
    final texto = Text(
      aCarregar ? (textoACarregar ?? tr('A guardar…')) : label,
      overflow: TextOverflow.ellipsis,
      style: NB.botao(cor: cor),
    );
    final carregando = SizedBox(
        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: cor));

    final Widget conteudo = seta
        ? Row(children: [
            const SizedBox(width: 28),
            Expanded(
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (aCarregar) ...[carregando, const SizedBox(width: 10)],
                Flexible(child: texto),
              ]),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: ativo ? .22 : 0), shape: BoxShape.circle),
              child: aCarregar ? null : Icon(Icons.arrow_forward_rounded, size: 18, color: cor),
            ),
          ])
        : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            aCarregar ? carregando : Icon(icon, color: cor, size: 20),
            const SizedBox(width: 10),
            Flexible(child: texto),
          ]);

    final botao = Pressionavel(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 56,
        width: expanded ? double.infinity : null,
        decoration: BoxDecoration(
          gradient: ativo ? NB.degradeMarca : null,
          color: ativo ? null : NB.desativado,
          borderRadius: BorderRadius.circular(999),
          boxShadow: ativo
              ? const [BoxShadow(color: Color(0x55E11D2E), blurRadius: 18, offset: Offset(0, 8))]
              : const [],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: ativo ? onPressed : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(child: conteudo),
            ),
          ),
        ),
      ),
    );
    return botao;
  }
}

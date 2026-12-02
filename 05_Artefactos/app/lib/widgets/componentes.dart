import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../tema/nabanda_tema.dart';
import '../i18n/traducoes.dart';

/// Faixa de marca com as cores da bandeira (topo dos ecrãs de boas-vindas).
class FaixaMarca extends StatelessWidget {
  final double altura;
  const FaixaMarca({super.key, this.altura = 6});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: altura,
        child: const Row(children: [
          Expanded(flex: 3, child: ColoredBox(color: NB.amarelo)),
          Expanded(flex: 3, child: ColoredBox(color: NB.vermelho)),
          Expanded(flex: 2, child: ColoredBox(color: Color(0xFFFDF6F1))),
          Expanded(flex: 2, child: ColoredBox(color: Color(0xFF8B0E13))),
          Expanded(flex: 3, child: ColoredBox(color: NB.pretoFixo)),
        ]),
      );
}

/// Campo de formulário do Style Guide: rótulo por cima, ajuda/erro por baixo.
class CampoTexto extends StatelessWidget {
  final String rotulo;
  final IconData? icone;
  final TextEditingController? controller;
  final String? dica;
  final String? ajuda;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool autocorrect;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final int? minLines;
  final int maxLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextAlign textAlign;
  final TextStyle? style;
  final TextInputAction? textInputAction;

  const CampoTexto({
    super.key,
    required this.rotulo,
    this.icone,
    this.controller,
    this.dica,
    this.ajuda,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.keyboardType,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.autocorrect = true,
    this.suffixIcon,
    this.prefixIcon,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.autofillHints,
    this.textAlign = TextAlign.start,
    this.style,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RotuloCampo(rotulo),
          const SizedBox(height: NB.e8),
          TextFormField(
            controller: controller,
            validator: validator,
            onChanged: onChanged,
            onFieldSubmitted: onFieldSubmitted,
            keyboardType: keyboardType,
            obscureText: obscureText,
            enabled: enabled,
            readOnly: readOnly,
            autofocus: autofocus,
            autocorrect: autocorrect,
            minLines: obscureText ? null : minLines,
            maxLines: obscureText ? 1 : maxLines,
            maxLength: maxLength,
            textCapitalization: textCapitalization,
            inputFormatters: inputFormatters,
            autofillHints: autofillHints,
            textAlign: textAlign,
            textInputAction: textInputAction,
            style: style ?? NB.corpo(cor: enabled ? NB.preto : NB.bordo),
            decoration: InputDecoration(
              hintText: dica,
              helperText: ajuda,
              helperMaxLines: 2,
              suffixIcon: suffixIcon,
              prefixIcon: prefixIcon ?? (icone == null ? null : Icon(icone, size: 22)),
              counterText: maxLength == null ? null : '',
            ),
          ),
        ],
      );
}

/// Rótulo de campo: "Nome da morada *" com o asterisco a vermelho.
class RotuloCampo extends StatelessWidget {
  final String texto;
  final bool erro;
  const RotuloCampo(this.texto, {super.key, this.erro = false});

  @override
  Widget build(BuildContext context) {
    final estilo = NB.corpoPequeno(cor: erro ? NB.erro : NB.preto, peso: FontWeight.w600);
    final obrigatorio = texto.trimRight().endsWith('*');
    if (!obrigatorio) return Text(texto, style: estilo);
    final semAsterisco = texto.trimRight().substring(0, texto.trimRight().length - 1).trimRight();
    return Text.rich(TextSpan(style: estilo, children: [
      TextSpan(text: semAsterisco),
      TextSpan(text: ' *', style: estilo.copyWith(color: NB.vermelho)),
    ]));
  }
}

enum TipoEtiqueta { realce, privado, sucesso, erro, neutro }

/// Etiqueta (tag) do Style Guide: texto 12 pt negrito, ícone de 14 pt.
class Etiqueta extends StatelessWidget {
  final String texto;
  final IconData? icone;
  final TipoEtiqueta tipo;
  const Etiqueta(this.texto, {super.key, this.icone, this.tipo = TipoEtiqueta.neutro});

  @override
  Widget build(BuildContext context) {
    final (Color fundo, Color cor, Color? borda) = switch (tipo) {
      TipoEtiqueta.realce => (NB.amarelo, NB.pretoFixo, null),
      TipoEtiqueta.privado => (NB.tinta, NB.vermelhoEscuro, null),
      TipoEtiqueta.sucesso => (NB.cartao, NB.sucesso, NB.sucesso),
      TipoEtiqueta.erro => (NB.erroFundo, NB.erro, NB.erro),
      TipoEtiqueta.neutro => (NB.cartao, NB.preto, NB.bordaCartao),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(999),
        border: borda == null ? null : Border.all(color: borda),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icone != null) ...[Icon(icone, size: 14, color: cor), const SizedBox(width: 5)],
        Flexible(
          child: Text(texto,
              overflow: TextOverflow.ellipsis,
              style: NB.legenda(cor: cor, peso: FontWeight.w700)),
        ),
      ]),
    );
  }
}

enum TipoMensagem { offline, erro, sucesso, info }

/// Mensagem de estado (banner) do Style Guide.
class MensagemEstado extends StatelessWidget {
  final String texto;
  final TipoMensagem tipo;
  const MensagemEstado(this.texto, {super.key, this.tipo = TipoMensagem.info});

  @override
  Widget build(BuildContext context) {
    final (Color fundo, Color cor, Color borda, IconData icone) = switch (tipo) {
      TipoMensagem.offline => (NB.avisoBarra, NB.branco, NB.avisoBarra, Icons.wifi_off),
      TipoMensagem.erro => (NB.erroFundo, NB.erro, NB.erro, Icons.warning_amber_rounded),
      TipoMensagem.sucesso => (NB.cartao, NB.sucesso, NB.sucesso, Icons.check),
      TipoMensagem.info => (NB.cartao, NB.preto, NB.bordaCartao, Icons.info_outline),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(NB.e12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(NB.raioBotao),
        border: Border.all(color: borda, width: 1.5),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icone, color: cor, size: 20),
        const SizedBox(width: NB.e12),
        Expanded(child: Text(texto, style: NB.corpoPequeno(cor: cor, peso: FontWeight.w500))),
      ]),
    );
  }
}

/// Sobretítulo de secção (ex.: "AS TUAS MORADAS").
class Sobretitulo extends StatelessWidget {
  final String texto;
  const Sobretitulo(this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Text(texto, style: NB.titulo3().copyWith(fontSize: 18));
}

/// Etiqueta com o estado do GPS: preciso (verde) ou com pouca precisão (vermelho).
class EtiquetaGps extends StatelessWidget {
  final double? precisaoMetros;
  final bool aProcurar;
  final int leituras; // leituras já feitas (enquanto mede)
  const EtiquetaGps({super.key, this.precisaoMetros, this.aProcurar = false, this.leituras = 0});

  @override
  Widget build(BuildContext context) {
    if (aProcurar) {
      return Etiqueta(leituras > 0 ? tr('A medir GPS · {0} leituras', [leituras]) : tr('A procurar GPS…'),
          icone: Icons.gps_not_fixed, tipo: TipoEtiqueta.neutro);
    }
    final p = precisaoMetros;
    if (p == null) {
      return Etiqueta(tr('Sem GPS'), icone: Icons.gps_off, tipo: TipoEtiqueta.neutro);
    }
    final preciso = p <= 25;
    return Etiqueta(
      preciso ? tr('GPS preciso · {0} m', [p.round()]) : tr('GPS com pouca precisão · {0} m', [p.round()]),
      icone: preciso ? Icons.gps_fixed : Icons.gps_not_fixed,
      tipo: preciso ? TipoEtiqueta.sucesso : TipoEtiqueta.erro,
    );
  }
}

/// Marcador do mapa do Style Guide: pin vermelho com contorno preto (lê-se sobre qualquer mapa).
class PinMapa extends StatelessWidget {
  final double tamanho;
  final Color cor;
  const PinMapa({super.key, this.tamanho = 44, this.cor = NB.vermelho});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: tamanho,
        height: tamanho,
        child: Stack(alignment: Alignment.center, children: [
          Icon(Icons.location_on, size: tamanho, color: NB.preto),
          Icon(Icons.location_on, size: tamanho * .82, color: cor),
        ]),
      );
}

/// Posição atual do telemóvel no mapa.
class PontoAtual extends StatelessWidget {
  const PontoAtual({super.key});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: NB.vermelho,
          shape: BoxShape.circle,
          border: Border.all(color: NB.branco, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6)],
        ),
      );
}


/// Botão suave (fundo rosado, texto vermelho escuro) — ações secundárias como "Copiar link".
class BotaoTinta extends StatelessWidget {
  final String texto;
  final IconData icone;
  final VoidCallback? onPressed;
  const BotaoTinta({super.key, required this.texto, required this.icone, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 48,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            backgroundColor: NB.tinta,
            foregroundColor: NB.vermelhoEscuro,
            textStyle: NB.corpoPequeno(cor: NB.vermelhoEscuro, peso: FontWeight.w600),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NB.raioBotao)),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: onPressed,
          icon: Icon(icone, size: 18),
          label: Text(texto),
        ),
      );
}

/// Caixa com contorno tracejado (ex.: "Adicionar fotografias").
class CaixaTracejada extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool erro;
  final double altura;
  const CaixaTracejada({super.key, required this.child, this.onTap, this.erro = false, this.altura = 72});

  @override
  Widget build(BuildContext context) => Material(
        color: erro ? NB.erroFundo : NB.cartao,
        borderRadius: BorderRadius.circular(NB.raioCartao),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(NB.raioCartao),
          child: CustomPaint(
            painter: _Tracejado(erro ? NB.erro : NB.bordo),
            child: SizedBox(height: altura, width: double.infinity, child: Center(child: child)),
          ),
        ),
      );
}

class _Tracejado extends CustomPainter {
  final Color cor;
  _Tracejado(this.cor);

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final caminho = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(NB.raioCartao)));
    for (final m in caminho.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), tinta);
        d += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Tracejado old) => old.cor != cor;
}

/// Avatar redondo com as iniciais do utilizador.
class AvatarIniciais extends StatelessWidget {
  final String? nome;
  final double tamanho;
  const AvatarIniciais({super.key, this.nome, this.tamanho = 40});

  String get iniciais {
    final partes = (nome ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    final primeira = partes.first[0];
    final ultima = partes.length > 1 ? partes.last[0] : '';
    return (primeira + ultima).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: tamanho,
        height: tamanho,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: NB.vermelho,
          shape: BoxShape.circle,
          border: Border.all(color: NB.branco, width: 2),
        ),
        child: Text(iniciais,
            style: NB.corpoPequeno(cor: NB.branco, peso: FontWeight.w700).copyWith(fontSize: tamanho * .36)),
      );
}

/// Linha de informação com ícone (ex.: Nome da morada · Casa).
class LinhaInfo extends StatelessWidget {
  final IconData icone;
  final String rotulo;
  final String valor;
  final Widget? acao;
  const LinhaInfo({super.key, required this.icone, required this.rotulo, required this.valor, this.acao});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: NB.e12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icone, color: NB.vermelho, size: 24),
          const SizedBox(width: NB.e16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rotulo, style: NB.legenda()),
              const SizedBox(height: 2),
              Text(valor, style: NB.corpo(peso: FontWeight.w500)),
            ]),
          ),
          if (acao != null) acao!,
        ]),
      );
}

/// Moldura com cantos vermelhos à volta do QR Code.
class MolduraQr extends StatelessWidget {
  final Widget child;
  const MolduraQr({super.key, required this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _Cantos(),
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      );
}

class _Cantos extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = NB.vermelho
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    const l = 34.0, r = 10.0;
    final w = size.width, h = size.height;
    // canto superior esquerdo
    canvas.drawPath(
        Path()
          ..moveTo(0, l)
          ..lineTo(0, r)
          ..quadraticBezierTo(0, 0, r, 0)
          ..lineTo(l, 0),
        p);
    // superior direito
    canvas.drawPath(
        Path()
          ..moveTo(w - l, 0)
          ..lineTo(w - r, 0)
          ..quadraticBezierTo(w, 0, w, r)
          ..lineTo(w, l),
        p);
    // inferior esquerdo
    canvas.drawPath(
        Path()
          ..moveTo(0, h - l)
          ..lineTo(0, h - r)
          ..quadraticBezierTo(0, h, r, h)
          ..lineTo(l, h),
        p);
    // inferior direito
    canvas.drawPath(
        Path()
          ..moveTo(w - l, h)
          ..lineTo(w - r, h)
          ..quadraticBezierTo(w, h, w, h - r)
          ..lineTo(w, h - l),
        p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


// ===================== Estilo novo (animações, vidro, degradês) =====================

/// Entrada animada: aparece a deslizar de baixo, com atraso conforme a [ordem].
class Aparecer extends StatelessWidget {
  final Widget child;
  final int ordem;
  final double deslize;
  const Aparecer({super.key, required this.child, this.ordem = 0, this.deslize = 22});

  @override
  Widget build(BuildContext context) {
    final atraso = (ordem * 0.08).clamp(0.0, 0.6);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 750),
      curve: Interval(atraso, 1, curve: Curves.easeOutCubic),
      builder: (context, t, filho) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - t) * deslize), child: filho),
      ),
      child: child,
    );
  }
}

/// Encolhe ligeiramente enquanto o dedo está em cima (sem interferir com o toque).
class Pressionavel extends StatefulWidget {
  final Widget child;
  final double escala;
  const Pressionavel({super.key, required this.child, this.escala = .96});

  @override
  State<Pressionavel> createState() => _PressionavelState();
}

class _PressionavelState extends State<Pressionavel> {
  bool premido = false;

  void _mudar(bool v) {
    if (premido != v) setState(() => premido = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _mudar(true),
        onPointerUp: (_) => _mudar(false),
        onPointerCancel: (_) => _mudar(false),
        child: AnimatedScale(
          scale: premido ? widget.escala : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Fundo da marca em degradê, com manchas de cor que se movem devagar.
class FundoMarca extends StatefulWidget {
  final Widget? child;
  const FundoMarca({super.key, this.child});

  @override
  State<FundoMarca> createState() => _FundoMarcaState();
}

class _FundoMarcaState extends State<FundoMarca> with SingleTickerProviderStateMixin {
  late final AnimationController c =
      AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Widget _mancha(Color cor, double tamanho) => Container(
        width: tamanho,
        height: tamanho,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [cor, cor.withAlpha(0)]),
        ),
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (context, filho) {
          final t = Curves.easeInOut.transform(c.value);
          final w = MediaQuery.sizeOf(context).width;
          return Stack(fit: StackFit.expand, children: [
            const DecoratedBox(decoration: BoxDecoration(gradient: NB.degradeNoite)),
            Positioned(left: -120 + 70 * t, top: -40 + 50 * t, child: _mancha(const Color(0xAAF4C20D), 320)),
            Positioned(left: w - 220 - 60 * t, top: 60 - 30 * t, child: _mancha(const Color(0xCCFF3B4E), 360)),
            Positioned(left: 20 + 50 * t, top: 300 - 40 * t, child: _mancha(const Color(0x99240A0F), 380)),
            if (filho != null) filho,
          ]);
        },
        child: widget.child,
      );
}

/// Painel de vidro fosco (sobre fundos coloridos).
class Vidro extends StatelessWidget {
  final Widget child;
  final double raio;
  final EdgeInsetsGeometry padding;
  final double opacidade;
  const Vidro({super.key, required this.child, this.raio = NB.raioGrande, this.padding = const EdgeInsets.all(16), this.opacidade = .14});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(raio),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: opacidade),
              borderRadius: BorderRadius.circular(raio),
              border: Border.all(color: Colors.white.withValues(alpha: .22)),
            ),
            child: child,
          ),
        ),
      );
}

/// Botão redondo de ação (estilo apps de banco): ícone em vidro + nome por baixo.
class BotaoCircular extends StatelessWidget {
  final IconData icone;
  final String texto;
  final VoidCallback onTap;
  final bool claro;
  const BotaoCircular({super.key, required this.icone, required this.texto, required this.onTap, this.claro = true});

  @override
  Widget build(BuildContext context) => Pressionavel(
        escala: .9,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Material(
                color: claro ? Colors.white.withValues(alpha: .18) : NB.tinta,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onTap,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: Icon(icone, color: claro ? NB.branco : NB.vermelho, size: 26),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(texto, style: NB.legenda(cor: claro ? NB.branco : NB.preto, peso: FontWeight.w600)),
        ]),
      );
}

/// Ícone dentro de um círculo com degradê (ar "3D" suave).
class IconeBola extends StatelessWidget {
  final IconData icone;
  final double tamanho;
  final Gradient gradiente;
  const IconeBola(this.icone, {super.key, this.tamanho = 44, this.gradiente = NB.degradeMarca});

  @override
  Widget build(BuildContext context) => Container(
        width: tamanho,
        height: tamanho,
        decoration: BoxDecoration(
          gradient: gradiente,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x40C8102E), blurRadius: 12, offset: Offset(0, 5))],
        ),
        child: Icon(icone, color: NB.branco, size: tamanho * .5),
      );
}

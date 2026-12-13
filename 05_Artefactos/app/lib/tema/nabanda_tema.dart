import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens do NaBanda Mobile App Style Guide (v1.0).
///
/// Modo claro/escuro: as cores de FUNDO, SUPERFÍCIE e TEXTO são "getters" que mudam
/// conforme [NB.escuro]. As cores da marca (vermelho, amarelo, degradês) são iguais nos dois modos.
class NB {
  NB._();

  /// true = modo escuro. Quem muda isto é o ControladorTema.
  static bool escuro = false;

  static Color _m(int claro, int escuro_) => Color(escuro ? escuro_ : claro);

  // 01 · Cor — fixas (marca)
  static const vermelho = Color(0xFFE11D2E); // Vermelho Banda: ação primária, localização ativa
  static const amarelo = Color(0xFFF4C20D); // Amarelo Sol: realce, só com texto escuro
  static const branco = Color(0xFFFFFFFF); // texto/ícones SOBRE cor (vermelho, degradês, fotos)
  static const pretoFixo = Color(0xFF111111); // texto escuro sobre amarelo/branco, QR codes
  static const sucesso = Color(0xFF1B7F4C);

  // 01 · Cor — mudam com o modo
  static Color get preto => _m(0xFF111111, 0xFFF3EFF2); // texto principal, ícones
  static Color get vermelhoEscuro => _m(0xFF8B0E13, 0xFFFF7A85); // links, texto vermelho pequeno
  static Color get creme => _m(0xFFFDF6F1, 0xFF161315);
  static Color get cartao => _m(0xFFFFFFFF, 0xFF1E1A1D); // cartões, folhas, diálogos
  static Color get cinzento => _m(0xFF5B5048, 0xFFB5ADB4); // texto secundário
  static Color get bordo => _m(0xFF8A8178, 0xFF8F8691); // bordas, ícones apagados
  static Color get bordaCartao => _m(0xFFD9CFC6, 0xFF3A3439);
  static Color get erro => _m(0xFFB00020, 0xFFFF6B72);
  static Color get erroFundo => _m(0xFFFDECEC, 0xFF3A1519);
  static Color get tinta => _m(0xFFFBE3E4, 0xFF3D1B21); // item selecionado, fundo suave
  static Color get desativado => _m(0xFFE9E1DA, 0xFF2E292D);
  static Color get fundo => _m(0xFFFDF6F1, 0xFF0E0C0E); // Creme do Style Guide (fundo dos ecrãs)
  static Color get bordaSuave => _m(0xFFECE5DF, 0xFF332D32);
  static Color get cinzaClaro => _m(0xFFF7F4F1, 0xFF1A1719);
  static Color get campo => _m(0xFFF4EEE9, 0xFF2A2529); // campos, chips, pílulas cinzentas
  static Color get campoPremido => _m(0xFFE6DDD5, 0xFF3A343A);
  static Color get botaoSecundario => _m(0xFFF1EAE4, 0xFF2C272B);
  static Color get aviso => _m(0xFFFFF4D6, 0xFF3A2F12); // caixas de dica (amarelo suave)
  static Color get chip => _m(0xFFEFE7E0, 0xFF332D32);
  static Color get linha => _m(0xFFE3DAD2, 0xFF3A3439);
  static Color get sombra => _m(0x14000000, 0x66000000);
  static Color get avisoBarra => _m(0xFF111111, 0xFF342E33); // fundo das mensagens rápidas (snackbar)

  // Degradês da marca (estilo Revolut) — iguais nos dois modos
  static const vinhoNoite = Color(0xFF240A0F);
  static const LinearGradient degradeMarca = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF0303F), Color(0xFFC8102E), Color(0xFF7A0C14)],
  );
  static const LinearGradient degradeNoite = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF3A0D16), Color(0xFF8B0E13), Color(0xFFC8102E)],
  );
  static const LinearGradient degradeCartao = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A2526), Color(0xFF151213)],
  );
  static const double raioGrande = 24;

  // 03 · Grelha (base de 8 pt)
  static const double e4 = 4, e8 = 8, e12 = 12, e16 = 16, e24 = 24, e32 = 32, e48 = 48;
  static const double raioBotao = 14, raioCartao = 16, alvo = 48;

  // 02 · Tipografia
  // Display e Título 1 em Poppins a negrito (como na versão de novembro); Playfair só no logótipo
  static TextStyle display({Color? cor}) => GoogleFonts.poppins(
      fontSize: 32, height: 40 / 32, fontWeight: FontWeight.w700, color: cor ?? preto);
  static TextStyle titulo1({Color? cor}) => GoogleFonts.poppins(
      fontSize: 24, height: 32 / 24, fontWeight: FontWeight.w700, color: cor ?? preto);
  static TextStyle marca({Color? cor, double tamanho = 24}) => GoogleFonts.playfairDisplay(
      fontSize: tamanho, height: 1.1, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, color: cor ?? vermelhoEscuro);
  static TextStyle titulo2({Color? cor}) =>
      GoogleFonts.poppins(fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w600, color: cor ?? preto);
  static TextStyle titulo3({Color? cor}) =>
      GoogleFonts.poppins(fontSize: 17, height: 24 / 17, fontWeight: FontWeight.w600, color: cor ?? preto);
  static TextStyle corpo({Color? cor, FontWeight peso = FontWeight.w400}) =>
      GoogleFonts.poppins(fontSize: 16, height: 24 / 16, fontWeight: peso, color: cor ?? preto);
  static TextStyle corpoPequeno({Color? cor, FontWeight peso = FontWeight.w400}) =>
      GoogleFonts.poppins(fontSize: 14, height: 20 / 14, fontWeight: peso, color: cor ?? cinzento);
  static TextStyle legenda({Color? cor, FontWeight peso = FontWeight.w500}) =>
      GoogleFonts.poppins(fontSize: 12, height: 16 / 12, fontWeight: peso, color: cor ?? cinzento);
  static TextStyle botao({Color cor = branco}) =>
      GoogleFonts.poppins(fontSize: 16, height: 20 / 16, fontWeight: FontWeight.w600, color: cor);
  static TextStyle sobretitulo({Color? cor}) => GoogleFonts.poppins(
      fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600, letterSpacing: 1.6, color: cor ?? vermelhoEscuro);
}

/// Borda de foco do Style Guide: contorno preto e halo amarelo.
class BordaFoco extends OutlineInputBorder {
  const BordaFoco({
    super.borderSide = const BorderSide(color: NB.pretoFixo, width: 2),
    super.borderRadius = const BorderRadius.all(Radius.circular(NB.raioBotao)),
    super.gapPadding,
  });

  @override
  BordaFoco copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) =>
      BordaFoco(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
        gapPadding: gapPadding ?? this.gapPadding,
      );

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    final halo = Paint()
      ..color = NB.amarelo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawRRect(borderRadius.toRRect(rect).inflate(3), halo);
    super.paint(canvas, rect,
        gapStart: gapStart,
        gapExtent: gapExtent,
        gapPercentage: gapPercentage,
        textDirection: textDirection);
  }
}

OutlineInputBorder _borda(Color cor, [double largura = 1.5]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(NB.raioBotao),
      borderSide: BorderSide(color: cor, width: largura),
    );

RoundedRectangleBorder _forma([double raio = NB.raioBotao]) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(raio));

/// Tema completo da app segundo o Style Guide.
/// Constrói o tema com as cores do modo atual ([NB.escuro]).
ThemeData temaNaBanda() {
  final brilho = NB.escuro ? Brightness.dark : Brightness.light;
  final base = ThemeData(useMaterial3: true, brightness: brilho);
  final textos = GoogleFonts.poppinsTextTheme(base.textTheme).copyWith(
    displayLarge: NB.display(),
    headlineLarge: NB.titulo1(),
    headlineMedium: NB.titulo1(),
    headlineSmall: NB.titulo2(),
    titleLarge: NB.titulo2(),
    titleMedium: NB.titulo3(),
    titleSmall: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600),
    bodyLarge: NB.corpo(),
    bodyMedium: NB.corpo(),
    bodySmall: NB.corpoPequeno(),
    labelLarge: NB.botao(cor: NB.preto),
    labelMedium: NB.legenda(cor: NB.preto),
    labelSmall: NB.legenda(),
  );

  return base.copyWith(
    scaffoldBackgroundColor: NB.fundo,
    colorScheme: ColorScheme.fromSeed(seedColor: NB.vermelho, brightness: brilho).copyWith(
      primary: NB.vermelho,
      onPrimary: NB.branco,
      secondary: NB.amarelo,
      onSecondary: NB.preto,
      error: NB.erro,
      onError: NB.branco,
      surface: NB.cartao,
      onSurface: NB.preto,
      onSurfaceVariant: NB.cinzento,
      outline: NB.bordo,
      outlineVariant: NB.bordaCartao,
      surfaceTint: Colors.transparent,
    ),
    textTheme: textos,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
    }),
    iconTheme: IconThemeData(color: NB.preto, size: 24),
    dividerTheme: DividerThemeData(color: NB.bordaCartao, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: NB.vermelho),

    appBarTheme: AppBarTheme(
      backgroundColor: NB.fundo,
      foregroundColor: NB.preto,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: NB.titulo1(),
      toolbarHeight: 60,
      systemOverlayStyle: NB.escuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),

    // Botão primário: vermelho, texto branco; pressionado vermelho escuro; desativado bege.
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(NB.alvo, NB.alvo)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
        elevation: const WidgetStatePropertyAll(0),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(NB.botao()),
        iconSize: const WidgetStatePropertyAll(20),
        backgroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return NB.desativado;
          if (s.contains(WidgetState.pressed)) return NB.vermelhoEscuro;
          return NB.vermelho;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? NB.bordo : NB.branco),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        side: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused)
            ? BorderSide(color: NB.preto, width: 3)
            : BorderSide.none),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(NB.alvo, NB.alvo)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(NB.botao()),
        backgroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return NB.desativado;
          if (s.contains(WidgetState.pressed)) return NB.vermelhoEscuro;
          return NB.vermelho;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? NB.bordo : NB.branco),
      ),
    ),
    // Botão secundário: branco com contorno preto.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(NB.alvo, NB.alvo)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(NB.botao(cor: NB.preto)),
        iconSize: const WidgetStatePropertyAll(20),
        backgroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return NB.desativado;
          if (s.contains(WidgetState.pressed)) return NB.campoPremido;
          return NB.botaoSecundario;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? NB.bordo : NB.preto),
        side: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return BorderSide.none;
          return s.contains(WidgetState.focused) ? BorderSide(color: NB.preto, width: 2) : BorderSide.none;
        }),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    // Botão terciário: texto vermelho escuro sublinhado.
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(NB.alvo, NB.alvo)),
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        textStyle: WidgetStatePropertyAll(NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? NB.bordo : NB.vermelho),
        overlayColor: WidgetStatePropertyAll(NB.tinta),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(NB.alvo, NB.alvo), foregroundColor: NB.preto),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: NB.vermelho,
      foregroundColor: NB.branco,
      elevation: 2,
      highlightElevation: 2,
      shape: _forma(),
      extendedTextStyle: NB.botao(),
    ),

    // Campos: branco, borda bege-acinzentada; foco = preto + halo amarelo; erro = vermelho + fundo rosado.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WidgetStateColor.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return NB.desativado;
        if (s.contains(WidgetState.error)) return NB.erroFundo;
        if (s.contains(WidgetState.focused)) return NB.cartao;
        return NB.campo;
      }),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: _borda(Colors.transparent, 0),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Colors.transparent)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: NB.vermelho, width: 1.8)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: NB.erro, width: 1.5)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: NB.erro, width: 2)),
      disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Colors.transparent)),
      hintStyle: NB.corpo(cor: NB.bordo),
      labelStyle: NB.corpo(cor: NB.cinzento),
      floatingLabelStyle: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w600),
      helperStyle: NB.legenda(),
      errorStyle: NB.legenda(cor: NB.erro, peso: FontWeight.w600),
      errorMaxLines: 3,
      prefixIconColor: WidgetStateColor.resolveWith((s) {
        if (s.contains(WidgetState.error)) return NB.erro;
        if (s.contains(WidgetState.focused)) return NB.vermelho;
        return NB.cinzento;
      }),
      suffixIconColor: NB.cinzento,
    ),

    cardTheme: CardThemeData(
      color: NB.cartao,
      elevation: 3,
      shadowColor: NB.sombra,
      margin: const EdgeInsets.only(bottom: NB.e12),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NB.raioGrande)),
    ),

    // Barra de navegação: ativo = ícone numa pílula tintada, texto vermelho escuro e negrito.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: NB.cartao,
      surfaceTintColor: Colors.transparent,
      indicatorColor: NB.tinta,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
          ? NB.legenda(cor: NB.vermelho, peso: FontWeight.w700)
          : NB.legenda(cor: NB.cinzento)),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          size: 24, color: s.contains(WidgetState.selected) ? NB.vermelho : NB.cinzento)),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: NB.cartao,
      selectedColor: NB.vermelho,
      checkmarkColor: NB.branco,
      labelStyle: NB.corpoPequeno(cor: NB.preto, peso: FontWeight.w500),
      secondaryLabelStyle: NB.corpoPequeno(cor: NB.branco, peso: FontWeight.w600),
      side: BorderSide(color: NB.bordaSuave, width: 1.2),
      shape: const StadiumBorder(),
      showCheckmark: false,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(NB.branco),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? NB.sucesso : NB.bordo),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? NB.vermelho : NB.cartao),
      side: BorderSide(color: NB.bordo, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: NB.cartao,
      surfaceTintColor: Colors.transparent,
      shape: _forma(28),
      titleTextStyle: NB.titulo1(),
      contentTextStyle: NB.corpo(cor: NB.cinzento),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: NB.avisoBarra,
      contentTextStyle: NB.corpoPequeno(cor: NB.branco),
      behavior: SnackBarBehavior.floating,
      shape: _forma(),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: NB.cartao,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: NB.cartao,
      surfaceTintColor: Colors.transparent,
      textStyle: NB.corpo(),
      shape: _forma(18),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: NB.preto,
      titleTextStyle: NB.corpo(peso: FontWeight.w500),
      subtitleTextStyle: NB.corpoPequeno(),
      minVerticalPadding: 12,
    ),
  );
}

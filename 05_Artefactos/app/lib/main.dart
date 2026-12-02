import 'dart:async';
import 'package:flutter/material.dart';
import 'controllers/session_controller.dart';
import 'controllers/idioma_controller.dart';
import 'controllers/tema_controller.dart';
import 'services/ligacoes_app.dart';
import 'screens/abertura.dart';
import 'tema/nabanda_tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ControladorTema.instance.carregar(); // claro / escuro
  await ControladorIdioma.instance.carregar(); // português / inglês
  await SessionController.instance.carregar();
  runApp(const NaBandaApp());
  // Deep links (nabanda://morada/NAB-XXXX)
  unawaited(LigacoesApp.instance.iniciar());
  // Confirma com o servidor que a sessão guardada continua ativa.
  unawaited(SessionController.instance.validarNoServidor());
}

class NaBandaApp extends StatelessWidget {
  const NaBandaApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([ControladorTema.instance, ControladorIdioma.instance]),
        builder: (context, _) => MaterialApp(
          title: 'NaBanda',
          navigatorKey: navegadorPrincipal,
          debugShowCheckedModeBanner: false,
          theme: temaNaBanda(), // usa as cores do modo atual (claro ou escuro)
          home: const AberturaScreen(), // abertura animada -> boas-vindas ou app
        ),
      );
}

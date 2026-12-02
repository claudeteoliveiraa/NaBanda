import 'package:flutter/material.dart';
import '../controllers/session_controller.dart';
import 'boas_vindas.dart';
import 'estrutura_aplicacao.dart';

/// Mostra as boas-vindas enquanto não houver sessão; depois, a app.
class PortaoSessao extends StatelessWidget {
  const PortaoSessao({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: SessionController.instance,
        builder: (context, _) => SessionController.instance.isLoggedIn
            ? const AppShell()
            : const BoasVindasScreen(),
      );
}

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../i18n/traducoes.dart';

const Color _vermelhoErro = Color(0xFFB00020);

/// Texto amigável para qualquer erro.
String mensagemDeErro(Object erro) {
  if (erro is String) return erro;
  if (erro is ApiException) return erro.mensagem;
  return tr('Ocorreu um erro inesperado. Tenta novamente.');
}

/// Pop-up de erro usado em toda a app.
Future<void> mostrarErro(
  BuildContext context,
  Object erro, {
  String titulo = 'Algo correu mal',
  String? acao,
  VoidCallback? aoCarregarAcao,
}) {
  debugPrint('[NaBanda] $titulo: $erro');
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.error_outline, color: _vermelhoErro, size: 40),
      title: Text(tr(titulo), textAlign: TextAlign.center),
      content: Text(tr(mensagemDeErro(erro)), textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        if (acao != null && aoCarregarAcao != null)
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              aoCarregarAcao();
            },
            child: Text(tr(acao)),
          ),
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
      ],
    ),
  );
}

/// Pop-up de confirmação (Sim/Não). Devolve true se o utilizador confirmar.
Future<bool> perguntar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String sim = 'Sim',
  String nao = 'Cancelar',
}) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr(titulo)),
      content: Text(tr(mensagem)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(nao))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr(sim))),
      ],
    ),
  );
  return resposta ?? false;
}

/// Pop-up de sucesso.
Future<void> mostrarSucesso(BuildContext context, String mensagem, {String titulo = 'Feito!'}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.check_circle_outline, color: Color(0xFF1B7F4C), size: 40),
      title: Text(tr(titulo), textAlign: TextAlign.center),
      content: Text(tr(mensagem), textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ),
  );
}

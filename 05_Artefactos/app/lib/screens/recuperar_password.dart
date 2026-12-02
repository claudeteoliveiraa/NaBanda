import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../i18n/traducoes.dart';

/// Esqueci-me da palavra-passe: 1) pedir código por email; 2) código + nova palavra-passe.
/// Devolve o email quando a palavra-passe é alterada.
class RecuperarPasswordScreen extends StatefulWidget {
  final String emailInicial;
  const RecuperarPasswordScreen({super.key, this.emailInicial = ''});

  @override
  State<RecuperarPasswordScreen> createState() => _RecuperarPasswordScreenState();
}

class _RecuperarPasswordScreenState extends State<RecuperarPasswordScreen> {
  static final _emailValido = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final formKey = GlobalKey<FormState>();
  late final TextEditingController email = TextEditingController(text: widget.emailInicial);
  final codigo = TextEditingController();
  final password = TextEditingController();
  final confirmar = TextEditingController();

  bool codigoEnviado = false;
  bool aEnviar = false;
  bool tentou = false;
  bool verPassword = false;
  String? mensagem;
  Map<String, String> errosServidor = {};
  int espera = 0;
  Timer? relogio;

  @override
  void dispose() {
    relogio?.cancel();
    email.dispose();
    codigo.dispose();
    password.dispose();
    confirmar.dispose();
    super.dispose();
  }

  void iniciarEspera(int segundos) {
    relogio?.cancel();
    espera = segundos;
    relogio = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => espera--);
      if (espera <= 0) t.cancel();
    });
  }

  void limparErros(String _) {
    if (errosServidor.isNotEmpty) setState(() => errosServidor = {});
  }

  // ---------- Validação ----------

  String? validarEmail(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return tr('Indica o email da conta.');
    if (!_emailValido.hasMatch(t)) return tr('Email inválido.');
    return errosServidor['email'];
  }

  String? validarCodigo(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return tr('Indica o código que recebeste.');
    if (!RegExp(r'^\d{6}$').hasMatch(t)) return tr('O código tem 6 dígitos.');
    return errosServidor['codigo'];
  }

  String? validarPassword(String? v) {
    if (v == null || v.isEmpty) return tr('Indica a nova palavra-passe.');
    if (v.length < 6) return tr('Mínimo de 6 caracteres.');
    return errosServidor['password'];
  }

  String? validarConfirmacao(String? v) {
    if (v == null || v.isEmpty) return tr('Repete a nova palavra-passe.');
    if (v != password.text) return tr('As palavras-passe não são iguais.');
    return null;
  }

  // ---------- Ações ----------

  Future<void> pedirCodigo() async {
    if (aEnviar) return;
    setState(() {
      tentou = true;
      errosServidor = {};
    });
    if (!formKey.currentState!.validate()) return;

    setState(() => aEnviar = true);
    try {
      final pedido = await ApiService.recuperarPassword(email.text.trim());
      if (!mounted) return;
      setState(() {
        mensagem = pedido.mensagem;
        if (pedido.codigoDemo != null) codigo.text = pedido.codigoDemo!;
        codigoEnviado = true;
        tentou = false;
        iniciarEspera(60);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final segundos = e.dados['esperaSegundos'];
      if (e.status == 429 && segundos is num) {
        // Já foi enviado um código há pouco: passa ao passo 2 com esse código.
        setState(() {
          mensagem = tr('Já te enviámos um código há pouco. Usa esse código.');
          codigoEnviado = true;
          tentou = false;
          iniciarEspera(segundos.toInt());
        });
        return;
      }
      setState(() => errosServidor = e.campos);
      formKey.currentState!.validate();
      await mostrarErro(context, e, titulo: tr('Não foi possível enviar o código'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e);
    } finally {
      if (mounted) setState(() => aEnviar = false);
    }
  }

  Future<void> redefinir() async {
    if (aEnviar) return;
    setState(() {
      tentou = true;
      errosServidor = {};
    });
    if (!formKey.currentState!.validate()) return;

    setState(() => aEnviar = true);
    try {
      final m = await ApiService.redefinirPassword(
          email.text.trim(), codigo.text.trim(), password.text);
      if (!mounted) return;
      await mostrarSucesso(context, m, titulo: tr('Palavra-passe alterada'));
      if (mounted) Navigator.pop(context, email.text.trim());
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => errosServidor = e.campos);
      formKey.currentState!.validate();
      await mostrarErro(context, e, titulo: tr('Não foi possível alterar'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e);
    } finally {
      if (mounted) setState(() => aEnviar = false);
    }
  }

  Future<void> reenviar() async {
    try {
      final pedido = await ApiService.reenviarCodigo(tipo: 'reset', email: email.text.trim());
      if (!mounted) return;
      setState(() {
        mensagem = tr('Enviámos um novo código para o teu email.');
        if (pedido.codigoDemo != null) codigo.text = pedido.codigoDemo!;
        iniciarEspera(60);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final segundos = e.dados['esperaSegundos'];
      if (segundos is num) setState(() => iniciarEspera(segundos.toInt()));
      await mostrarErro(context, e, titulo: tr('Não foi possível reenviar'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e);
    }
  }

  // ---------- Ecrã ----------

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
              tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
          title: Text(tr('Palavra-passe')),
        ),
        body: SafeArea(
          child: Form(
            key: formKey,
            autovalidateMode: tentou ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: AutofillGroup(
              child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
                Sobretitulo(codigoEnviado ? tr('Passo 2 de 2') : tr('Passo 1 de 2')),
                const SizedBox(height: NB.e8),
                Text(codigoEnviado ? tr('Nova palavra-passe') : tr('Recuperar acesso'), style: NB.display()),
                const SizedBox(height: NB.e8),
                Text(
                  codigoEnviado
                      ? (mensagem ?? tr('Enviámos um código para o teu email.'))
                      : tr('Indica o email da tua conta. Enviamos-te um código para criares uma nova palavra-passe. Isto também desbloqueia a conta.'),
                  style: NB.corpo(cor: NB.cinzento),
                ),
                const SizedBox(height: NB.e24),
                CampoTexto(
                  rotulo: tr('Email *'),
                  controller: email,
                  enabled: !codigoEnviado,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  dica: 'nome@exemplo.com',
                  ajuda: codigoEnviado ? tr('Para mudar o email, usa "Usar outro email".') : null,
                  validator: validarEmail,
                  onChanged: limparErros,
                ),
                if (codigoEnviado) ...[
                  const SizedBox(height: NB.e16),
                  CampoTexto(
                    rotulo: tr('Código *'),
                    controller: codigo,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofillHints: const [AutofillHints.oneTimeCode],
                    dica: tr('6 dígitos'),
                    validator: validarCodigo,
                    onChanged: limparErros,
                  ),
                  const SizedBox(height: NB.e16),
                  CampoTexto(
                    rotulo: tr('Nova palavra-passe *'),
                    controller: password,
                    obscureText: !verPassword,
                    ajuda: tr('Usa pelo menos 6 caracteres.'),
                    autofillHints: const [AutofillHints.newPassword],
                    suffixIcon: IconButton(
                      tooltip: verPassword ? tr('Esconder') : tr('Mostrar'),
                      icon: Icon(verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => verPassword = !verPassword),
                    ),
                    validator: validarPassword,
                    onChanged: limparErros,
                  ),
                  const SizedBox(height: NB.e16),
                  CampoTexto(
                    rotulo: tr('Repetir a nova palavra-passe *'),
                    controller: confirmar,
                    obscureText: !verPassword,
                    validator: validarConfirmacao,
                  ),
                ],
                const SizedBox(height: NB.e32),
                PrimaryActionButton(
                  label: codigoEnviado ? tr('Alterar palavra-passe') : tr('Enviar código'),
                  icon: codigoEnviado ? Icons.lock_reset : Icons.mail_outline,
                  onPressed: codigoEnviado ? redefinir : pedirCodigo,
                  aCarregar: aEnviar,
                  textoACarregar: tr('A enviar…'),
                ),
                if (codigoEnviado) ...[
                  const SizedBox(height: NB.e8),
                  Center(
                    child: TextButton(
                      onPressed: espera > 0 || aEnviar ? null : reenviar,
                      child: Text(espera > 0 ? tr('Reenviar código ({0}s)', [espera]) : tr('Reenviar código')),
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: aEnviar
                          ? null
                          : () => setState(() {
                                codigoEnviado = false;
                                tentou = false;
                                errosServidor = {};
                              }),
                      child: Text(tr('Usar outro email')),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );
}

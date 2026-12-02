import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/session_controller.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import '../i18n/traducoes.dart';

/// registo = confirmar o email da conta nova; login = 2.º fator do início de sessão.
enum TipoCodigo { registo, login }

/// Ecrã onde se escreve o código de 6 dígitos enviado por email.
class CodigoScreen extends StatefulWidget {
  final TipoCodigo tipo;
  final PedidoCodigo pedido;

  const CodigoScreen({super.key, required this.tipo, required this.pedido});

  @override
  State<CodigoScreen> createState() => _CodigoScreenState();
}

class _CodigoScreenState extends State<CodigoScreen> {
  static const int esperaReenvio = 60;

  final formKey = GlobalKey<FormState>();
  final codigo = TextEditingController();
  bool aEnviar = false;
  bool tentou = false;
  bool preenchidoDemo = false;
  String? erroServidor;
  late String mensagem;
  int espera = 0;
  Timer? relogio;

  bool get eLogin => widget.tipo == TipoCodigo.login;

  @override
  void initState() {
    super.initState();
    mensagem = widget.pedido.mensagem;
    preencherDemo(widget.pedido.codigoDemo);
    iniciarEspera(esperaReenvio);
  }

  @override
  void dispose() {
    relogio?.cancel();
    codigo.dispose();
    super.dispose();
  }

  /// Modo demo do servidor: o código chega na resposta e é preenchido sozinho.
  void preencherDemo(String? codigoDemo) {
    if (codigoDemo == null || codigoDemo.isEmpty) return;
    codigo.text = codigoDemo;
    preenchidoDemo = true;
  }

  /// Contagem decrescente até se poder pedir outro código.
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

  String? validar(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return tr('Escreve o código de 6 dígitos que recebeste.');
    if (!RegExp(r'^\d{6}$').hasMatch(t)) return tr('O código tem 6 dígitos (só números).');
    return erroServidor;
  }

  Future<void> confirmar() async {
    if (aEnviar) return;
    setState(() {
      tentou = true;
      erroServidor = null;
    });
    if (!formKey.currentState!.validate()) return;

    setState(() => aEnviar = true);
    final sessao = SessionController.instance;
    try {
      if (eLogin) {
        await sessao.confirmar2fa(widget.pedido.desafio!, codigo.text.trim());
      } else {
        await sessao.verificarEmail(widget.pedido.email, codigo.text.trim());
      }
      // Sucesso: a sessão fecha este ecrã e mostra a app.
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.dados['desafioExpirado'] == true || e.status == 423) {
        await mostrarErro(context, e, titulo: e.status == 423 ? tr('Conta bloqueada') : tr('Pedido expirado'));
        if (mounted) Navigator.pop(context);
        return;
      }
      setState(() => erroServidor = e.campos['codigo'] ?? tr('Código não aceite. Confirma os 6 dígitos.'));
      formKey.currentState!.validate();
      await mostrarErro(context, e, titulo: tr('Código não aceite'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e);
    } finally {
      if (mounted) setState(() => aEnviar = false);
    }
  }

  Future<void> reenviar() async {
    try {
      final novo = await ApiService.reenviarCodigo(
        tipo: eLogin ? 'login' : 'registo',
        email: widget.pedido.email,
        desafio: widget.pedido.desafio,
      );
      if (!mounted) return;
      setState(() {
        mensagem = tr('Enviámos um novo código para o teu email.');
        codigo.clear();
        preenchidoDemo = false;
        erroServidor = null;
        preencherDemo(novo.codigoDemo);
        iniciarEspera(esperaReenvio);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final segundos = e.dados['esperaSegundos'];
      if (segundos is num) setState(() => iniciarEspera(segundos.toInt()));
      await mostrarErro(context, e, titulo: tr('Não foi possível reenviar'));
      if (mounted && e.dados['desafioExpirado'] == true) Navigator.pop(context);
    } catch (e) {
      if (mounted) await mostrarErro(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
              tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
          title: Text(eLogin ? tr('Verificação') : tr('Confirmar email')),
        ),
        body: SafeArea(
          child: Form(
            key: formKey,
            autovalidateMode: tentou ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
              Sobretitulo(eLogin ? tr('Passo 2 de 2') : tr('Último passo')),
              const SizedBox(height: NB.e8),
              Text(eLogin ? tr('Confirma que és tu') : tr('Confirma o teu email'), style: NB.display()),
              const SizedBox(height: NB.e8),
              Text(tr('{0} Escreve aqui o código de 6 dígitos.', [mensagem]), style: NB.corpo(cor: NB.cinzento)),
              const SizedBox(height: NB.e24),
              if (preenchidoDemo) ...[
                MensagemEstado(
                  tr('Modo demo: o servidor não tem email configurado, por isso o código foi preenchido automaticamente. Com email configurado, chega à caixa de correio.'),
                  tipo: TipoMensagem.info,
                ),
                const SizedBox(height: NB.e16),
              ],
              CampoTexto(
                rotulo: tr('Código *'),
                controller: codigo,
                autofocus: !preenchidoDemo,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                // Sugestão automática do teclado (iOS: a partir do email/SMS; Android: depende do teclado)
                autofillHints: const [AutofillHints.oneTimeCode],
                style: NB.display().copyWith(letterSpacing: 10, fontSize: 28),
                validator: validar,
                onChanged: (v) {
                  if (erroServidor != null) setState(() => erroServidor = null);
                  if (v.length == 6 && !preenchidoDemo) confirmar();
                },
              ),
              const SizedBox(height: NB.e8),
              Wrap(spacing: NB.e8, runSpacing: NB.e8, children: [
                Etiqueta(tr('Válido 10 min'), icone: Icons.schedule, tipo: TipoEtiqueta.realce),
                Etiqueta(tr('3 tentativas'), icone: Icons.lock_outline, tipo: TipoEtiqueta.privado),
                if (preenchidoDemo) Etiqueta(tr('Modo demo'), icone: Icons.science_outlined),
              ]),
              const SizedBox(height: NB.e32),
              PrimaryActionButton(
                label: eLogin ? tr('Entrar') : tr('Confirmar conta'),
                icon: Icons.check,
                onPressed: confirmar,
                aCarregar: aEnviar,
                textoACarregar: tr('A confirmar…'),
              ),
              const SizedBox(height: NB.e8),
              Center(
                child: TextButton(
                  onPressed: espera > 0 || aEnviar ? null : reenviar,
                  child: Text(espera > 0 ? tr('Reenviar código ({0}s)', [espera]) : tr('Reenviar código')),
                ),
              ),
            ]),
          ),
        ),
      );
}

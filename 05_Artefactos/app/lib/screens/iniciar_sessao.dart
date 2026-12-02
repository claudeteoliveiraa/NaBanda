import 'package:flutter/material.dart';
import '../controllers/session_controller.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/botao_acao_principal.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import 'codigo_verificacao.dart';
import 'recuperar_password.dart';
import '../i18n/traducoes.dart';

/// Entrar ou criar conta.
class LoginScreen extends StatefulWidget {
  final bool criarConta;
  const LoginScreen({super.key, this.criarConta = false});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final _emailValido = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  late bool register = widget.criarConta;
  bool aEnviar = false;
  bool tentou = false;
  bool verPassword = false;
  bool manterSessao = true;
  bool aceitouTermos = false;
  Map<String, String> errosServidor = {};

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void limparErrosServidor(String _) {
    if (errosServidor.isNotEmpty) setState(() => errosServidor = {});
  }

  // ---------- Validação ----------

  String? validarNome(String? v) {
    if (register && (v == null || v.trim().length < 2)) return tr('Indica o teu nome para continuar.');
    return errosServidor['nome'];
  }

  String? validarEmail(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return tr('Indica o email para continuar.');
    if (!_emailValido.hasMatch(t)) return tr('Email inválido. Confirma se tem @ e domínio (ex.: nome@gmail.com).');
    return errosServidor['email'];
  }

  String? validarPassword(String? v) {
    if (v == null || v.isEmpty) return tr('Indica a palavra-passe para continuar.');
    if (register && v.length < 6) return tr('Usa pelo menos 6 caracteres.');
    return errosServidor['password'];
  }

  /// Força da palavra-passe: 0 a 3.
  int get forca {
    final p = password.text;
    if (p.isEmpty) return 0;
    var pontos = 0;
    if (p.length >= 8) pontos++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) pontos++;
    if (RegExp(r'\d').hasMatch(p)) pontos++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) pontos++;
    if (p.length < 6) return 1;
    return pontos >= 3 ? 3 : (pontos >= 2 ? 2 : 1);
  }

  // ---------- Ações ----------

  Future<void> submit() async {
    if (aEnviar) return;
    setState(() {
      tentou = true;
      errosServidor = {};
    });
    if (!formKey.currentState!.validate()) return;

    setState(() => aEnviar = true);
    final sessao = SessionController.instance;
    try {
      // 1.º passo: o servidor confirma os dados e envia um código por email.
      final PedidoCodigo pedido = register
          ? await sessao.registar(name.text.trim(), email.text.trim(), password.text)
          : await sessao.entrar(email.text.trim(), password.text, manterSessao: manterSessao);
      if (!mounted) return;
      setState(() => aEnviar = false);
      // 2.º passo: escrever o código (confirmar email ou 2.º fator do login).
      await abrirCodigo(register ? TipoCodigo.registo : TipoCodigo.login, pedido);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 403 && e.dados['precisaVerificacao'] == true) {
        setState(() => aEnviar = false);
        await abrirCodigo(
          TipoCodigo.registo,
          PedidoCodigo(
            email: (e.dados['email'] ?? email.text.trim()).toString(),
            mensagem: e.mensagem,
            codigoDemo: e.dados['codigoDemo']?.toString(),
          ),
        );
        return;
      }
      if (e.status == 423) {
        await mostrarErro(context, e,
            titulo: tr('Conta bloqueada'), acao: tr('Redefinir palavra-passe'), aoCarregarAcao: abrirRecuperar);
        return;
      }
      setState(() => errosServidor = e.campos);
      formKey.currentState!.validate();
      await mostrarErro(context, e,
          titulo: register ? tr('Não foi possível criar a conta') : tr('Não foi possível entrar'));
    } catch (e) {
      if (mounted) await mostrarErro(context, e);
    } finally {
      if (mounted) setState(() => aEnviar = false);
    }
  }

  Future<void> abrirCodigo(TipoCodigo tipo, PedidoCodigo pedido) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CodigoScreen(tipo: tipo, pedido: pedido)),
    );
  }

  Future<void> abrirRecuperar() async {
    final emailAlterado = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => RecuperarPasswordScreen(emailInicial: email.text.trim())),
    );
    if (emailAlterado == null || !mounted) return;
    setState(() {
      register = false;
      email.text = emailAlterado;
      password.clear();
      errosServidor = {};
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('Já podes entrar com a nova palavra-passe.'))),
    );
  }

  void trocarModo() => setState(() {
        register = !register;
        tentou = false;
        errosServidor = {};
      });

  void verTermos() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Termos e privacidade')),
        content: Text(
          tr('O NaBanda é um protótipo académico (IADE). Usa apenas dados fictícios. As tuas moradas são privadas: só as vês tu e quem tiver o código que partilhares. A palavra-passe é guardada encriptada e os dados são tratados segundo o RGPD.'),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Percebi')))],
      ),
    );
  }

  // ---------- Ecrã ----------

  @override
  Widget build(BuildContext context) {
    final aviso = SessionController.instance.avisoSaida;
    return Scaffold(
      backgroundColor: NB.cartao,
      appBar: AppBar(backgroundColor: NB.cartao),
      body: Form(
        key: formKey,
        autovalidateMode: tentou ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
        child: AutofillGroup(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 32), children: [
            Text(register ? tr('Criar conta') : tr('Entrar'), style: NB.display()),
            const SizedBox(height: NB.e8),
            Text(
              register
                  ? tr('Cria a tua conta para começares a guardar e partilhar as tuas moradas.')
                  : tr('Bem-vinda de volta! Entra para veres as tuas moradas.'),
              style: NB.corpo(cor: NB.cinzento),
            ),
            const SizedBox(height: NB.e24),
            if (aviso != null) ...[
              MensagemEstado(aviso, tipo: TipoMensagem.erro),
              const SizedBox(height: NB.e16),
            ],
            if (register) ...[
              CampoTexto(
                rotulo: tr('Nome completo *'),
                icone: Icons.person_outline,
                controller: name,
                dica: tr('Ex.: Ana Silva'),
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                validator: validarNome,
                onChanged: limparErrosServidor,
              ),
              const SizedBox(height: NB.e16),
            ],
            CampoTexto(
              rotulo: tr('Email *'),
              icone: Icons.mail_outline,
              controller: email,
              dica: 'nome@exemplo.com',
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              validator: validarEmail,
              onChanged: limparErrosServidor,
            ),
            const SizedBox(height: NB.e16),
            CampoTexto(
              rotulo: tr('Palavra-passe *'),
              icone: Icons.lock_outline,
              controller: password,
              obscureText: !verPassword,
              autofillHints: [register ? AutofillHints.newPassword : AutofillHints.password],
              suffixIcon: IconButton(
                tooltip: verPassword ? tr('Esconder') : tr('Mostrar'),
                icon: Icon(verPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => verPassword = !verPassword),
              ),
              validator: validarPassword,
              onChanged: (v) {
                limparErrosServidor(v);
                if (register) setState(() {});
              },
              onFieldSubmitted: (_) => submit(),
            ),
            if (register) ...[
              const SizedBox(height: NB.e8),
              _BarraForca(forca: forca),
              const SizedBox(height: NB.e12),
              FormField<bool>(
                validator: (_) => aceitouTermos ? null : tr('Tens de aceitar os termos para criar a conta.'),
                builder: (estado) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Checkbox(
                      value: aceitouTermos,
                      side: BorderSide(color: estado.hasError ? NB.erro : NB.bordo, width: 1.5),
                      onChanged: (v) {
                        setState(() => aceitouTermos = v ?? false);
                        estado.didChange(v);
                      },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GestureDetector(
                          onTap: verTermos,
                          child: Text.rich(TextSpan(style: NB.corpoPequeno(), children: [
                            TextSpan(text: tr('Concordo com os ')),
                            TextSpan(
                                text: tr('Termos de Utilização'),
                                style: NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
                            const TextSpan(text: ' e a '),
                            TextSpan(
                                text: tr('Política de Privacidade'),
                                style: NB.corpoPequeno(cor: NB.vermelho, peso: FontWeight.w600)),
                            const TextSpan(text: '.'),
                          ])),
                        ),
                      ),
                    ),
                  ]),
                  if (estado.hasError)
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(estado.errorText!, style: NB.legenda(cor: NB.erro, peso: FontWeight.w600)),
                    ),
                ]),
              ),
            ] else ...[
              const SizedBox(height: NB.e8),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Manter sessão iniciada'), style: NB.corpo(peso: FontWeight.w500)),
                    Text(
                      manterSessao
                          ? tr('Ficas com sessão iniciada 30 dias neste telemóvel.')
                          : tr('A sessão termina ao fechar a app (máx. 12 h).'),
                      style: NB.legenda(),
                    ),
                  ]),
                ),
                Switch(value: manterSessao, onChanged: (v) => setState(() => manterSessao = v)),
              ]),
            ],
            const SizedBox(height: NB.e24),
            PrimaryActionButton(
              label: register ? tr('Criar conta') : tr('Entrar'),
              icon: Icons.arrow_forward,
              seta: true,
              onPressed: submit,
              aCarregar: aEnviar,
              textoACarregar: tr('A verificar…'),
            ),
            if (!register)
              Center(
                child: TextButton(
                  onPressed: aEnviar ? null : abrirRecuperar,
                  child: Text(tr('Esqueci-me da palavra-passe')),
                ),
              ),
            const SizedBox(height: NB.e8),
            Row(children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: NB.e12),
                child: Text(register ? tr('já és dos nossos?') : tr('ainda não tens conta?'), style: NB.legenda()),
              ),
              const Expanded(child: Divider()),
            ]),
            const SizedBox(height: NB.e8),
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: aEnviar ? null : trocarModo,
                child: Text(register ? tr('Entrar') : tr('Criar conta')),
              ),
            ),
            const SizedBox(height: NB.e24),
            Text(
              tr('Contas de teste: palavra-passe nabanda123. Após 3 tentativas erradas a conta fica bloqueada.'),
              textAlign: TextAlign.center,
              style: NB.legenda(),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Barra de força da palavra-passe (3 segmentos).
class _BarraForca extends StatelessWidget {
  final int forca;
  const _BarraForca({required this.forca});

  @override
  Widget build(BuildContext context) {
    final (String texto, Color cor) = switch (forca) {
      0 => ('', NB.desativado),
      1 => (tr('Palavra-passe fraca'), NB.erro),
      2 => (tr('Palavra-passe média'), const Color(0xFFB7791F)),
      _ => (tr('Palavra-passe forte'), NB.sucesso),
    };
    return Row(children: [
      for (var i = 0; i < 3; i++) ...[
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              color: i < forca ? cor : NB.desativado,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        const SizedBox(width: 6),
      ],
      SizedBox(
        width: 140,
        child: Text(texto, textAlign: TextAlign.right, style: NB.legenda(cor: cor, peso: FontWeight.w600)),
      ),
    ]);
  }
}

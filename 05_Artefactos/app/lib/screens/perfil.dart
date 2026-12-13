import 'package:flutter/material.dart';

import '../controllers/address_controller.dart';
import '../controllers/grupo_controller.dart';
import '../controllers/session_controller.dart';
import '../controllers/idioma_controller.dart';
import '../controllers/tema_controller.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import '../widgets/componentes.dart';
import '../widgets/dialogo_erro.dart';
import 'gerir_grupos.dart';
import '../i18n/traducoes.dart';

class ProfileScreen extends StatefulWidget {
  final String? userName, email;
  final VoidCallback onLogin, onLogout;
  final VoidCallback? onBack;
  const ProfileScreen({
    super.key,
    required this.userName,
    required this.email,
    required this.onLogin,
    required this.onLogout,
    this.onBack,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<SessaoAtiva>? sessoes;
  String? erroSessoes;

  @override
  void initState() {
    super.initState();
    carregarSessoes();
    GrupoController.instance.carregarSeFaltar().then((_) {
      if (mounted) setState(() {});
    }).ignore();
  }

  Future<void> carregarSessoes() async {
    try {
      final lista = await ApiService.listarSessoes();
      if (mounted) setState(() => sessoes = lista);
    } catch (e) {
      if (mounted) setState(() => erroSessoes = mensagemDeErro(e));
    }
  }

  Future<void> sairDeTodos() async {
    final ok = await perguntar(context,
        titulo: tr('Terminar em todos os dispositivos?'),
        mensagem: tr('A sessão termina em todos os telemóveis onde entraste, incluindo este.'),
        sim: tr('Terminar todas'));
    if (ok) await SessionController.instance.sair(todas: true);
  }

  /// RGPD: o utilizador pode apagar a conta e todos os seus dados.
  Future<void> eliminarConta() async {
    final apagada = await showDialog<bool>(context: context, builder: (_) => const _DialogoEliminarConta());
    if (apagada == true) {
      await SessionController.instance.sair(aviso: tr('A tua conta e todos os teus dados foram eliminados.'));
    }
  }

  String quando(DateTime? d) {
    if (d == null) return '';
    final dif = DateTime.now().difference(d);
    if (dif.inMinutes < 1) return tr('agora');
    if (dif.inHours < 1) return tr('há {0} min', [dif.inMinutes]);
    if (dif.inDays < 1) return tr('há {0} h', [dif.inHours]);
    return tr('há {0} dia(s)', [dif.inDays]);
  }

  Widget _numero(String valor, String rotulo) => Expanded(
        child: Column(children: [
          Text(valor, style: NB.titulo1(cor: NB.branco)),
          Text(rotulo, style: NB.legenda(cor: Colors.white70)),
        ]),
      );

  Widget _opcao({required IconData icone, required String titulo, String? sub, required VoidCallback onTap}) => Material(
        color: NB.cartao,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              IconeBola(icone, tamanho: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titulo, style: NB.corpo(peso: FontWeight.w600)),
                  if (sub != null) Text(sub, style: NB.legenda()),
                ]),
              ),
              Icon(Icons.chevron_right, color: NB.bordo),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final moradas = AddressController.instance.addresses;
    final grupos = GrupoController.instance.grupos;
    return ColoredBox(
      color: NB.fundo,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 120), children: [
        if (widget.onBack != null)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(tooltip: tr('Voltar'), icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
          ),
        Aparecer(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 230,
              child: FundoMarca(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      AvatarIniciais(nome: widget.userName, tamanho: 58),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(widget.userName ?? tr('O teu perfil'),
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.titulo1(cor: NB.branco)),
                          Text(widget.email ?? '',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: NB.corpoPequeno(cor: Colors.white70)),
                        ]),
                      ),
                    ]),
                    const Spacer(),
                    Vidro(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(children: [
                        _numero('${moradas.where((m) => m.minha).length}', tr('criadas')),
                        _numero('${moradas.where((m) => !m.minha).length}', tr('guardadas')),
                        _numero('${grupos.length}', tr('grupos')),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Aparecer(
          ordem: 1,
          child: _opcao(
            icone: Icons.account_tree_rounded,
            titulo: tr('Os meus grupos'),
            sub: tr('Casa, Família, Amigos, Trabalho e subgrupos'),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const GerirGruposScreen()));
              if (mounted) setState(() {});
            },
          ),
        ),
        const SizedBox(height: 10),
        Aparecer(
          ordem: 2,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconeBola(NB.escuro ? Icons.dark_mode_rounded : Icons.light_mode_rounded, tamanho: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Aparência'), style: NB.corpo(peso: FontWeight.w600)),
                    Text(tr('Automático segue o modo do telemóvel'), style: NB.legenda()),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: ControladorTema.instance,
                builder: (context, _) => SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ModoTema>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: NB.vermelho,
                      selectedForegroundColor: NB.branco,
                      foregroundColor: NB.preto,
                      backgroundColor: NB.campo,
                      side: BorderSide(color: NB.campo),
                    ),
                    segments: [
                      for (final m in ModoTema.values)
                        ButtonSegment(value: m, icon: Icon(m.icone, size: 18), label: Text(tr(m.nome))),
                    ],
                    selected: {ControladorTema.instance.modo},
                    onSelectionChanged: (s) => ControladorTema.instance.mudar(s.first),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Aparecer(
          ordem: 3,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(20)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const IconeBola(Icons.translate_rounded, tamanho: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Idioma'), style: NB.corpo(peso: FontWeight.w600)),
                    Text(tr('Automático segue o idioma do telemóvel'), style: NB.legenda()),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: ControladorIdioma.instance,
                builder: (context, _) => SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ModoIdioma>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: NB.vermelho,
                      selectedForegroundColor: NB.branco,
                      foregroundColor: NB.preto,
                      backgroundColor: NB.campo,
                      side: BorderSide(color: NB.campo),
                    ),
                    segments: [
                      for (final m in ModoIdioma.values)
                        ButtonSegment(
                          value: m,
                          label: Text(m == ModoIdioma.sistema ? tr(m.nome) : m.nome),
                        ),
                    ],
                    selected: {ControladorIdioma.instance.modo},
                    onSelectionChanged: (s) => ControladorIdioma.instance.mudar(s.first),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),
        Sobretitulo(tr('Sessões ativas no servidor')),
        const SizedBox(height: NB.e12),
        if (erroSessoes != null)
          MensagemEstado(erroSessoes!, tipo: TipoMensagem.erro)
        else if (sessoes == null)
          const Padding(padding: EdgeInsets.all(NB.e16), child: Center(child: CircularProgressIndicator()))
        else
          for (final s in sessoes!)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(color: NB.cartao, borderRadius: BorderRadius.circular(20)),
              child: ListTile(
                leading: Icon(s.atual ? Icons.smartphone : Icons.devices_other, color: s.atual ? NB.vermelho : NB.cinzento),
                title: Text(s.dispositivo),
                subtitle: Text('${s.atual ? tr('Este telemóvel · ') : ''}usada ${quando(s.ultimoUso)}'
                    '${s.persistente ? tr(' · 30 dias') : ' · 12 h'}'),
              ),
            ),
        const SizedBox(height: NB.e24),
        SizedBox(
          height: 52,
          child: OutlinedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            label: Text(tr('Terminar sessão')),
          ),
        ),
        const SizedBox(height: NB.e8),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: NB.erro),
            onPressed: sairDeTodos,
            child: Text(tr('Terminar sessão em todos os dispositivos')),
          ),
        ),
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: NB.erro),
            onPressed: eliminarConta,
            icon: const Icon(Icons.delete_forever_outlined, size: 18),
            label: Text(tr('Eliminar conta')),
          ),
        ),
        const SizedBox(height: NB.e24),
      ]),
    );
  }
}

/// Confirmação para eliminar a conta: explica o que é apagado e pede a palavra-passe.
class _DialogoEliminarConta extends StatefulWidget {
  const _DialogoEliminarConta();

  @override
  State<_DialogoEliminarConta> createState() => _DialogoEliminarContaState();
}

class _DialogoEliminarContaState extends State<_DialogoEliminarConta> {
  final password = TextEditingController();
  String? erro;
  bool aApagar = false;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> confirmar() async {
    if (password.text.isEmpty) {
      setState(() => erro = tr('Indica a palavra-passe.'));
      return;
    }
    setState(() {
      aApagar = true;
      erro = null;
    });
    try {
      await ApiService.eliminarConta(password.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          aApagar = false;
          erro = e is ApiException && e.campos['password'] != null ? e.campos['password'] : mensagemDeErro(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr('Eliminar conta?')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('As tuas moradas, fotografias, grupos e links de partilha são apagados para sempre. Esta ação não pode ser desfeita.')),
          const SizedBox(height: 16),
          TextField(
            controller: password,
            obscureText: true,
            autofocus: true,
            decoration: InputDecoration(labelText: tr('Palavra-passe'), errorText: erro),
            onSubmitted: (_) => confirmar(),
          ),
        ]),
        actions: [
          TextButton(onPressed: aApagar ? null : () => Navigator.pop(context, false), child: Text(tr('Cancelar'))),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: NB.erro),
            onPressed: aApagar ? null : confirmar,
            child: aApagar
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(tr('Eliminar')),
          ),
        ],
      );
}

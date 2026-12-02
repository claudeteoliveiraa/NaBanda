import 'dart:async';

import 'package:flutter/foundation.dart';

import '../i18n/traducoes.dart';
import '../models/fotografia.dart';
import 'grupo_controller.dart';
import 'session_controller.dart';
import '../models/morada.dart';
import '../models/armazenamento_moradas.dart';
import '../services/api_service.dart';
import '../services/armazenamento_local.dart';

class AddressController {
  AddressController._();

  static final AddressController instance = AddressController._();

  final AddressStore _store = AddressStore.instance;

  List<Address> get addresses => _store.items;

  // ---------- Modo offline ----------

  /// true = a última tentativa de falar com o servidor falhou por falta de rede.
  /// O ecrã principal mostra um aviso enquanto isto for true.
  final ValueNotifier<bool> semRede = ValueNotifier(false);

  /// Quantas moradas criadas sem internet ainda faltam enviar.
  final ValueNotifier<int> porEnviar = ValueNotifier(0);

  /// Quando as moradas vieram do servidor pela última vez (para "dados de há 2 h").
  DateTime? ultimaSincronizacao;

  List<MoradaPendente> _pendentes = [];
  Timer? _tentativa;
  bool _aEnviar = false;

  String get _conta => SessionController.instance.email ?? 'anonimo';

  void _juntar(List<Address> doServidor) {
    _store.replaceAll([..._pendentes.map((p) => p.comoMorada()), ...doServidor]);
    porEnviar.value = _pendentes.length;
  }

  // Carregar as moradas: do servidor se houver rede; senão, a cópia guardada no telemóvel.
  Future<void> loadFromApi() async {
    _pendentes = await ArmazenamentoLocal.lerPendentes(_conta);
    try {
      final result = await ApiService.getAddresses();
      semRede.value = false;
      ultimaSincronizacao = DateTime.now();
      _juntar(result);
      unawaited(ArmazenamentoLocal.guardarMoradas(_conta, result));
      if (_pendentes.isNotEmpty) unawaited(sincronizarPendentes());
    } on ApiException catch (e) {
      if (!e.semLigacao) rethrow;
      final guardadas = await ArmazenamentoLocal.lerMoradas(_conta);
      if (guardadas == null && _pendentes.isEmpty) rethrow; // nunca abriu com rede: não há nada para mostrar
      semRede.value = true;
      ultimaSincronizacao = await ArmazenamentoLocal.ultimaSincronizacao(_conta);
      _juntar(guardadas ?? const []);
      _agendarTentativa();
    }
  }

  /// Envia para o servidor as moradas criadas sem internet.
  Future<void> sincronizarPendentes() async {
    if (_aEnviar || _pendentes.isEmpty) return;
    _aEnviar = true;
    try {
      for (final p in List.of(_pendentes)) {
        Address criada;
        try {
          criada = await ApiService.createAddress(
            nome: p.nome,
            referencias: p.referencias,
            latitude: p.latitude,
            longitude: p.longitude,
            fotos: p.fotos,
            grupo: p.grupo,
          );
        } on ApiException catch (e) {
          if (e.semLigacao) {
            semRede.value = true;
            _agendarTentativa();
            return;
          }
          continue; // erro de validação: fica na fila para a pessoa ver
        }
        _pendentes.removeWhere((x) => x.idTemporario == p.idTemporario);
        await ArmazenamentoLocal.guardarPendentes(_conta, _pendentes);
        await ArmazenamentoLocal.apagarFotos(p);
        _store.replaceAll([for (final a in addresses) a.id == p.idTemporario ? criada : a]);
        porEnviar.value = _pendentes.length;
      }
      semRede.value = false;
      GrupoController.instance.carregar().ignore();
    } finally {
      _aEnviar = false;
    }
  }

  /// Sem rede: tenta outra vez daqui a 20 segundos (até conseguir).
  void _agendarTentativa() {
    _tentativa?.cancel();
    _tentativa = Timer(const Duration(seconds: 20), () async {
      try {
        await loadFromApi();
      } catch (_) {
        _agendarTentativa();
      }
    });
  }

  /// Ao terminar a sessão.
  void limparOffline() {
    _tentativa?.cancel();
    _pendentes = [];
    porEnviar.value = 0;
    semRede.value = false;
  }

  void _soComRede(Address a) {
    if (a.pendente) {
      throw ApiException(
          tr('Esta morada ainda não foi enviada para o servidor. Assim que houver internet podes partilhá-la e editá-la.'));
    }
  }

  // Pesquisar moradas
  List<Address> search(String query) {
    final term = query.trim().toLowerCase();

    if (term.isEmpty) return addresses;

    return addresses.where((address) =>
    address.name.toLowerCase().contains(term) ||
        address.displayCode.toLowerCase().contains(term) ||
        address.references.toLowerCase().contains(term)
    ).toList(growable: false);
  }

  // Procurar morada pelo ID ou código (só nas moradas já carregadas)
  Address? findById(String id) => _store.findById(id);

  // Procurar morada pelo código: primeiro no telemóvel, depois no servidor.
  // Devolve null se o código não existir.
  Future<Address?> procurarPorCodigo(String codigo) async {
    final local = findById(codigo);
    if (local != null) return local;
    try {
      return await ApiService.getAddressByCode(codigo);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  // Criar morada: grava na base de dados (com as fotografias) através da API
  // e junta-a ao início da lista local.
  Future<Address> create({
    required String name,
    required double latitude,
    required double longitude,
    required String references,
    required List<FotoNova> fotos,
    int? grupo,
  }) async {
    try {
      final created = await ApiService.createAddress(
        grupo: grupo,
        nome: name,
        referencias: references,
        latitude: latitude,
        longitude: longitude,
        fotos: fotos,
      );
      _store.replaceAll([created, ...addresses]);
      GrupoController.instance.carregar().ignore();
      return created;
    } on ApiException catch (e) {
      if (!e.semLigacao) rethrow;
      // Sem internet: fica guardada no telemóvel e é enviada quando houver rede.
      final pendente = MoradaPendente(
        idTemporario: 'pendente-${DateTime.now().millisecondsSinceEpoch}',
        nome: name,
        referencias: references,
        latitude: latitude,
        longitude: longitude,
        grupo: grupo,
        fotos: await ArmazenamentoLocal.copiarFotos(fotos),
      );
      _pendentes = [..._pendentes, pendente];
      await ArmazenamentoLocal.guardarPendentes(_conta, _pendentes);
      final morada = pendente.comoMorada();
      _store.replaceAll([morada, ...addresses]);
      porEnviar.value = _pendentes.length;
      semRede.value = true;
      _agendarTentativa();
      return morada;
    }
  }

  // Editar morada no servidor e atualizar a lista local
  Future<Address> atualizar(
    Address address, {
    required String name,
    required String references,
    double? latitude,
    double? longitude,
    bool mudarGrupo = false,
    int? grupo,
  }) async {
    _soComRede(address);
    final nova = await ApiService.updateAddress(
      address.id,
      mudarGrupo: mudarGrupo,
      grupo: grupo,
      nome: name,
      referencias: references,
      latitude: latitude,
      longitude: longitude,
    );
    _store.replaceAll([for (final a in addresses) a.id == nova.id ? nova : a]);
    return nova;
  }

  void _trocar(Address nova) {
    final existe = addresses.any((a) => a.id == nova.id);
    _store.replaceAll(existe ? [for (final a in addresses) a.id == nova.id ? nova : a] : [nova, ...addresses]);
  }

  // Mudar de grupo (null = sem grupo) — serve para as minhas e para as guardadas
  Future<Address> mudarGrupo(Address address, int? grupo) async {
    _soComRede(address);
    final nova = await ApiService.organizarMorada(address.id, mudarGrupo: true, grupo: grupo);
    _trocar(nova);
    GrupoController.instance.carregar().ignore(); // atualiza os totais
    return nova;
  }

  // Marcar / desmarcar como favorita
  Future<Address> alternarFavorita(Address address) async {
    _soComRede(address);
    final nova = await ApiService.organizarMorada(address.id, favorita: !address.favorita);
    _trocar(nova);
    return nova;
  }

  // Guardar a morada de outra pessoa (ex.: da avó) num grupo
  Future<Address> guardarDeOutraPessoa(String codigo, {int? grupo}) async {
    final nova = await ApiService.guardarMorada(codigo, grupo: grupo);
    _trocar(nova);
    GrupoController.instance.carregar().ignore();
    return nova;
  }

  // Tirar da minha lista uma morada de outra pessoa
  Future<void> retirar(Address address) async {
    await ApiService.retirarMorada(address.id);
    _store.delete(address);
    GrupoController.instance.carregar().ignore();
  }

  // Está na minha lista? (as minhas ou as que guardei)
  bool naMinhaLista(Address address) => addresses.any((a) => a.id == address.id);

  // Eliminar morada no servidor e tirá-la da lista local
  Future<void> eliminar(Address address) async {
    if (address.pendente) {
      // Ainda só existe no telemóvel: basta tirá-la da fila.
      final p = _pendentes.where((x) => x.idTemporario == address.id).toList();
      _pendentes.removeWhere((x) => x.idTemporario == address.id);
      await ArmazenamentoLocal.guardarPendentes(_conta, _pendentes);
      for (final x in p) {
        await ArmazenamentoLocal.apagarFotos(x);
      }
      porEnviar.value = _pendentes.length;
      _store.delete(address);
      return;
    }
    await ApiService.deleteAddress(address.id);
    _store.delete(address);
  }

  // Tirar da lista local (sem servidor)
  void delete(Address address) => _store.delete(address);
}

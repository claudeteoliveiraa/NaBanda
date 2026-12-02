import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../i18n/traducoes.dart';
import 'estatistica_gps.dart';

/// Falha ao obter a localização, com mensagem pronta a mostrar e (opcional) definições a abrir.
class ErroLocalizacao implements Exception {
  final String mensagem;
  final Future<bool> Function()? abrirDefinicoes;
  ErroLocalizacao(this.mensagem, {this.abrirDefinicoes});

  @override
  String toString() => mensagem;
}

/// GPS do telemóvel (usado no Início, no Mapa e em Criar morada).
class LocalizacaoService {
  LocalizacaoService._();

  /// Centro do mapa quando ainda não há GPS: Lisboa (Baixa).
  static const LatLng centroPadrao = LatLng(38.7110, -9.1366);

  /// Última posição conhecida nesta sessão da app.
  static Position? ultima;

  static LatLng? get ultimaLatLng =>
      ultima == null ? null : LatLng(ultima!.latitude, ultima!.longitude);

  static LatLng paraLatLng(Position p) => LatLng(p.latitude, p.longitude);

  /// Pede permissão (se for preciso) e devolve a posição atual do telemóvel.
  static Future<Position> obter() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw ErroLocalizacao(
          tr('A localização do telemóvel está desligada. Liga o GPS e tenta novamente.'),
          abrirDefinicoes: Geolocator.openLocationSettings);
    }
    var permissao = await Geolocator.checkPermission();
    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
    }
    if (permissao == LocationPermission.denied) {
      throw ErroLocalizacao(tr('Sem permissão de localização não é possível saber onde estás. Podes escolher o ponto tocando no mapa.'));
    }
    if (permissao == LocationPermission.deniedForever) {
      throw ErroLocalizacao(tr('A permissão de localização foi recusada. Ativa-a nas definições da app.'),
          abrirDefinicoes: Geolocator.openAppSettings);
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 20),
        ),
      );
      ultima = pos;
      return pos;
    } on TimeoutException {
      final anterior = await Geolocator.getLastKnownPosition();
      if (anterior != null) {
        ultima = anterior;
        return anterior;
      }
      throw ErroLocalizacao(tr('Não foi possível obter a posição a tempo. Sai para um local aberto e tenta novamente.'));
    }
  }

  /// Faz várias leituras seguidas do GPS (para a análise estatística em estatistica_gps.dart).
  /// Pára quando tiver [quantidade] leituras ou ao fim de [limite] — o que acontecer primeiro.
  /// [aoLer] recebe o número de leituras feitas (para mostrar o progresso).
  static Future<List<LeituraGps>> obterLeituras({
    int quantidade = 8,
    Duration limite = const Duration(seconds: 8),
    void Function(int feitas)? aoLer,
  }) async {
    final primeira = await obter(); // trata das permissões e de GPS desligado
    final leituras = <LeituraGps>[LeituraGps(primeira.latitude, primeira.longitude, primeira.accuracy)];
    aoLer?.call(leituras.length);

    final fim = Completer<void>();
    final sub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 0),
    ).listen((p) {
      leituras.add(LeituraGps(p.latitude, p.longitude, p.accuracy));
      ultima = p;
      aoLer?.call(leituras.length);
      if (leituras.length >= quantidade && !fim.isCompleted) fim.complete();
    }, onError: (_) {
      if (!fim.isCompleted) fim.complete();
    });
    await fim.future.timeout(limite, onTimeout: () {});
    await sub.cancel();
    return leituras;
  }

  /// Só devolve a posição se a permissão já tiver sido dada (não mostra pedidos).
  static Future<Position?> obterSemPedir() async {
    try {
      final permissao = await Geolocator.checkPermission();
      final autorizado = permissao == LocationPermission.whileInUse ||
          permissao == LocationPermission.always;
      if (!autorizado || !await Geolocator.isLocationServiceEnabled()) return ultima;
      return await obter();
    } catch (_) {
      return ultima;
    }
  }

  /// Posição em tempo real (atualiza quando o telemóvel se mexe 5 m).
  static Stream<Position> acompanhar() => Geolocator.getPositionStream(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
      );
}

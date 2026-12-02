import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import '../tema/nabanda_tema.dart';

const _esri = 'https://server.arcgisonline.com/ArcGIS/rest/services';

/// Imagens do mapa (Esri): mapa de ruas no modo claro e mapa cinzento-escuro no modo escuro.
/// No modo escuro são 2 camadas: o fundo e, por cima, os nomes das ruas e das terras.
List<Widget> camadasMapa() => NB.escuro
    ? [
        TileLayer(
          key: const ValueKey('mapa-escuro'),
          urlTemplate: '$_esri/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
          userAgentPackageName: 'pt.iade.nabanda',
          maxNativeZoom: 16,
        ),
        TileLayer(
          key: const ValueKey('mapa-escuro-nomes'),
          urlTemplate: '$_esri/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
          userAgentPackageName: 'pt.iade.nabanda',
          maxNativeZoom: 16,
        ),
      ]
    : [
        TileLayer(
          key: const ValueKey('mapa-claro'),
          urlTemplate: '$_esri/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
          userAgentPackageName: 'pt.iade.nabanda',
        ),
      ];

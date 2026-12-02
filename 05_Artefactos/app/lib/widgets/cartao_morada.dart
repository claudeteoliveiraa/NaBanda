import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/morada.dart';
import '../services/api_service.dart';
import '../tema/nabanda_tema.dart';
import 'foto_rede.dart';
import '../i18n/traducoes.dart';

/// Cartão de morada: foto à esquerda, nome, referência, código e ações rápidas.
class AddressCard extends StatelessWidget {
  final Address address;
  final VoidCallback onTap;
  final VoidCallback? onPartilhar;
  final VoidCallback? onEditar;
  final VoidCallback? onDelete;

  const AddressCard({
    super.key,
    required this.address,
    required this.onTap,
    this.onPartilhar,
    this.onEditar,
    this.onDelete,
  });

  Future<void> copiarCodigo(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: address.displayCode));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Código {0} copiado.', [address.displayCode]))));
  }

  @override
  Widget build(BuildContext context) {
    final foto = address.fotografias.isEmpty ? null : address.fotografias.first;
    final semFoto = Container(
      width: 84,
      height: 84,
      color: NB.tinta,
      child: const Icon(Icons.home_outlined, color: NB.vermelho, size: 32),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: foto == null
                  ? semFoto
                  : FotoRede(ApiService.fotoUrl(foto.url),
                      width: 84, height: 84, fit: BoxFit.cover, errorBuilder: (_, __, ___) => semFoto),
            ),
            const SizedBox(width: NB.e12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(address.name, style: NB.titulo3(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  SizedBox(
                    width: 36,
                    height: 32,
                    child: PopupMenuButton<String>(
                      tooltip: tr('Mais opções'),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert, size: 20),
                      onSelected: (op) {
                        if (op == 'ver') onTap();
                        if (op == 'partilhar') onPartilhar?.call();
                        if (op == 'editar') onEditar?.call();
                        if (op == 'copiar') copiarCodigo(context);
                        if (op == 'eliminar') onDelete?.call();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'ver', child: Text(tr('Ver detalhes'))),
                        if (onPartilhar != null) PopupMenuItem(value: 'partilhar', child: Text(tr('Partilhar'))),
                        if (onEditar != null) PopupMenuItem(value: 'editar', child: Text(tr('Editar'))),
                        PopupMenuItem(value: 'copiar', child: Text(tr('Copiar código'))),
                        if (onDelete != null) PopupMenuItem(value: 'eliminar', child: Text(tr('Eliminar'))),
                      ],
                    ),
                  ),
                ]),
                Text(address.references.isEmpty ? tr('Sem referências') : address.references,
                    style: NB.corpoPequeno(), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.tag, size: 14, color: NB.vermelho),
                  const SizedBox(width: 4),
                  Text(address.displayCode, style: NB.legenda(cor: NB.preto, peso: FontWeight.w600)),
                ]),
                const SizedBox(height: 4),
                Wrap(children: [
                  if (onEditar != null)
                    _AcaoPequena(icone: Icons.edit_outlined, texto: tr('Editar'), onTap: onEditar!)
                  else
                    _AcaoPequena(icone: Icons.visibility_outlined, texto: tr('Ver'), onTap: onTap),
                  if (onDelete != null)
                    _AcaoPequena(icone: Icons.delete_outline, texto: tr('Eliminar'), onTap: onDelete!, destaque: true)
                  else if (onPartilhar != null)
                    _AcaoPequena(icone: Icons.share_outlined, texto: tr('Partilhar'), onTap: onPartilhar!, destaque: true),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _AcaoPequena extends StatelessWidget {
  final IconData icone;
  final String texto;
  final VoidCallback onTap;
  final bool destaque;
  const _AcaoPequena({required this.icone, required this.texto, required this.onTap, this.destaque = false});

  @override
  Widget build(BuildContext context) {
    final cor = destaque ? NB.vermelho : NB.preto;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 14, 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icone, size: 16, color: cor),
          const SizedBox(width: 4),
          Text(texto, style: NB.legenda(cor: cor, peso: FontWeight.w600)),
        ]),
      ),
    );
  }
}

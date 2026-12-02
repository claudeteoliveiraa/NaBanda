# NaBanda — protótipo Flutter

# Organização do projeto
 
## Elementos do Grupo:

Claudete Oliveira — 20250609

Jose Luemba — 20251276

Silva Nlenvo — 20251454

Subhan Haji — 20240686

A estrutura segue a separação pedida para o projeto final:

- `lib/models/`: classes que representam as entidades e o repositório local (`Address`, `AddressStore`).
- `lib/data/`: dados fictícios iniciais para demonstração (`sample_addresses.dart`).
- `lib/controllers/`: lógica de consulta, pesquisa, criação/remoção de moradas e sessão (`AddressController`, `SessionController`).
- `lib/screens/`: um ficheiro por ecrã (início, mapa, moradas guardadas, criação, detalhes, leitura QR, perfil e login).
- `lib/widgets/`: componentes reutilizáveis, como logótipo, cartão de morada e botão principal.

## Funcionalidades do protótipo

- Criar moradas com nome, coordenadas, referências e fotografia.
- Gerar um QR único por morada e lê-lo dentro da aplicação.
- Pesquisar moradas por nome, código ou pontos de referência.
- Consultar e apagar moradas guardadas.
- Ver o mapa e abrir as coordenadas no Google Maps.
- Navegar entre ecrãs sem backend.
- Login/registo apenas demonstrativo, sem autenticação real.

## Como executar

1. Descomprime o ZIP e abre a pasta `NaBanda` no Android Studio ou VS Code.
2. Executa `flutter pub get`.
3. Seleciona um emulador ou dispositivo e executa `flutter run`.

## Nota sobre os dados

O projeto mantém-se deliberadamente sem backend. `data/sample_addresses.dart` fornece uma morada fictícia para demonstração e `AddressStore` guarda as alterações em memória enquanto a aplicação está aberta. Ao fechar a aplicação, as moradas criadas perdem-se. As fotografias são selecionadas no dispositivo e o login é simulado.

## Como o código responde ao slide

1. **Classes para entidades principais:** `Address` representa uma morada.
2. **Dados fictícios em `data/`:** `sample_addresses.dart` contém os dados iniciais.
3. **Filtros e alterações em controllers:** `AddressController` centraliza pesquisa, consulta, criação e remoção; `SessionController` gere a sessão demonstrativa.
4. **Widgets comuns:** `AddressCard` e `PrimaryActionButton` são reutilizados em vários ecrãs.
5. **Separação de ecrãs:** cada ecrã está isolado em `lib/screens/`.
6. **Navegação sem backend:** `AppShell` gere a navegação e os dados locais mantêm o protótipo funcional sem servidor.

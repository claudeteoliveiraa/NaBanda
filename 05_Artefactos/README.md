# Artefactos — código e base de dados do NaBanda

| Pasta | Conteúdo |
|---|---|
| `app/` | Aplicação móvel em Flutter/Dart (Android e iOS), organizada em MVC |
| `servidor/` | API REST em Node.js + Express |
| `base_de_dados/` | `create.sql`, `populate.sql`, `queries.sql` (MySQL) |

## 1. Base de dados (MySQL / MAMP)
1. Liga o MAMP (MySQL na porta 8889, utilizador `root`, palavra-passe `root`).
2. No phpMyAdmin ou no MySQL Workbench, corre `base_de_dados/create.sql` e depois `base_de_dados/populate.sql`.

## 2. Servidor
```bash
cd servidor
npm install
npm run migrar      # atualiza a BD e define a palavra-passe das contas de teste (nabanda123)
node server.js      # http://localhost:3000
npm test            # testes automáticos da API
```
Email opcional (códigos de verificação): `SMTP_USER=... SMTP_PASS=... node server.js`.
Sem email configurado, os códigos aparecem no terminal.

## 3. App
```bash
cd app
flutter pub get
flutter run                 # emulador / simulador
flutter run --release       # telemóvel real (necessário no iPhone para os deep links)
flutter test                # testes (inclui a estatística + Monte Carlo do GPS)
```
Num telemóvel real, põe o IP do computador em `lib/services/api_service.dart` → `ipTelemovelReal`.
O telemóvel tem de estar na mesma rede Wi-Fi.

## Deep links
`nabanda://morada/NAB-XXXX` (morada) ou `nabanda://morada/NBP-XXXX` (partilha temporária).
- Android: `adb shell am start -W -a android.intent.action.VIEW -d "nabanda://morada/NAB-XXXX"`
- iOS (simulador): `xcrun simctl openurl booted "nabanda://morada/NAB-XXXX"`

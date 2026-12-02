# NaBanda — A tua localização, sempre por perto

Aplicação móvel que transforma a localização GPS numa **morada digital**: o ponto exato da entrada, referências, fotografias, um código único (NAB-…), QR Code e partilha por deep link `nabanda://`.

**Grupo 01** — Claudete Oliveira (20250609) · José Luemba (20251276) · Silva Nlenvo (20251454) · Subhan Haji (20240686)
Licenciatura em Engenharia Informática · IADE — Universidade Europeia · 2026-2027, 3.º semestre

## 📄 Documentos

| Documento | Ficheiros |
|---|---|
| Proposta inicial (1.ª entrega) | [Markdown](04_Documentacao_Tecnica/Documentos/proposta-v1.md) · [PDF](04_Documentacao_Tecnica/Documentos/g01-proposta-v1.pdf) |
| Relatório intermédio (2.ª entrega) | *a adicionar* — `g01-relatorio-intermedio.pdf` |
| Relatório final (3.ª entrega) | *a adicionar* — `g01-relatorio-final.pdf` |
| Manual do utilizador | *a adicionar* |
| Documentação REST | *a adicionar* |
| Diagrama de classes | *a adicionar* |
| Dicionário de Dados e Guia de Dados | *a adicionar* |
| Modelo conceptual e lógico da BD | [Conceptual](04_Documentacao_Tecnica/diagramas/modelo_conceptual.png) · [Lógico](04_Documentacao_Tecnica/diagramas/modelo_logico.png) |

## 🗂️ Estrutura do repositório

```
NaBanda/
├── 00_Identificacao/          info.md (metadados do projeto)
├── 01_Memoria_Descritiva/     memoria.md
├── 02_Imagens/                imagens do processo, mockups, testes e produto final
├── 03_Videos/                 demonstracao.mp4 · apresentacao.mp4
├── 04_Documentacao_Tecnica/   Documentos/ (relatórios) · diagramas/
├── 05_Artefactos/             app/ (Flutter) · servidor/ (Node.js) · base_de_dados/ (SQL)
├── 06_Dados_Investigacao/     protocolo e resultados dos testes de usabilidade
└── 07_Autorizacoes/           consentimentos dos participantes
```

## 🧱 Arquitetura

```
App Flutter (Android / iOS)  ──HTTP/JSON (REST)──▶  Servidor Node.js + Express  ──SQL──▶  MySQL
   models · controllers ·                              routes · services ·
   screens · services · widgets                        middleware (autenticação)
```

## ▶️ Como executar

Instruções completas em [05_Artefactos/README.md](05_Artefactos/README.md).

1. **Base de dados:** importar `05_Artefactos/base_de_dados/create.sql` e depois `populate.sql` no MySQL (MAMP).
2. **Servidor:** `cd 05_Artefactos/servidor && npm install && npm run migrar && node server.js`
3. **App:** `cd 05_Artefactos/app && flutter pub get && flutter run`

Contas de teste (dados fictícios): `gloria.pedro@example.com` · palavra-passe `nabanda123`

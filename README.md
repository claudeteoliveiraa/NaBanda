# NaBanda

Aplicação móvel que cria moradas digitais a partir da localização GPS. Cada morada guarda o ponto da entrada, referências, fotografias e um código único (NAB-...), e pode ser partilhada por QR Code ou por link.

Grupo 01 — Claudete Oliveira (20250609), José Luemba (20251276), Silva Nlenvo (20251454), Subhan Haji (20240686)
Licenciatura em Engenharia Informática, 2026-2027, 3.º semestre

## Documentos

| Documento | Ficheiro |
|---|---|
| Proposta inicial | [Markdown](04_Documentacao_Tecnica/Documentos/proposta-v1.md) · [PDF](04_Documentacao_Tecnica/Documentos/g01-proposta-v1.pdf) |
| Relatório intermédio | [PDF](04_Documentacao_Tecnica/Documentos/g01-relatorio-intermedio.pdf) |
| Relatório final | [Markdown](04_Documentacao_Tecnica/Documentos/relatorio-final.md) · [PDF](04_Documentacao_Tecnica/Documentos/g01-relatorio-final.pdf) |
| Poster | [PDF](04_Documentacao_Tecnica/Documentos/g01-poster.pdf) |
| Apresentação final | [PDF](04_Documentacao_Tecnica/Documentos/g01-apresentacao.pdf) |
| Manual do utilizador | [Markdown](04_Documentacao_Tecnica/Documentos/manual_utilizador.md) · [PDF](04_Documentacao_Tecnica/Documentos/manual_utilizador.pdf) |
| Documentação REST | [documentacao_rest.md](04_Documentacao_Tecnica/documentacao_rest.md) |
| Diagrama de classes | [diagrama_classes.png](04_Documentacao_Tecnica/diagramas/diagrama_classes.png) |
| Dicionário de Dados | [dicionario_de_dados.md](04_Documentacao_Tecnica/dicionario_de_dados.md) |
| Guia de Dados (BD exemplo) | [guia_de_dados.md](04_Documentacao_Tecnica/guia_de_dados.md) |
| Arquitetura da solução | [arquitetura.png](04_Documentacao_Tecnica/diagramas/arquitetura.png) |
| Modelo conceptual e lógico da BD | [Conceptual](04_Documentacao_Tecnica/diagramas/modelo_conceptual.png) · [Lógico](04_Documentacao_Tecnica/diagramas/modelo_logico.png) |
| Vídeo de demonstração | [demonstracao.mp4](03_Videos/demonstracao.mp4) |
| Imagens do projeto | [02_Imagens](02_Imagens) |
| Testes de usabilidade | [06_Dados_Investigacao](06_Dados_Investigacao) |

## Estrutura do repositório

- `00_Identificacao` — informação do projeto (info.md)
- `01_Memoria_Descritiva` — memória descritiva
- `02_Imagens` — imagens do projeto
- `03_Videos` — vídeos de demonstração e apresentação
- `04_Documentacao_Tecnica` — relatórios (pasta Documentos) e diagramas
- `05_Artefactos` — código da app, do servidor e scripts da base de dados
- `06_Dados_Investigacao` — testes de usabilidade
- `07_Autorizacoes` — consentimentos

## Arquitetura

A app (Flutter) comunica com o servidor (Node.js + Express) através de uma API REST em JSON. O servidor guarda os dados numa base de dados MySQL.

## Como executar

Ver [05_Artefactos/README.md](05_Artefactos/README.md).

1. Base de dados: correr `create.sql` e depois `populate.sql` no MySQL (MAMP).
2. Servidor: `cd 05_Artefactos/servidor`, `npm install`, `npm run migrar`, `node server.js`
3. App: `cd 05_Artefactos/app`, `flutter pub get`, `flutter run`

Conta de teste: `gloria.pedro@example.com` / `23456789`

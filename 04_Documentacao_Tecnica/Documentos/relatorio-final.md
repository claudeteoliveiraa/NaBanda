# NaBanda — Relatório Final

**A tua localização, sempre por perto.**

| | |
|---|---|
| **Universidade** | Universidade Europeia |
| **Faculdade** | IADE — Faculdade de Design, Tecnologia e Comunicação |
| **Curso** | Licenciatura em Engenharia Informática · 2026/2027 · 3.º semestre |
| **Projeto** | NaBanda — moradas digitais (Grupo 01) |
| **Elementos** | Claudete Oliveira (20250609) · José Luemba (20251276) · Silva Nlenvo (20251454) · Subhan Haji (20240686) |
| **Repositório GitHub** | <https://github.com/claudeteoliveiraa/NaBanda> |
| **Docentes** | Fabio Guilherme, João Monge, Miguel Boavida, Paula Neves, Nathan Campos, Pedro Rosa, André Torcato, Ricardo Sousa |

## 1. Contribuição de cada elemento

Percentagem do trabalho de cada elemento em cada tarefa principal (cada linha soma 100 %).

| Tarefa | Claudete Oliveira | José Luemba | Silva Nlenvo | Subhan Haji |
|---|:-:|:-:|:-:|:-:|
| Planeamento, gestão e GitHub | 60 % | 10 % | 15 % | 15 % |
| Pesquisa, requisitos e casos de utilização | 45 % | 20 % | 15 % | 20 % |
| UX/UI, protótipos e Figma | 55 % | 20 % | 10 % | 15 % |
| Testes de usabilidade | 55 % | 20 % | 10 % | 15 % |
| App móvel (Flutter/Dart) | 45 % | 10 % | 10 % | 35 % |
| Servidor e API REST (Node.js) | 50 % | 5 % | 30 % | 15 % |
| Base de dados (MySQL) | 20 % | 10 % | 60 % | 10 % |
| Matemática Discreta (estatística e Monte Carlo) | 50 % | 10 % | 15 % | 25 % |
| Vídeo e poster | 70 % | 10 % | 10 % | 10 % |
| Relatórios, manual e documentação | 60 % | 20 % | 10 % | 10 % |
| **Média geral** | **≈ 51 %** | **≈ 14 %** | **≈ 18 %** | **≈ 17 %** |

## 2. A app e o problema

Em Luanda, e em muitas cidades onde as casas não têm uma morada formal com rua e número, explicar onde se mora é feito por referências: *"perto da cantina, depois do muro azul"*. Estas descrições são longas, passam-se por telefone e fazem com que estafetas, técnicos, táxis e visitas se percam.

O **NaBanda** é uma aplicação móvel (Android e iOS) que transforma a localização GPS do telemóvel numa **morada digital**. Cada morada junta o ponto exato da entrada, referências escritas, fotografias e um código único (`NAB-…`). A morada pode ser partilhada por link temporário ou QR Code, guardada por quem a recebe e usada para navegar até à porta certa com o botão **Ir**.

## 3. Objetivos e motivação

**Motivação.** Vários elementos do grupo têm ligação a Angola e conhecem o problema de perto. O GPS, a câmara e os mapas que já estão em todos os telemóveis permitem resolvê-lo sem infraestrutura nova.

**Objetivos.**

- Criar uma morada digital precisa e reutilizável a partir do GPS.
- Juntar à localização o contexto humano: referências e fotografias da entrada.
- Partilhar de forma simples e segura, com prazo e possibilidade de desativar o link.
- Organizar as moradas próprias e de outras pessoas em grupos.
- Validar a usabilidade com testes com utilizadores reais.

## 4. Público-alvo

- **Residentes** de bairros sem morada formal, que precisam de explicar onde moram.
- **Quem visita ou entrega**: familiares, amigos, estafetas, motoristas e técnicos.
- **Pequenos negócios** que recebem clientes num local difícil de encontrar.

Os testes de usabilidade foram feitos com utilizadores de **18 a 25 anos**, utilizadores frequentes de smartphone e de mapas.

## 5. Pesquisa de mercado

| Solução | O que faz | Diferença para o NaBanda |
|---|---|---|
| **what3words** | Divide o mundo em quadrados de 3 × 3 m e dá a cada um três palavras. | Identifica o ponto, mas não diz *como é* a entrada; o NaBanda junta referências e fotografias. |
| **Google Maps** | Mapas, pesquisa de lugares, partilha de localização e navegação. | Partilha um ponto pontual; o NaBanda guarda uma morada reutilizável, organizada em grupos e com partilha temporária. |
| **Plus Codes (Google)** | Código curto calculado a partir das coordenadas (ex.: `6FG22222+22`). | Código técnico difícil de memorizar e sem contexto visual. |
| **Partilha de localização no WhatsApp** | Envia a posição atual ou em tempo real. | Não guarda a morada nem as referências; desaparece na conversa. |

Conclusão: nenhuma das soluções junta **ponto preciso + referências + fotografias + partilha com prazo** num só sítio, que é o espaço do NaBanda.

## 6. Solução implementada

### 6.1 Descrição genérica

O utilizador cria conta (com confirmação por email) e entra com verificação em dois passos. Para criar uma morada, a app faz várias leituras do GPS, calcula o ponto mais provável e a sua precisão, e o utilizador junta nome, referências, até 6 fotografias e um grupo. O servidor gera o código único. A morada pode ser partilhada por link `nabanda://morada/NBP-…` e QR Code com prazo (3 h, 24 h, 7 dias ou sem prazo), desativado a qualquer momento. Quem recebe guarda a morada num grupo e usa o botão **Ir** para abrir a navegação. A app funciona sem internet, tem modo claro e escuro e está em português e inglês.

### 6.2 Enquadramento nas unidades curriculares

| UC | Contributo no projeto |
|---|---|
| **Programação de Dispositivos Móveis** | App Flutter/Dart em MVC; servidor Node.js/Express com API REST; integração com a BD; Git e documentação. |
| **Bases de Dados** | Modelo ER, modelo relacional MySQL com 15 tabelas, `create.sql`, `populate.sql`, `queries.sql`, dicionário e guia de dados. |
| **Interfaces e Usabilidade** | Pesquisa com utilizadores, personas, arquitetura de informação, task flows, protótipos no Figma, avaliação heurística e testes de usabilidade. |
| **Redes e Comunicação de Dados** | Arquitetura cliente-servidor, HTTP/JSON, autenticação por token, ligação da app ao servidor na rede local. |
| **Matemática Discreta** | Estatística descritiva (média, desvio padrão, percentis, outliers por z-score) e **método de Monte Carlo** (10 000 simulações com Box-Muller) para o raio de confiança a 95 % do GPS, validado pela fórmula exata da distribuição de Rayleigh. |

### 6.3 Requisitos técnicos finais

- Flutter 3 / Dart, desenvolvido em Android Studio, Xcode e VS Code; Android e iOS.
- Node.js + Express 5 (API REST), autenticação por token com sessões guardadas no servidor (hash SHA-256), palavras-passe com bcrypt.
- MySQL 8 (MAMP), InnoDB, utf8mb4.
- Pacotes: `flutter_map` (OpenStreetMap/Esri), `geolocator`, `image_picker`, `qr_flutter`, `app_links` (deep links), `url_launcher`, `http`, `shared_preferences` e `cached_network_image` (modo offline).
- Figma (protótipos), GitHub e GitHub Projects (versões e gestão).

### 6.4 Arquitetura da solução

![Arquitetura da solução](../diagramas/arquitetura.png)

A app segue **MVC**: `screens/` e `widgets/` (View), `controllers/` (Session, Address, Grupo, Tema, Idioma), `models/` e `services/` (ApiService, LocalizacaoService, EstatisticaGps). O servidor separa `routes/` (`/api/auth`, `/api/moradas`, `/api/grupos`, `/publico`), `middleware/` (autenticação) e `services/` (email e fotografias).

### 6.5 Tecnologias utilizadas

Flutter · Dart · Node.js · Express · MySQL · OpenStreetMap · QR Code · deep links · bcrypt · Figma · GitHub.

### 6.6 Casos de utilização (versão atualizada)

**UC1 — Criar morada digital (core).** *Ator:* utilizador com sessão iniciada. *Fluxo:* toca em Criar → a app faz várias leituras GPS e mostra o ponto e a precisão → o utilizador ajusta o ponto (opcional), escreve nome e referências, junta fotografias e escolhe o grupo → Guardar → o servidor cria a morada e devolve o código `NAB-…`. *Alternativo:* sem internet, a morada fica pendente e é enviada quando a ligação volta.

**UC2 — Partilhar com prazo.** *Ator:* dono da morada. *Fluxo:* Partilhar → escolhe o prazo → Criar link → envia por WhatsApp, SMS, email ou QR → pode **Desativar** o link a qualquer momento. *Pós-condição:* links expirados ou desativados devolvem "já não está disponível".

**UC3 — Guardar uma morada recebida e chegar lá.** *Ator:* quem recebe. *Fluxo:* abre o link (ou cola o código) → vê fotografias, referências e mapa → escolhe o grupo → Guardar na minha lista → Ir abre a navegação até à entrada.

**UC4 — Organizar em grupos.** Criar, editar e eliminar grupos e subgrupos (ex.: Família › Avós), mover moradas e marcar favoritas.

### 6.7 Diagrama de classes (versão atualizada)

![Diagrama de classes](../diagramas/diagrama_classes.png)

### 6.8 Dicionário de dados

A base de dados `nabanda_db` tem **15 tabelas** em quatro áreas: utilizadores e segurança (`user`, `verification_code`, `user_session`), moradas (`location`, `moradadigital`, `referencia`, `moradareferencia`, `photograph`), organização (`address_group` com auto-relacionamento, `saved_address`) e partilha e interações (`sharing`, `consultation_history`, `notification`, `report`, `evaluation`). A descrição de todas as colunas, chaves e restrições está em [dicionario_de_dados.md](../dicionario_de_dados.md).

![Diagrama do modelo ER](../../02_Imagens/img_03_modelo_er.png)

### 6.9 Guia de dados

A BD de exemplo tem **95 registos fictícios**: 4 utilizadores, 6 moradas em 4 pontos GPS, referências, fotografias de cada categoria, links ativos, sem prazo e desativados, grupos com subgrupo, sessões e códigos de verificação. Detalhe em [guia_de_dados.md](../guia_de_dados.md). Conta de teste: `gloria.pedro@example.com` / `23456789`.

### 6.10 Documentação REST

[documentacao_rest.md](../documentacao_rest.md) — 28 rotas documentadas no formato Bocoup (autenticação, moradas, grupos, partilhas e página pública).

### 6.11 Manual do utilizador

[manual_utilizador.md](manual_utilizador.md) (também em PDF), com print screens de todos os passos.

## 7. Planeamento e calendarização final

| Tarefa | S1–2 | S3–4 | S5–6 | S7–8 | S9–10 | S11–12 | S13–14 | Responsável principal |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|
| Pesquisa e requisitos | ■ | ■ | | | | | | Claudete, José |
| Proposta, Project Charter e WBS (M1) | | ■ | | | | | | Claudete |
| Protótipos no Figma | | ■ | ■ | | | | | Claudete, José |
| Modelo ER e BD MySQL | | | ■ | ■ | | | | Silva |
| Servidor e API REST | | | ■ | ■ | ■ | ■ | | Claudete, Silva |
| App Flutter (MVC) | | | ■ | ■ | ■ | ■ | ■ | Claudete, Subhan |
| Relatório intermédio e alfa (M2) | | | | | ■ | | | Claudete |
| GPS, estatística e Monte Carlo | | | | | ■ | ■ | | Claudete, Subhan |
| Grupos, partilha com prazo, 2FA, offline | | | | | | ■ | ■ | Claudete, Subhan |
| Testes de usabilidade e correções | | | | | ■ | ■ | | Claudete, José |
| Vídeo, poster, manual e relatório final (M3) | | | | | | | ■ | Claudete |

## 8. Auto-avaliação face à proposta inicial

**Cumprido.** Todos os requisitos funcionais centrais da proposta foram implementados: conta e sessão, criação da morada com GPS e confirmação no mapa, nome, referências e fotografias, código único e QR Code, partilha por código ou link, consulta da morada recebida, navegação, listagem, edição e eliminação das moradas e guardar moradas recebidas. A arquitetura proposta (Flutter + API REST em Node.js + MySQL, em MVC) foi mantida e os dados usados são fictícios.

**Feito a mais.**

- Partilha **com prazo** (3 h, 24 h, 7 dias, sem prazo), desativação do link e contagem de consultas.
- **Grupos e subgrupos**, favoritas e pesquisa.
- **Segurança**: confirmação de email, verificação em dois passos, bloqueio após 3 tentativas, sessões com prazo e terminar sessão em todos os dispositivos, eliminação da conta.
- **Precisão do GPS** com estatística e Monte Carlo, visível ao utilizador.
- **Modo offline** com sincronização automática, **modo escuro** e **inglês**.
- **Deep links** `nabanda://` que abrem a morada diretamente na app.

**Alterado.**

- O leitor de QR dentro da app foi substituído por **deep links**: o QR guarda o link e lê-se com a câmara normal do telemóvel, o que é mais simples para quem recebe.
- O tipo de letra dos títulos passou de Playfair Display para Poppins (a Playfair ficou só no logótipo), por legibilidade.

**Não feito e porquê.**

- As tabelas `notification`, `report` e `evaluation` existem na BD com dados de exemplo, mas **não têm ecrãs na app**: demos prioridade à partilha com prazo e à segurança, que os testes mostraram ser mais importantes.
- A comunicação usa **HTTP na rede local** durante o desenvolvimento; a passagem para HTTPS fica para a publicação num servidor.
- A app não foi publicada nas lojas; é instalada a partir do Android Studio e do Xcode.

**Distribuição do trabalho.** A app foi desenvolvida sobretudo pela Claudete Oliveira e pelo Subhan Haji; a base de dados ficou sobretudo com o Silva Nlenvo; a gestão, o servidor, o vídeo, o poster e a documentação ficaram sobretudo com a Claudete Oliveira; o José Luemba apoiou nos protótipos, nos testes e na revisão dos relatórios (ver tabela da secção 1).

## 9. Bibliografia

- Flutter — documentação oficial, <https://docs.flutter.dev>
- Dart — documentação oficial, <https://dart.dev/guides>
- Node.js — documentação oficial, <https://nodejs.org/docs>
- Express — guia, <https://expressjs.com>
- MySQL 8.0 Reference Manual, <https://dev.mysql.com/doc>
- OpenStreetMap / flutter_map, <https://docs.fleaflet.dev>
- what3words, <https://what3words.com>
- Plus Codes, <https://maps.google.com/pluscodes>
- Bocoup — *Documenting your API*, <https://bocoup.com/blog/documenting-your-api>
- Nielsen, J. — *10 Usability Heuristics for User Interface Design*, Nielsen Norman Group.
- Box, G. E. P.; Muller, M. E. (1958) — *A Note on the Generation of Random Normal Deviates*, Annals of Mathematical Statistics.

## 10. Declaração de utilização de Inteligência Artificial

Foram usadas ferramentas de IA generativa como apoio à escrita e revisão de documentação, à organização de tarefas, à geração e revisão de código e à preparação do vídeo e do poster. Todo o conteúdo foi revisto pelo grupo, que compreende e é responsável pelo código e pelas decisões tomadas.

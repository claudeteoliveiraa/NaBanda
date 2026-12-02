# NaBanda — A tua localização, sempre por perto

| Campo | Informação |
|---|---|
| **Título do projeto** | NaBanda — moradas digitais |
| **Ano letivo** | 2026-2027 |
| **Semestre** | 3.º semestre |
| **Curso** | Licenciatura em Engenharia Informática (L-EI) — IADE, Universidade Europeia |
| **Grupo** | 01 |

## Unidades curriculares e docentes

| Unidade curricular | Docente(s) |
|---|---|
| Projeto de Desenvolvimento Móvel | Fabio Guilherme |
| Programação de Dispositivos Móveis | João Monge |
| Bases de Dados | Miguel Boavida |
| Interfaces e Usabilidade | Paula Neves |
| Redes e Comunicação de Dados | Nathan Campos, Pedro Rosa |
| Matemática Discreta | André Torcato, Ricardo Sousa |

## Estudantes participantes

| Nome completo | N.º de estudante | Curso | Ano | Contacto institucional |
|---|---|---|---|---|
| Claudete Oliveira | 20250609 | L-EI | 2.º | 20250609@iade.pt |
| José Luemba | 20251276 | L-EI | 2.º | 20251276@iade.pt |
| Silva Nlenvo | 20251454 | L-EI | 2.º | 20251454@iade.pt |
| Subhan Haji | 20240686 | L-EI | 2.º | 20240686@iade.pt |

## Palavras-chave

morada digital; geolocalização; GPS; mapas; deep links; QR Code; Flutter; Node.js; REST; MySQL; Monte Carlo; Angola

## Tecnologias utilizadas

- **App móvel:** Flutter 3 / Dart (Android e iOS), arquitetura MVC
- **Servidor:** Node.js + Express (API REST), autenticação por token, bcrypt
- **Base de dados:** MySQL (relacional, 15 tabelas)
- **Mapas e localização:** flutter_map (OpenStreetMap / Esri), geolocator
- **Partilha:** QR Code (qr_flutter), deep links `nabanda://` (app_links), links temporários
- **Ferramentas:** Android Studio, Xcode, VS Code, MAMP, GitHub, GitHub Projects, Figma

## Resumo

O NaBanda é uma aplicação móvel que transforma a localização GPS do telemóvel numa morada digital. Foi pensada para cidades onde muitas casas não têm uma morada formal, como acontece em vários bairros de Luanda, em Angola, e onde entregas, técnicos e visitas se perdem com frequência. Cada morada junta o ponto exato da entrada, referências escritas, fotografias e um código único (NAB-…). O utilizador organiza as suas moradas e as de outras pessoas em grupos (Família, Amigos, Trabalho) e partilha-as através de links temporários, QR Code ou deep links que abrem a morada diretamente na app. Para aumentar a precisão, a app combina várias leituras do GPS com estatística e o método de Monte Carlo. A solução usa Flutter, uma API REST em Node.js e uma base de dados MySQL, e funciona também sem internet.

> ⚠️ Confirmar: ano curricular de cada elemento.

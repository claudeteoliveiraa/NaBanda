# Guia de Dados — NaBanda (BD de exemplo)

Descreve os dados fictícios de `05_Artefactos/base_de_dados/populate.sql`, usados para testar e demonstrar a app. Todos os nomes, emails e moradas são inventados (briefing: "os dados não devem ser reais").

## Como carregar

1. Correr `create.sql` no MySQL (MAMP, porta 8889).
2. Correr `populate.sql`.
3. No servidor: `npm run migrar` — cria as palavras-passe de demonstração (`23456789`) e as tabelas mais recentes.

## Quantidade de registos

| Tabela | Registos | O que representa |
|---|---|---|
| `user` | 4 | Quatro contas de teste já com email confirmado (ex.: `gloria.pedro@example.com`). |
| `location` | 4 | Quatro pontos GPS fictícios em Lisboa (praça, edifício, jardim, escola). |
| `referencia` | 6 | Referências locais reutilizáveis ("Portão azul", "Ao lado da farmácia"…). |
| `moradadigital` | 6 | Seis moradas digitais com código `NAB-LOC-001` a `006`; o ponto 1 e o ponto 3 são usados por duas moradas cada. |
| `moradareferencia` | 10 | Liga cada morada a 1 ou 2 referências (relação N:M). |
| `photograph` | 6 | Uma fotografia de cada categoria (entrada, fachada, referência, rua). |
| `sharing` | 6 | Links de partilha: com prazo, sem prazo (`NULL`) e um já desativado (`sha_active = 0`). |
| `address_group` | 9 | Grupos Casa, Família, Amigos e Trabalho, e o subgrupo Família › Avós (hierarquia). |
| `saved_address` | 13 | Lista de cada utilizador: moradas próprias e de outras pessoas, com grupo, sem grupo e favoritas. |
| `consultation_history` | 7 | Sete aberturas de links de partilha, em dias diferentes. |
| `notification` | 5 | Avisos "a tua morada foi consultada" e um aviso geral. |
| `report` | 3 | Denúncias nos três estados possíveis de tratamento. |
| `evaluation` | 6 | Avaliações de 3 a 5 estrelas, uma delas sem comentário. |
| `user_session` | 2 | Uma sessão persistente ativa (Android) e uma sessão terminada (iOS). |
| `verification_code` | 3 | Um código de cada tipo: registo, login (2FA) e reposição da palavra-passe. |

**Total:** 90 registos em 15 tabelas.

## Situações de utilização cobertas

- **Criar e consultar moradas:** moradas com várias referências e fotografias.
- **Partilhar:** links ativos, sem prazo e revogados, com histórico de consultas e notificações para o dono.
- **Organizar:** o mesmo utilizador tem moradas em grupos, num subgrupo (Avós), sem grupo e favoritas.
- **Segurança:** contas verificadas, sessões ativas e terminadas, códigos usados, expirados e com tentativas falhadas.
- **Qualidade da informação:** denúncias e avaliações para medir se as moradas são fáceis de encontrar.

## Conta de teste

| Email | Palavra-passe |
|---|---|
| gloria.pedro@example.com | 23456789 |

As consultas mais relevantes estão em `05_Artefactos/base_de_dados/queries.sql`.

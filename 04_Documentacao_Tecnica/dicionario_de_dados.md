# Dicionário de Dados — NaBanda

Base de dados relacional **MySQL 8** (`nabanda_db`, InnoDB, utf8mb4). Gerado a partir de `05_Artefactos/base_de_dados/create.sql`.

Convenção: cada coluna começa com o prefixo da tabela (`use_` = user, `add_` = morada digital, `loc_` = localização, …). PK = chave primária, FK = chave estrangeira, UQ = valor único.

## Tabelas

| # | Tabela | Descrição |
|---|---|---|
| 1 | `user` | Utilizador da app (conta) |
| 2 | `verification_code` | Códigos de 6 dígitos enviados por email (confirmar registo, 2FA no login, reset da palavra-passe) |
| 3 | `user_session` | Sessões iniciadas (o token fica guardado no servidor, só o hash) |
| 4 | `location` | Ponto GPS (pode ser partilhado por várias moradas, ex.: mesmo prédio) |
| 5 | `moradadigital` | Morada digital: nome + ponto GPS + referências + código único (NAB-...) |
| 6 | `referencia` | Pontos de referência reutilizáveis ("Portão azul", "Ao lado da farmácia"...) |
| 7 | `moradareferencia` | Relação N:M entre morada e referência |
| 8 | `photograph` | Fotografias do local (entrada, fachada, ponto de referência, rua) |
| 9 | `address_group` | Grupos do utilizador: Casa, Família, Amigos, Trabalho... com subgrupos (Família › Avós) |
| 10 | `saved_address` | Lista de moradas de cada utilizador (as suas e as que guardou de outras pessoas) |
| 11 | `sharing` | Links de partilha temporários (NBP-...), com prazo e revogação |
| 12 | `consultation_history` | Cada vez que alguém abre um link de partilha |
| 13 | `notification` | Notificações para o utilizador (ex.: "abriram a tua morada") |
| 14 | `report` | Denúncias de moradas (conteúdo errado ou impróprio) |
| 15 | `evaluation` | Avaliações de moradas (1 a 5 estrelas: foi fácil encontrar?) |

### 1. `user`

Utilizador da app (conta)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `use_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_name` | VARCHAR(100) | Não | — | — || Nome do utilizador |
| `use_email` | VARCHAR(150) | Não | — | UQ || Email de acesso (único) |
| `use_password_hash` | VARCHAR(255) | Não | — | — | bcrypt, nunca a palavra-passe em claro |
| `use_registration_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data de registo |
| `use_verified` | TINYINT(1) | Não | 0 | — | 1 = email confirmado com código |
| `use_failed_logins` | INT | Não | 0 | — | tentativas de login falhadas seguidas |
| `use_locked` | TINYINT(1) | Não | 0 | — | 1 = bloqueada após 3 tentativas |

**Restrições (CHECK):** `use_failed_logins >= 0`.

### 2. `verification_code`

Códigos de 6 dígitos enviados por email (confirmar registo, 2FA no login, reset da palavra-passe)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `vco_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` || Referência para `user` |
| `vco_type` | ENUM('registo', 'login', 'reset') | Não | — | — || Tipo: registo, login ou reset |
| `vco_code_hash` | CHAR(64) | Não | — | — | SHA-256 do código |
| `vco_created` | DATETIME | Não | — | — || Data de criação |
| `vco_expires` | DATETIME | Não | — | — | válido 10 minutos |
| `vco_attempts` | INT | Não | 0 | — || Tentativas feitas |
| `vco_used` | TINYINT(1) | Não | 0 | — || 1 = código já usado |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE CASCADE).

**Restrições (CHECK):** `vco_expires > vco_created`.

### 3. `user_session`

Sessões iniciadas (o token fica guardado no servidor, só o hash)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `ses_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` || Referência para `user` |
| `ses_token_hash` | CHAR(64) | Não | — | UQ || SHA-256 do token |
| `ses_created` | DATETIME | Não | — | — || Início da sessão |
| `ses_last_used` | DATETIME | Não | — | — || Último pedido feito |
| `ses_expires` | DATETIME | Não | — | — | 30 dias (persistente) ou 12 h |
| `ses_persistent` | TINYINT(1) | Não | 0 | — || 1 = "Manter sessão iniciada" |
| `ses_revoked` | TINYINT(1) | Não | 0 | — | 1 = terminada ("Terminar sessão") |
| `ses_device` | VARCHAR(120) | Sim | — | — || Dispositivo (ex.: App NaBanda · iOS) |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE CASCADE).

### 4. `location`

Ponto GPS (pode ser partilhado por várias moradas, ex.: mesmo prédio)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `loc_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `loc_latitude` | DECIMAL(10,8) | Não | — | — || Latitude em graus decimais |
| `loc_longitude` | DECIMAL(11,8) | Não | — | — || Longitude em graus decimais |

**Restrições (CHECK):** `loc_latitude  BETWEEN -90  AND 90`; `loc_longitude BETWEEN -180 AND 180`.

### 5. `moradadigital`

Morada digital: nome + ponto GPS + referências + código único (NAB-...)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `add_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` | dono (quem criou) |
| `loc_id` | INT | Não | — | FK → `location.loc_id` || Referência para `location` |
| `add_name` | VARCHAR(100) | Não | — | — || Nome da morada (ex.: Casa) |
| `add_description` | TEXT | Sim | — | — | referências locais escritas |
| `add_code` | VARCHAR(20) | Não | — | UQ || Código único da morada (NAB-…) |
| `add_creation_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data de criação |
| `add_update_date` | DATETIME | Não | CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP | — || Data da última alteração |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE NO ACTION); `loc_id` → `location.loc_id` (ON DELETE NO ACTION).

### 6. `referencia`

Pontos de referência reutilizáveis ("Portão azul", "Ao lado da farmácia"...)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `ref_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `ref_text` | VARCHAR(255) | Não | — | — || Texto da referência |
| `ref_order` | INT | Não | 1 | — || Ordem de apresentação |

### 7. `moradareferencia`

Relação N:M entre morada e referência

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `id_descricao` | INT | Não | — | PK<br>FK → `moradadigital.add_id` | add_id da morada |
| `id_referencia` | INT | Não | — | PK<br>FK → `referencia.ref_id` | ref_id da referência |

**Chaves estrangeiras:** `id_descricao` → `moradadigital.add_id` (ON DELETE NO ACTION); `id_referencia` → `referencia.ref_id` (ON DELETE NO ACTION).

### 8. `photograph`

Fotografias do local (entrada, fachada, ponto de referência, rua)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `pho_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `loc_id` | INT | Não | — | FK → `location.loc_id` || Referência para `location` |
| `use_id` | INT | Não | — | FK → `user.use_id` | quem tirou/enviou |
| `pho_file_path` | VARCHAR(500) | Não | — | — || Caminho do ficheiro no servidor |
| `pho_caption` | VARCHAR(255) | Sim | — | — || Legenda da fotografia |
| `pho_category` | VARCHAR(20) | Não | 'entrada' | — || Categoria: entrada, fachada, referencia ou rua |
| `pho_date_added` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data de envio |

**Chaves estrangeiras:** `loc_id` → `location.loc_id` (ON DELETE NO ACTION); `use_id` → `user.use_id` (ON DELETE NO ACTION).

**Restrições (CHECK):** `pho_category IN ('entrada', 'fachada', 'referencia', 'rua')`.

### 9. `address_group`

Grupos do utilizador: Casa, Família, Amigos, Trabalho... com subgrupos (Família › Avós)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `grp_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` || Referência para `user` |
| `grp_parent_id` | INT | Sim | — | — | NULL = grupo principal |
| `grp_name` | VARCHAR(30) | Não | — | — || Nome do grupo |
| `grp_icon` | VARCHAR(20) | Não | 'outros' | — || Ícone do grupo |
| `grp_color` | VARCHAR(20) | Não | 'vermelho' | — || Cor do grupo |
| `grp_order` | INT | Não | 0 | — || Ordem de apresentação |
| `grp_created` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data de criação |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE CASCADE).

### 10. `saved_address`

Lista de moradas de cada utilizador (as suas e as que guardou de outras pessoas)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `sav_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id`<br>UQ || Referência para `user` |
| `add_id` | INT | Não | — | FK → `moradadigital.add_id`<br>UQ || Referência para `moradadigital` |
| `grp_id` | INT | Sim | — | FK → `address_group.grp_id` | NULL = sem grupo |
| `sav_favorite` | TINYINT(1) | Não | 0 | — || 1 = morada favorita |
| `sav_date_saved` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data em que foi guardada |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE NO ACTION); `add_id` → `moradadigital.add_id` (ON DELETE NO ACTION); `grp_id` → `address_group.grp_id` (ON DELETE SET NULL).

### 11. `sharing`

Links de partilha temporários (NBP-...), com prazo e revogação

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `sha_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `add_id` | INT | Não | — | FK → `moradadigital.add_id` || Referência para `moradadigital` |
| `use_id` | INT | Não | — | FK → `user.use_id` | quem partilhou |
| `sha_code` | VARCHAR(100) | Não | — | UQ || Código do link de partilha (NBP-…) |
| `sha_creation_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data de criação do link |
| `sha_expiration_date` | DATETIME | Sim | — | — | NULL = sem prazo |
| `sha_active` | TINYINT(1) | Não | 1 | — | 0 = desativado (revogado) |

**Chaves estrangeiras:** `add_id` → `moradadigital.add_id` (ON DELETE NO ACTION); `use_id` → `user.use_id` (ON DELETE NO ACTION).

### 12. `consultation_history`

Cada vez que alguém abre um link de partilha

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `his_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` || Referência para `user` |
| `add_id` | INT | Não | — | FK → `moradadigital.add_id` || Referência para `moradadigital` |
| `sha_id` | INT | Não | — | FK → `sharing.sha_id` || Referência para `sharing` |
| `his_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data e hora da consulta |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE NO ACTION); `add_id` → `moradadigital.add_id` (ON DELETE NO ACTION); `sha_id` → `sharing.sha_id` (ON DELETE NO ACTION).

### 13. `notification`

Notificações para o utilizador (ex.: "abriram a tua morada")

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `not_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` | destinatário |
| `use_origin_id` | INT | Sim | — | FK → `user.use_id` | quem originou (opcional) |
| `add_id` | INT | Sim | — | FK → `moradadigital.add_id` || Referência para `moradadigital` |
| `sha_id` | INT | Sim | — | FK → `sharing.sha_id` || Referência para `sharing` |
| `not_type` | VARCHAR(50) | Não | — | — || Tipo de notificação |
| `not_title` | VARCHAR(100) | Não | — | — || Título |
| `not_message` | TEXT | Não | — | — || Texto da notificação |
| `not_creation_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data de criação |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE NO ACTION); `use_origin_id` → `user.use_id` (ON DELETE NO ACTION); `add_id` → `moradadigital.add_id` (ON DELETE NO ACTION); `sha_id` → `sharing.sha_id` (ON DELETE NO ACTION).

### 14. `report`

Denúncias de moradas (conteúdo errado ou impróprio)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `rep_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` || Referência para `user` |
| `add_id` | INT | Não | — | FK → `moradadigital.add_id` || Referência para `moradadigital` |
| `rep_reason` | VARCHAR(100) | Não | — | — || Motivo da denúncia |
| `rep_description` | TEXT | Sim | — | — || Descrição da denúncia |
| `rep_status` | VARCHAR(30) | Não | 'PENDENTE' | — || Estado: PENDENTE, EM_ANALISE, RESOLVIDA ou REJEITADA |
| `rep_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data da denúncia |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE NO ACTION); `add_id` → `moradadigital.add_id` (ON DELETE NO ACTION).

**Restrições (CHECK):** `rep_status IN ('PENDENTE', 'EM_ANALISE', 'RESOLVIDA', 'REJEITADA')`.

### 15. `evaluation`

Avaliações de moradas (1 a 5 estrelas: foi fácil encontrar?)

| Coluna | Tipo | Nulo | Por omissão | Chave | Descrição |
|---|---|---|---|---|---|
| `eva_id` | INT | Não | AUTO_INCREMENT | PK || Identificador (chave primária) |
| `use_id` | INT | Não | — | FK → `user.use_id` || Referência para `user` |
| `add_id` | INT | Não | — | FK → `moradadigital.add_id` || Referência para `moradadigital` |
| `eva_rating` | INT | Não | — | — || Classificação de 1 a 5 |
| `eva_comment` | TEXT | Sim | — | — || Comentário opcional |
| `eva_date` | DATETIME | Não | CURRENT_TIMESTAMP | — || Data da avaliação |

**Chaves estrangeiras:** `use_id` → `user.use_id` (ON DELETE NO ACTION); `add_id` → `moradadigital.add_id` (ON DELETE NO ACTION).

**Restrições (CHECK):** `eva_rating BETWEEN 1 AND 5`.

## Relações principais

- **user 1 — N moradadigital**: cada utilizador cria várias moradas digitais.
- **location 1 — N moradadigital**: um ponto GPS pode servir várias moradas (ex.: mesmo prédio).
- **moradadigital N — M referencia** através de `moradareferencia`.
- **location 1 — N photograph** e **user 1 — N photograph** (quem enviou a fotografia).
- **user 1 — N address_group**, com auto-relacionamento `grp_parent_id` (subgrupos).
- **user N — M moradadigital** através de `saved_address` (lista de moradas de cada pessoa, com grupo e favorita).
- **moradadigital 1 — N sharing** (links temporários), e cada consulta de um link fica em `consultation_history`.
- **user 1 — N user_session** e **user 1 — N verification_code** (segurança: sessões e códigos 2FA).
- `notification`, `report` e `evaluation` ligam utilizadores a moradas (notificações, denúncias e avaliações).

Diagramas: [modelo conceptual](diagramas/modelo_conceptual.png) · [modelo lógico](diagramas/modelo_logico.png) · [modelo ER completo](../02_Imagens/img_03_modelo_er.png)

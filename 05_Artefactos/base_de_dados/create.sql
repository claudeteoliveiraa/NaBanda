-- =====================================================================
--  NaBanda — Script de criação da base de dados (modelo físico)
--  SGBD: MySQL 8 (InnoDB, utf8mb4)
--
--  Ordem: 1) tabelas sem dependências  2) tabelas com chaves estrangeiras
--  Convenção de nomes: cada coluna começa com o prefixo da tabela
--  (use_ = user, add_ = morada digital, loc_ = localização, ...)
--
--  Para abrir no MySQL Workbench:
--  File > Import > Reverse Engineer MySQL Create Script... > escolher este ficheiro
-- =====================================================================

CREATE DATABASE IF NOT EXISTS `nabanda_db`
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE `nabanda_db`;

-- ---------------------------------------------------------------------
-- 1. UTILIZADORES E SEGURANÇA
-- ---------------------------------------------------------------------

-- Utilizador da app (conta)
CREATE TABLE `user` (
    use_id                INT          NOT NULL AUTO_INCREMENT,
    use_name              VARCHAR(100) NOT NULL,
    use_email             VARCHAR(150) NOT NULL,
    use_password_hash     VARCHAR(255) NOT NULL,              -- bcrypt, nunca a palavra-passe em claro
    use_registration_date DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    use_verified          TINYINT(1)   NOT NULL DEFAULT 0,    -- 1 = email confirmado com código
    use_failed_logins     INT          NOT NULL DEFAULT 0,    -- tentativas de login falhadas seguidas
    use_locked            TINYINT(1)   NOT NULL DEFAULT 0,    -- 1 = bloqueada após 3 tentativas
    PRIMARY KEY (use_id),
    UNIQUE KEY uq_user_email (use_email),
    CONSTRAINT user_ck_failed_logins CHECK (use_failed_logins >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Códigos de 6 dígitos enviados por email (confirmar registo, 2FA no login, reset da palavra-passe)
CREATE TABLE `verification_code` (
    vco_id        INT       NOT NULL AUTO_INCREMENT,
    use_id        INT       NOT NULL,
    vco_type      ENUM('registo', 'login', 'reset') NOT NULL,
    vco_code_hash CHAR(64)  NOT NULL,                         -- SHA-256 do código
    vco_created   DATETIME  NOT NULL,
    vco_expires   DATETIME  NOT NULL,                         -- válido 10 minutos
    vco_attempts  INT       NOT NULL DEFAULT 0,
    vco_used      TINYINT(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (vco_id),
    KEY idx_vco_user_type (use_id, vco_type),
    CONSTRAINT verification_code_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT verification_code_ck_expires CHECK (vco_expires > vco_created)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Sessões iniciadas (o token fica guardado no servidor, só o hash)
CREATE TABLE `user_session` (
    ses_id         INT          NOT NULL AUTO_INCREMENT,
    use_id         INT          NOT NULL,
    ses_token_hash CHAR(64)     NOT NULL,
    ses_created    DATETIME     NOT NULL,
    ses_last_used  DATETIME     NOT NULL,
    ses_expires    DATETIME     NOT NULL,                     -- 30 dias (persistente) ou 12 h
    ses_persistent TINYINT(1)   NOT NULL DEFAULT 0,
    ses_revoked    TINYINT(1)   NOT NULL DEFAULT 0,           -- 1 = terminada ("Terminar sessão")
    ses_device     VARCHAR(120) NULL,
    PRIMARY KEY (ses_id),
    UNIQUE KEY uq_ses_token (ses_token_hash),
    KEY idx_ses_user (use_id),
    CONSTRAINT user_session_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE CASCADE ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- 2. MORADAS DIGITAIS
-- ---------------------------------------------------------------------

-- Ponto GPS (pode ser partilhado por várias moradas, ex.: mesmo prédio)
CREATE TABLE `location` (
    loc_id        INT           NOT NULL AUTO_INCREMENT,
    loc_latitude  DECIMAL(10,8) NOT NULL,
    loc_longitude DECIMAL(11,8) NOT NULL,
    PRIMARY KEY (loc_id),
    CONSTRAINT location_ck_latitude  CHECK (loc_latitude  BETWEEN -90  AND 90),
    CONSTRAINT location_ck_longitude CHECK (loc_longitude BETWEEN -180 AND 180)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Morada digital: nome + ponto GPS + referências + código único (NAB-...)
CREATE TABLE `moradadigital` (
    add_id            INT          NOT NULL AUTO_INCREMENT,
    use_id            INT          NOT NULL,                  -- dono (quem criou)
    loc_id            INT          NOT NULL,
    add_name          VARCHAR(100) NOT NULL,
    add_description   TEXT         NULL,                      -- referências locais escritas
    add_code          VARCHAR(20)  NOT NULL,
    add_creation_date DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    add_update_date   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (add_id),
    UNIQUE KEY uq_add_code (add_code),
    KEY idx_add_user (use_id),
    KEY idx_add_location (loc_id),
    CONSTRAINT moradadigital_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT moradadigital_fk_location
        FOREIGN KEY (loc_id) REFERENCES `location` (loc_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Pontos de referência reutilizáveis ("Portão azul", "Ao lado da farmácia"...)
CREATE TABLE `referencia` (
    ref_id    INT          NOT NULL AUTO_INCREMENT,
    ref_text  VARCHAR(255) NOT NULL,
    ref_order INT          NOT NULL DEFAULT 1,
    PRIMARY KEY (ref_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Relação N:M entre morada e referência
CREATE TABLE `moradareferencia` (
    id_descricao  INT NOT NULL,                               -- add_id da morada
    id_referencia INT NOT NULL,                               -- ref_id da referência
    PRIMARY KEY (id_descricao, id_referencia),
    KEY idx_mr_referencia (id_referencia),
    CONSTRAINT moradareferencia_fk_moradadigital
        FOREIGN KEY (id_descricao) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT moradareferencia_fk_referencia
        FOREIGN KEY (id_referencia) REFERENCES `referencia` (ref_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Fotografias do local (entrada, fachada, ponto de referência, rua)
CREATE TABLE `photograph` (
    pho_id         INT          NOT NULL AUTO_INCREMENT,
    loc_id         INT          NOT NULL,
    use_id         INT          NOT NULL,                     -- quem tirou/enviou
    pho_file_path  VARCHAR(500) NOT NULL,
    pho_caption    VARCHAR(255) NULL,
    pho_category   VARCHAR(20)  NOT NULL DEFAULT 'entrada',
    pho_date_added DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (pho_id),
    KEY idx_pho_location (loc_id),
    KEY idx_pho_user (use_id),
    CONSTRAINT photograph_fk_location
        FOREIGN KEY (loc_id) REFERENCES `location` (loc_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT photograph_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT photograph_ck_category
        CHECK (pho_category IN ('entrada', 'fachada', 'referencia', 'rua'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- 3. ORGANIZAÇÃO (GRUPOS) E MORADAS GUARDADAS
-- ---------------------------------------------------------------------

-- Grupos do utilizador: Casa, Família, Amigos, Trabalho... com subgrupos (Família › Avós)
CREATE TABLE `address_group` (
    grp_id        INT         NOT NULL AUTO_INCREMENT,
    use_id        INT         NOT NULL,
    grp_parent_id INT         NULL,                           -- NULL = grupo principal
    grp_name      VARCHAR(30) NOT NULL,
    grp_icon      VARCHAR(20) NOT NULL DEFAULT 'outros',
    grp_color     VARCHAR(20) NOT NULL DEFAULT 'vermelho',
    grp_order     INT         NOT NULL DEFAULT 0,
    grp_created   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (grp_id),
    KEY idx_grp_user (use_id),
    KEY idx_grp_parent (grp_parent_id),
    CONSTRAINT address_group_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT address_group_fk_parent                        -- auto-relacionamento (hierarquia)
        FOREIGN KEY (grp_parent_id) REFERENCES `address_group` (grp_id)
        ON DELETE SET NULL ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Lista de moradas de cada utilizador (as suas e as que guardou de outras pessoas)
CREATE TABLE `saved_address` (
    sav_id         INT        NOT NULL AUTO_INCREMENT,
    use_id         INT        NOT NULL,
    add_id         INT        NOT NULL,
    grp_id         INT        NULL,                           -- NULL = sem grupo
    sav_favorite   TINYINT(1) NOT NULL DEFAULT 0,
    sav_date_saved DATETIME   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (sav_id),
    UNIQUE KEY uq_sav_user_address (use_id, add_id),          -- a mesma morada só 1 vez na lista
    KEY idx_sav_address (add_id),
    KEY idx_sav_group (grp_id),
    CONSTRAINT saved_address_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT saved_address_fk_moradadigital
        FOREIGN KEY (add_id) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT saved_address_fk_group
        FOREIGN KEY (grp_id) REFERENCES `address_group` (grp_id)
        ON DELETE SET NULL ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ---------------------------------------------------------------------
-- 4. PARTILHA E INTERAÇÕES
-- ---------------------------------------------------------------------

-- Links de partilha temporários (NBP-...), com prazo e revogação
CREATE TABLE `sharing` (
    sha_id              INT          NOT NULL AUTO_INCREMENT,
    add_id              INT          NOT NULL,
    use_id              INT          NOT NULL,                -- quem partilhou
    sha_code            VARCHAR(100) NOT NULL,
    sha_creation_date   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    sha_expiration_date DATETIME     NULL,                    -- NULL = sem prazo
    sha_active          TINYINT(1)   NOT NULL DEFAULT 1,      -- 0 = desativado (revogado)
    PRIMARY KEY (sha_id),
    UNIQUE KEY uq_sha_code (sha_code),
    KEY idx_sha_address (add_id),
    KEY idx_sha_user (use_id),
    CONSTRAINT sharing_fk_moradadigital
        FOREIGN KEY (add_id) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT sharing_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Cada vez que alguém abre um link de partilha
CREATE TABLE `consultation_history` (
    his_id   INT      NOT NULL AUTO_INCREMENT,
    use_id   INT      NOT NULL,
    add_id   INT      NOT NULL,
    sha_id   INT      NOT NULL,
    his_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (his_id),
    KEY idx_his_user (use_id),
    KEY idx_his_address (add_id),
    KEY idx_his_sharing (sha_id),
    CONSTRAINT consultation_history_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT consultation_history_fk_moradadigital
        FOREIGN KEY (add_id) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT consultation_history_fk_sharing
        FOREIGN KEY (sha_id) REFERENCES `sharing` (sha_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Notificações para o utilizador (ex.: "abriram a tua morada")
CREATE TABLE `notification` (
    not_id            INT          NOT NULL AUTO_INCREMENT,
    use_id            INT          NOT NULL,                  -- destinatário
    use_origin_id     INT          NULL,                      -- quem originou (opcional)
    add_id            INT          NULL,
    sha_id            INT          NULL,
    not_type          VARCHAR(50)  NOT NULL,
    not_title         VARCHAR(100) NOT NULL,
    not_message       TEXT         NOT NULL,
    not_creation_date DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (not_id),
    KEY idx_not_user (use_id),
    KEY idx_not_origin (use_origin_id),
    KEY idx_not_address (add_id),
    KEY idx_not_sharing (sha_id),
    CONSTRAINT notification_fk_user_recipient
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT notification_fk_user_origin
        FOREIGN KEY (use_origin_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT notification_fk_moradadigital
        FOREIGN KEY (add_id) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT notification_fk_sharing
        FOREIGN KEY (sha_id) REFERENCES `sharing` (sha_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Denúncias de moradas (conteúdo errado ou impróprio)
CREATE TABLE `report` (
    rep_id          INT          NOT NULL AUTO_INCREMENT,
    use_id          INT          NOT NULL,
    add_id          INT          NOT NULL,
    rep_reason      VARCHAR(100) NOT NULL,
    rep_description TEXT         NULL,
    rep_status      VARCHAR(30)  NOT NULL DEFAULT 'PENDENTE',
    rep_date        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (rep_id),
    KEY idx_rep_user (use_id),
    KEY idx_rep_address (add_id),
    CONSTRAINT report_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT report_fk_moradadigital
        FOREIGN KEY (add_id) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT report_ck_status CHECK (rep_status IN ('PENDENTE', 'EM_ANALISE', 'RESOLVIDA', 'REJEITADA'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Avaliações de moradas (1 a 5 estrelas: foi fácil encontrar?)
CREATE TABLE `evaluation` (
    eva_id      INT      NOT NULL AUTO_INCREMENT,
    use_id      INT      NOT NULL,
    add_id      INT      NOT NULL,
    eva_rating  INT      NOT NULL,
    eva_comment TEXT     NULL,
    eva_date    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (eva_id),
    KEY idx_eva_user (use_id),
    KEY idx_eva_address (add_id),
    CONSTRAINT evaluation_fk_user
        FOREIGN KEY (use_id) REFERENCES `user` (use_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT evaluation_fk_moradadigital
        FOREIGN KEY (add_id) REFERENCES `moradadigital` (add_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT evaluation_ck_rating CHECK (eva_rating BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

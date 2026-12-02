// Prepara a base de dados para: autenticação, fotografias com categoria,
// confirmação de email, login com 2 fatores, bloqueio de conta, reset de palavra-passe,
// grupos de moradas e partilhas temporárias.
// Pode ser corrido várias vezes sem problema:  npm run migrar
const bcrypt = require('bcryptjs');
const db = require('../db');

const PASSWORD_DEMO = 'nabanda123';

async function colunaExiste(tabela, coluna) {
  const [r] = await db.query(
    `SELECT COUNT(*) AS n FROM information_schema.COLUMNS
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?`, [tabela, coluna]);
  return r[0].n > 0;
}

async function main() {
  // 1) Categoria das fotografias
  if (!(await colunaExiste('photograph', 'pho_category'))) {
    await db.query(
      `ALTER TABLE photograph
       ADD COLUMN pho_category VARCHAR(20) NOT NULL DEFAULT 'entrada' AFTER pho_caption`);
    console.log('✔ Coluna pho_category criada na tabela photograph.');
  }

  // 2) Segurança da conta: email confirmado, tentativas falhadas e bloqueio
  if (!(await colunaExiste('user', 'use_verified'))) {
    await db.query(
      `ALTER TABLE user
       ADD COLUMN use_verified TINYINT(1) NOT NULL DEFAULT 0,
       ADD COLUMN use_failed_logins INT NOT NULL DEFAULT 0,
       ADD COLUMN use_locked TINYINT(1) NOT NULL DEFAULT 0`);
    // As contas que já existiam ficam confirmadas
    await db.query('UPDATE user SET use_verified = 1');
    console.log('✔ Colunas use_verified, use_failed_logins e use_locked criadas na tabela user.');
  }

  // 3) Códigos enviados por email (registo, login com 2 fatores, reset)
  await db.query(`
    CREATE TABLE IF NOT EXISTS verification_code (
      vco_id INT NOT NULL AUTO_INCREMENT,
      use_id INT NOT NULL,
      vco_type ENUM('registo', 'login', 'reset') NOT NULL,
      vco_code_hash CHAR(64) NOT NULL,
      vco_created DATETIME NOT NULL,
      vco_expires DATETIME NOT NULL,
      vco_attempts INT NOT NULL DEFAULT 0,
      vco_used TINYINT(1) NOT NULL DEFAULT 0,
      PRIMARY KEY (vco_id),
      KEY idx_vco_user_type (use_id, vco_type),
      CONSTRAINT fk_vco_user FOREIGN KEY (use_id) REFERENCES user (use_id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`);
  console.log('✔ Tabela verification_code pronta.');

  // 4) Sessões guardadas no servidor
  await db.query(`
    CREATE TABLE IF NOT EXISTS user_session (
      ses_id INT NOT NULL AUTO_INCREMENT,
      use_id INT NOT NULL,
      ses_token_hash CHAR(64) NOT NULL,
      ses_created DATETIME NOT NULL,
      ses_last_used DATETIME NOT NULL,
      ses_expires DATETIME NOT NULL,
      ses_persistent TINYINT(1) NOT NULL DEFAULT 0,
      ses_revoked TINYINT(1) NOT NULL DEFAULT 0,
      ses_device VARCHAR(120) NULL,
      PRIMARY KEY (ses_id),
      UNIQUE KEY uq_ses_token (ses_token_hash),
      KEY idx_ses_user (use_id),
      CONSTRAINT fk_ses_user FOREIGN KEY (use_id) REFERENCES user (use_id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`);
  console.log('✔ Tabela user_session pronta.');

  // 5) Grupos de moradas (hierarquia: Casa, Família, Amigos, Trabalho... e subgrupos)
  await db.query(`
    CREATE TABLE IF NOT EXISTS address_group (
      grp_id INT NOT NULL AUTO_INCREMENT,
      use_id INT NOT NULL,
      grp_parent_id INT NULL,
      grp_name VARCHAR(30) NOT NULL,
      grp_icon VARCHAR(20) NOT NULL DEFAULT 'outros',
      grp_color VARCHAR(20) NOT NULL DEFAULT 'vermelho',
      grp_order INT NOT NULL DEFAULT 0,
      grp_created DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (grp_id),
      KEY idx_grp_user (use_id),
      CONSTRAINT fk_grp_user FOREIGN KEY (use_id) REFERENCES user (use_id) ON DELETE CASCADE,
      CONSTRAINT fk_grp_parent FOREIGN KEY (grp_parent_id) REFERENCES address_group (grp_id) ON DELETE SET NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`);
  console.log('✔ Tabela address_group pronta.');

  // Cada morada guardada (minha ou de outra pessoa) pode estar num grupo
  if (!(await colunaExiste('saved_address', 'grp_id'))) {
    await db.query(
      `ALTER TABLE saved_address
       ADD COLUMN grp_id INT NULL AFTER add_id,
       ADD CONSTRAINT fk_sav_group FOREIGN KEY (grp_id) REFERENCES address_group (grp_id) ON DELETE SET NULL`);
    console.log('✔ Coluna grp_id criada na tabela saved_address.');
  }

  // As moradas que cada pessoa criou passam a estar também na sua lista (para poderem ter grupo)
  const [ins] = await db.query(
    `INSERT IGNORE INTO saved_address (use_id, add_id, sav_favorite)
     SELECT use_id, add_id, 0 FROM moradadigital`);
  if (ins.affectedRows) console.log(`✔ ${ins.affectedRows} morada(s) própria(s) acrescentada(s) à lista do dono.`);

  // 6) Utilizadores de teste sem palavra-passe real -> palavra-passe de demonstração
  const hash = await bcrypt.hash(PASSWORD_DEMO, 10);
  const [r] = await db.query(
    "UPDATE user SET use_password_hash = ? WHERE use_password_hash NOT LIKE '$2%'", [hash]);
  if (r.affectedRows) console.log(`✔ ${r.affectedRows} utilizador(es) de teste com a palavra-passe "${PASSWORD_DEMO}".`);

  const [users] = await db.query(
    'SELECT use_name, use_email, use_verified, use_locked FROM user ORDER BY use_id');
  console.log('\nContas na base de dados:');
  for (const u of users) {
    const estado = u.use_locked ? 'BLOQUEADA' : (u.use_verified ? 'ativa' : 'por confirmar');
    console.log(`  ${u.use_email}  (${u.use_name}) — ${estado}`);
  }
}

main()
  .catch((err) => { console.error('✘ Erro na migração:', err.message); process.exitCode = 1; })
  .finally(() => db.end());

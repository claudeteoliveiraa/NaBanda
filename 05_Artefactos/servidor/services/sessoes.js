// Sessões guardadas no servidor: cada login cria uma linha em user_session.
// A app recebe um token aleatório; na BD guarda-se só o hash desse token.
const crypto = require('crypto');
const db = require('../db');
const { SESSAO_PERSISTENTE_DIAS, SESSAO_CURTA_HORAS } = require('../config');

const hash = (token) => crypto.createHash('sha256').update(String(token)).digest('hex');

function novaValidade(persistente) {
  const ms = persistente ? SESSAO_PERSISTENTE_DIAS * 24 * 3600 * 1000 : SESSAO_CURTA_HORAS * 3600 * 1000;
  return new Date(Date.now() + ms);
}

// Cria a sessão e devolve o token (só é mostrado esta vez).
async function criar(useId, persistente, dispositivo) {
  const token = crypto.randomBytes(32).toString('hex');
  const agora = new Date();
  const expira = novaValidade(persistente);
  await db.query(
    `INSERT INTO user_session
       (use_id, ses_token_hash, ses_created, ses_last_used, ses_expires, ses_persistent, ses_device)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    [useId, hash(token), agora, agora, expira, persistente ? 1 : 0,
      String(dispositivo || '').slice(0, 120) || null]);
  return { token, expira };
}

// Valida o token: sessão existente, não terminada, não expirada e conta não bloqueada.
// Se for válida, renova a validade (sessão "deslizante").
async function validar(token) {
  const [rows] = await db.query(
    `SELECT s.ses_id, s.ses_expires, s.ses_persistent, u.use_id, u.use_name, u.use_email, u.use_locked
     FROM user_session s JOIN user u ON u.use_id = s.use_id
     WHERE s.ses_token_hash = ? AND s.ses_revoked = 0`,
    [hash(token)]);
  const s = rows[0];
  if (!s || new Date(s.ses_expires) < new Date() || s.use_locked) return null;

  await db.query('UPDATE user_session SET ses_last_used = ?, ses_expires = ? WHERE ses_id = ?',
    [new Date(), novaValidade(Boolean(s.ses_persistent)), s.ses_id]);
  return s;
}

async function terminar(sesId) {
  await db.query('UPDATE user_session SET ses_revoked = 1 WHERE ses_id = ?', [sesId]);
}

// Termina todas as sessões de um utilizador (ex.: nova palavra-passe, conta bloqueada).
async function terminarTodas(useId) {
  const [r] = await db.query(
    'UPDATE user_session SET ses_revoked = 1 WHERE use_id = ? AND ses_revoked = 0', [useId]);
  return r.affectedRows || 0;
}

async function listarAtivas(useId) {
  const [rows] = await db.query(
    `SELECT ses_id, ses_device, ses_created, ses_last_used, ses_expires, ses_persistent
     FROM user_session WHERE use_id = ? AND ses_revoked = 0 AND ses_expires > ?
     ORDER BY ses_last_used DESC`,
    [useId, new Date()]);
  return rows;
}

module.exports = { criar, validar, terminar, terminarTodas, listarAtivas };

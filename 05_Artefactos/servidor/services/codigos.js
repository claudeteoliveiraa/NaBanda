// Códigos de 6 dígitos enviados por email (registo, login com 2 fatores e reset de palavra-passe).
const crypto = require('crypto');
const db = require('../db');
const email = require('./email');
const { ErroApi } = require('./erro');
const {
  CODIGO_VALIDADE_MIN, CODIGO_MAX_TENTATIVAS, CODIGO_ESPERA_REENVIO_S, MODO_DEMO_CODIGOS,
} = require('../config');

// Só no modo demo: último código de cada utilizador/tipo, para a app o preencher sozinha.
const codigosDemo = new Map();

// Extra a juntar às respostas: { codigoDemo } no modo demo, {} no resto.
function demo(useId, tipo) {
  if (!MODO_DEMO_CODIGOS) return {};
  const codigo = codigosDemo.get(`${useId}:${tipo}`);
  return codigo ? { codigoDemo: codigo } : {};
}

const hash = (codigo) => crypto.createHash('sha256').update(String(codigo)).digest('hex');

// Cria um código novo (anula os anteriores do mesmo tipo) e envia-o por email.
async function criarEEnviar(utilizador, tipo) {
  const [ultimo] = await db.query(
    `SELECT vco_created FROM verification_code
     WHERE use_id = ? AND vco_type = ? ORDER BY vco_id DESC LIMIT 1`,
    [utilizador.use_id, tipo]);
  if (ultimo.length) {
    const passados = (Date.now() - new Date(ultimo[0].vco_created).getTime()) / 1000;
    if (passados < CODIGO_ESPERA_REENVIO_S) {
      const espera = Math.ceil(CODIGO_ESPERA_REENVIO_S - passados);
      throw new ErroApi(429, `Espera ${espera} s antes de pedir um novo código.`, { esperaSegundos: espera });
    }
  }

  await db.query(
    'UPDATE verification_code SET vco_used = 1 WHERE use_id = ? AND vco_type = ? AND vco_used = 0',
    [utilizador.use_id, tipo]);

  const codigo = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
  const agora = new Date();
  const expira = new Date(agora.getTime() + CODIGO_VALIDADE_MIN * 60 * 1000);
  await db.query(
    `INSERT INTO verification_code (use_id, vco_type, vco_code_hash, vco_created, vco_expires)
     VALUES (?, ?, ?, ?, ?)`,
    [utilizador.use_id, tipo, hash(codigo), agora, expira]);

  if (MODO_DEMO_CODIGOS) codigosDemo.set(`${utilizador.use_id}:${tipo}`, codigo);
  await email.enviarCodigo(utilizador.use_email, utilizador.use_name, codigo, tipo);
}

// Confirma o código. Lança ErroApi se estiver errado, expirado ou sem tentativas.
async function verificar(useId, tipo, codigo) {
  const [rows] = await db.query(
    `SELECT vco_id, vco_code_hash, vco_expires, vco_attempts FROM verification_code
     WHERE use_id = ? AND vco_type = ? AND vco_used = 0 ORDER BY vco_id DESC LIMIT 1`,
    [useId, tipo]);
  const c = rows[0];

  if (!c || new Date(c.vco_expires) < new Date() || c.vco_attempts >= CODIGO_MAX_TENTATIVAS) {
    throw new ErroApi(400, 'O código expirou ou já não é válido. Pede um novo código.',
      { campos: { codigo: 'Código expirado. Pede um novo.' } });
  }

  const recebido = Buffer.from(hash(String(codigo || '').trim()));
  const certo = Buffer.from(c.vco_code_hash);
  if (recebido.length !== certo.length || !crypto.timingSafeEqual(recebido, certo)) {
    await db.query('UPDATE verification_code SET vco_attempts = vco_attempts + 1 WHERE vco_id = ?', [c.vco_id]);
    const restam = CODIGO_MAX_TENTATIVAS - (c.vco_attempts + 1);
    const msg = restam > 0
      ? `Código incorreto. Restam ${restam} tentativa(s).`
      : 'Código incorreto. Já não há tentativas: pede um novo código.';
    throw new ErroApi(400, msg, { campos: { codigo: 'Código incorreto.' } });
  }

  await db.query('UPDATE verification_code SET vco_used = 1 WHERE vco_id = ?', [c.vco_id]);
  codigosDemo.delete(`${useId}:${tipo}`);
}

module.exports = { criarEEnviar, verificar, demo };

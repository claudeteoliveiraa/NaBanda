const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../db');
const codigos = require('../services/codigos');
const sessoes = require('../services/sessoes');
const { ErroApi } = require('../services/erro');
const { criarDesafio2fa, lerDesafio2fa, autenticar } = require('../middleware/auth');
const { MAX_TENTATIVAS_LOGIN } = require('../config');

const router = express.Router();
const EMAIL_VALIDO = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MSG_BLOQUEADA = `Conta bloqueada após ${MAX_TENTATIVAS_LOGIN} tentativas falhadas. `
  + 'Redefine a palavra-passe para a desbloquear.';

const limparEmail = (email) => String(email || '').trim().toLowerCase();

// "claudete@gmail.com" -> "c*******@gmail.com"
function mascarar(email) {
  const [nome, dominio] = String(email).split('@');
  return `${nome.slice(0, 1)}${'*'.repeat(Math.max(nome.length - 1, 1))}@${dominio}`;
}

// Cria a sessão no servidor e devolve o token à app.
async function respostaSessao(u, manterSessao, dispositivo) {
  const { token, expira } = await sessoes.criar(u.use_id, manterSessao, dispositivo);
  return {
    token,
    sessao: { persistente: Boolean(manterSessao), expira },
    utilizador: { id: u.use_id, nome: u.use_name, email: u.use_email },
  };
}

// "Manter sessão iniciada" vem ligado por omissão.
const querManter = (valor) => valor !== false && valor !== 'false' && valor !== 0;

async function procurarPorEmail(email) {
  const [rows] = await db.query(
    `SELECT use_id, use_name, use_email, use_password_hash, use_verified, use_failed_logins, use_locked
     FROM user WHERE use_email = ?`, [limparEmail(email)]);
  return rows[0];
}

async function procurarPorId(id) {
  const [rows] = await db.query(
    `SELECT use_id, use_name, use_email, use_password_hash, use_verified, use_failed_logins, use_locked
     FROM user WHERE use_id = ?`, [id]);
  return rows[0];
}

// Envolve as rotas: erros ErroApi viram respostas { erro, ... } com o código certo.
const rota = (fn) => async (req, res) => {
  try {
    await fn(req, res);
  } catch (err) {
    if (err instanceof ErroApi) return res.status(err.status).json({ erro: err.message, ...err.extra });
    console.error(err);
    res.status(500).json({ erro: 'Erro interno do servidor.' });
  }
};

// POST /api/auth/registar  { nome, email, password }  -> envia código para confirmar o email
router.post('/registar', rota(async (req, res) => {
  const { nome, email, password } = req.body || {};
  const campos = {};
  if (!nome || String(nome).trim().length < 2) campos.nome = 'Indica o teu nome.';
  if (!email || !EMAIL_VALIDO.test(String(email).trim())) campos.email = 'Email inválido.';
  if (!password || String(password).length < 6) campos.password = 'Mínimo de 6 caracteres.';
  if (Object.keys(campos).length) throw new ErroApi(400, 'Verifica os campos assinalados.', { campos });

  const emailLimpo = limparEmail(email);
  const hash = await bcrypt.hash(String(password), 10);
  let r;
  try {
    [r] = await db.query(
      'INSERT INTO user (use_name, use_email, use_password_hash, use_verified) VALUES (?, ?, ?, 0)',
      [String(nome).trim(), emailLimpo, hash]);
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      throw new ErroApi(409, 'Já existe uma conta com este email.',
        { campos: { email: 'Este email já está registado.' } });
    }
    throw err;
  }

  await codigos.criarEEnviar({ use_id: r.insertId, use_name: String(nome).trim(), use_email: emailLimpo }, 'registo');
  res.status(201).json({
    precisaVerificacao: true,
    email: emailLimpo,
    mensagem: `Enviámos um código de confirmação para ${mascarar(emailLimpo)}.`,
    ...codigos.demo(r.insertId, 'registo'),
  });
}));

// POST /api/auth/verificar-email  { email, codigo }  -> confirma o registo e inicia sessão
router.post('/verificar-email', rota(async (req, res) => {
  const { email, codigo, manterSessao, dispositivo } = req.body || {};
  const u = await procurarPorEmail(email);
  if (!u) throw new ErroApi(400, 'Código inválido.', { campos: { codigo: 'Código inválido.' } });
  if (u.use_verified) throw new ErroApi(400, 'Esta conta já está confirmada. Inicia sessão.');

  await codigos.verificar(u.use_id, 'registo', codigo);
  await db.query('UPDATE user SET use_verified = 1 WHERE use_id = ?', [u.use_id]);
  res.json(await respostaSessao(u, querManter(manterSessao), dispositivo));
}));

// POST /api/auth/login  { email, password }  -> 1.º fator; envia código por email (2.º fator)
router.post('/login', rota(async (req, res) => {
  const { email, password, manterSessao } = req.body || {};
  const campos = {};
  if (!email) campos.email = 'Indica o email.';
  if (!password) campos.password = 'Indica a palavra-passe.';
  if (Object.keys(campos).length) throw new ErroApi(400, 'Verifica os campos assinalados.', { campos });

  const u = await procurarPorEmail(email);
  if (!u) throw new ErroApi(401, 'Email ou palavra-passe incorretos.');
  if (u.use_locked) throw new ErroApi(423, MSG_BLOQUEADA, { bloqueada: true });

  const certa = String(u.use_password_hash).startsWith('$2')
    && await bcrypt.compare(String(password), u.use_password_hash);

  if (!certa) {
    const falhas = u.use_failed_logins + 1;
    const bloquear = falhas >= MAX_TENTATIVAS_LOGIN;
    await db.query('UPDATE user SET use_failed_logins = ?, use_locked = ? WHERE use_id = ?',
      [falhas, bloquear ? 1 : 0, u.use_id]);
    if (bloquear) {
      await sessoes.terminarTodas(u.use_id); // por segurança, fecha as sessões abertas
      throw new ErroApi(423, MSG_BLOQUEADA, { bloqueada: true });
    }
    const restam = MAX_TENTATIVAS_LOGIN - falhas;
    throw new ErroApi(401,
      `Email ou palavra-passe incorretos. Resta(m) ${restam} tentativa(s) antes de a conta ser bloqueada.`,
      { tentativasRestantes: restam });
  }

  await db.query('UPDATE user SET use_failed_logins = 0 WHERE use_id = ?', [u.use_id]);

  // Conta ainda por confirmar: envia (outra vez) o código de registo
  if (!u.use_verified) {
    try { await codigos.criarEEnviar(u, 'registo'); } catch (err) { if (err.status !== 429) throw err; }
    throw new ErroApi(403, 'Ainda não confirmaste o teu email. Introduz o código que te enviámos.',
      { precisaVerificacao: true, email: u.use_email, ...codigos.demo(u.use_id, 'registo') });
  }

  // 2.º fator: código por email. Se já foi enviado há pouco, o anterior continua válido.
  try { await codigos.criarEEnviar(u, 'login'); } catch (err) { if (err.status !== 429) throw err; }
  res.json({
    precisa2fa: true,
    desafio: criarDesafio2fa(u, querManter(manterSessao)),
    email: u.use_email,
    mensagem: `Enviámos um código de acesso para ${mascarar(u.use_email)}.`,
    ...codigos.demo(u.use_id, 'login'),
  });
}));

// POST /api/auth/login/2fa  { desafio, codigo }  -> 2.º fator; devolve o token de sessão
router.post('/login/2fa', rota(async (req, res) => {
  const { desafio, codigo, dispositivo } = req.body || {};
  const pedido = lerDesafio2fa(desafio);
  if (!pedido) throw new ErroApi(401, 'O pedido de início de sessão expirou. Entra novamente.', { desafioExpirado: true });

  const u = await procurarPorId(pedido.id);
  if (!u) throw new ErroApi(401, 'Conta inexistente.', { desafioExpirado: true });
  if (u.use_locked) throw new ErroApi(423, MSG_BLOQUEADA, { bloqueada: true });

  await codigos.verificar(u.use_id, 'login', codigo);
  res.json(await respostaSessao(u, pedido.manter, dispositivo));
}));

// POST /api/auth/reenviar-codigo  { tipo: 'registo'|'login'|'reset', email?, desafio? }
router.post('/reenviar-codigo', rota(async (req, res) => {
  const { tipo, email, desafio } = req.body || {};
  if (!['registo', 'login', 'reset'].includes(tipo)) throw new ErroApi(400, 'Tipo de código inválido.');

  const u = tipo === 'login' ? await procurarPorId(lerDesafio2fa(desafio)?.id) : await procurarPorEmail(email);
  if (!u && tipo === 'login') throw new ErroApi(401, 'O pedido de início de sessão expirou. Entra novamente.', { desafioExpirado: true });

  // Para registo/reset respondemos igual mesmo que o email não exista (não revela contas).
  if (u && !(tipo === 'registo' && u.use_verified)) await codigos.criarEEnviar(u, tipo);
  res.json({
    mensagem: 'Se os dados estiverem certos, enviámos um novo código.',
    ...(u ? codigos.demo(u.use_id, tipo) : {}),
  });
}));

// POST /api/auth/recuperar  { email }  -> envia código para redefinir a palavra-passe
router.post('/recuperar', rota(async (req, res) => {
  const { email } = req.body || {};
  if (!email || !EMAIL_VALIDO.test(String(email).trim())) {
    throw new ErroApi(400, 'Indica um email válido.', { campos: { email: 'Email inválido.' } });
  }
  const u = await procurarPorEmail(email);
  if (u) await codigos.criarEEnviar(u, 'reset');
  res.json({
    mensagem: 'Se existir uma conta com este email, enviámos um código para redefinir a palavra-passe.',
    ...(u ? codigos.demo(u.use_id, 'reset') : {}),
  });
}));

// POST /api/auth/redefinir  { email, codigo, password }  -> nova palavra-passe e conta desbloqueada
router.post('/redefinir', rota(async (req, res) => {
  const { email, codigo, password } = req.body || {};
  const campos = {};
  if (!codigo || !/^\d{6}$/.test(String(codigo).trim())) campos.codigo = 'O código tem 6 dígitos.';
  if (!password || String(password).length < 6) campos.password = 'Mínimo de 6 caracteres.';
  if (Object.keys(campos).length) throw new ErroApi(400, 'Verifica os campos assinalados.', { campos });

  const u = await procurarPorEmail(email);
  if (!u) throw new ErroApi(400, 'O código expirou ou já não é válido. Pede um novo código.');

  await codigos.verificar(u.use_id, 'reset', codigo);
  const hash = await bcrypt.hash(String(password), 10);
  await db.query(
    `UPDATE user SET use_password_hash = ?, use_failed_logins = 0, use_locked = 0, use_verified = 1
     WHERE use_id = ?`, [hash, u.use_id]);
  await sessoes.terminarTodas(u.use_id); // a palavra-passe mudou: fecha todas as sessões
  res.json({ mensagem: 'Palavra-passe alterada e conta desbloqueada. Já podes entrar.' });
}));

// GET /api/auth/eu -> confirma que a sessão continua ativa no servidor
router.get('/eu', autenticar, (req, res) => {
  res.json({ utilizador: req.utilizador, sessao: req.sessao });
});

// GET /api/auth/sessoes -> sessões ativas do utilizador (dispositivos com sessão iniciada)
router.get('/sessoes', autenticar, rota(async (req, res) => {
  const lista = await sessoes.listarAtivas(req.utilizador.id);
  res.json(lista.map((s) => ({
    id: s.ses_id,
    dispositivo: s.ses_device,
    criada: s.ses_created,
    ultimoUso: s.ses_last_used,
    expira: s.ses_expires,
    persistente: Boolean(s.ses_persistent),
    atual: s.ses_id === req.sessao.id,
  })));
}));

// POST /api/auth/sair -> termina esta sessão no servidor
router.post('/sair', autenticar, rota(async (req, res) => {
  await sessoes.terminar(req.sessao.id);
  res.json({ mensagem: 'Sessão terminada.' });
}));

// POST /api/auth/sair-todos -> termina a sessão em todos os dispositivos
router.post('/sair-todos', autenticar, rota(async (req, res) => {
  const n = await sessoes.terminarTodas(req.utilizador.id);
  res.json({ mensagem: `Sessão terminada em ${n} dispositivo(s).`, sessoesTerminadas: n });
}));

module.exports = router;

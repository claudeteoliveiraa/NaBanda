const jwt = require('jsonwebtoken');
const { JWT_SECRET } = require('../config');
const sessoes = require('../services/sessoes');

// Token temporário entre a palavra-passe e o código do 2.º fator (10 minutos).
// Guarda também a escolha "manter sessão iniciada".
function criarDesafio2fa(utilizador, manterSessao) {
  return jwt.sign({ tipo: '2fa', manter: Boolean(manterSessao) }, JWT_SECRET,
    { subject: String(utilizador.use_id), expiresIn: '10m' });
}

// Devolve { id, manter } do desafio, ou null se for inválido/expirado.
function lerDesafio2fa(desafio) {
  try {
    const dados = jwt.verify(String(desafio || ''), JWT_SECRET);
    return dados.tipo === '2fa' ? { id: Number(dados.sub), manter: Boolean(dados.manter) } : null;
  } catch {
    return null;
  }
}

// Autenticação: só deixa passar pedidos com "Authorization: Bearer <token>"
// de uma sessão válida guardada no servidor.
async function autenticar(req, res, next) {
  const cabecalho = req.headers.authorization || '';
  const [tipo, token] = cabecalho.split(' ');

  if (tipo !== 'Bearer' || !token) {
    return res.status(401).json({ erro: 'Sessão em falta. Inicia sessão.' });
  }

  try {
    const s = await sessoes.validar(token);
    if (!s) return res.status(401).json({ erro: 'Sessão expirada. Inicia sessão novamente.' });
    req.utilizador = { id: s.use_id, nome: s.use_name, email: s.use_email };
    req.sessao = { id: s.ses_id, persistente: Boolean(s.ses_persistent) };
    next();
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao validar a sessão.' });
  }
}

module.exports = { criarDesafio2fa, lerDesafio2fa, autenticar };

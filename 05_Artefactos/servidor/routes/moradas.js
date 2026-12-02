const express = require('express');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const multer = require('multer');
const db = require('../db');
const { autenticar } = require('../middleware/auth');
const { CATEGORIAS_FOTO, MAX_FOTOS, MAX_TAMANHO_FOTO_MB, DURACOES_PARTILHA, URL_PUBLICO } = require('../config');
const { grupoValido } = require('./grupos');

const router = express.Router();
const PASTA_UPLOADS = path.join(__dirname, '..', 'uploads');
fs.mkdirSync(PASTA_UPLOADS, { recursive: true });

// ---------- Upload de fotografias (multer) ----------
const EXTENSOES = { 'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp', 'image/heic': '.heic' };
const EXT_ACEITES = ['.jpg', '.jpeg', '.png', '.webp', '.heic'];

const upload = multer({
  storage: multer.diskStorage({
    destination: PASTA_UPLOADS,
    filename: (req, file, cb) => {
      const ext = EXTENSOES[file.mimetype] || path.extname(file.originalname).toLowerCase() || '.jpg';
      cb(null, `${Date.now()}-${crypto.randomBytes(4).toString('hex')}${ext}`);
    },
  }),
  limits: { fileSize: MAX_TAMANHO_FOTO_MB * 1024 * 1024, files: MAX_FOTOS },
  fileFilter: (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    if (file.mimetype.startsWith('image/') || EXT_ACEITES.includes(ext)) return cb(null, true);
    const err = new Error('Só são aceites imagens (JPG, PNG, WEBP ou HEIC).');
    err.code = 'TIPO_INVALIDO';
    cb(err);
  },
});

function apagarFicheiros(files = []) {
  for (const f of files) fs.promises.unlink(f.path).catch(() => {});
}

// ---------- Ajudas ----------
// O 1.º parâmetro é SEMPRE o id do utilizador: junta o grupo/favorito que ELE deu à morada.
const SELECT_MORADA = `
  SELECT m.add_id, m.add_name, m.add_code, m.add_description, m.use_id, m.loc_id,
         l.loc_latitude, l.loc_longitude, u.use_name, s.grp_id, s.sav_favorite, s.sav_id
  FROM moradadigital m
  JOIN location l ON m.loc_id = l.loc_id
  JOIN user u ON m.use_id = u.use_id
  LEFT JOIN saved_address s ON s.add_id = m.add_id AND s.use_id = ?`;

async function umaMorada(addId, useId) {
  const [rows] = await db.query(`${SELECT_MORADA} WHERE m.add_id = ?`, [useId, addId]);
  const [morada] = await comFotografias(rows, useId);
  return morada;
}

// Junta as fotografias (ligadas pela localização) a cada morada.
async function comFotografias(moradas, useId) {
  if (!moradas.length) return [];
  const locIds = [...new Set(moradas.map((m) => m.loc_id))];
  const [fotos] = await db.query(
    `SELECT pho_id, loc_id, pho_file_path, pho_caption, pho_category
     FROM photograph WHERE loc_id IN (?) ORDER BY pho_id`,
    [locIds]
  );
  return moradas.map(({ loc_id, use_id, grp_id, sav_favorite, sav_id, ...m }) => ({
    ...m,
    proprietario: use_id,
    minha: use_id === useId,
    grupo: grp_id ?? null,
    favorita: Boolean(sav_favorite),
    fotografias: fotos
      .filter((f) => f.loc_id === loc_id)
      .map((f) => ({ id: f.pho_id, url: f.pho_file_path, categoria: f.pho_category, legenda: f.pho_caption })),
  }));
}

// Todas as rotas de moradas exigem sessão iniciada.
router.use(autenticar);

// GET /api/moradas -> as moradas do utilizador + as que guardou de outras pessoas
router.get('/', async (req, res) => {
  try {
    const useId = req.utilizador.id;
    const [rows] = await db.query(
      `${SELECT_MORADA} WHERE m.use_id = ? OR s.sav_id IS NOT NULL ORDER BY m.add_id DESC`, [useId, useId]);
    res.json(await comFotografias(rows, useId));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao carregar moradas.' });
  }
});

// Encontra a morada pelo código dela (NAB-...) ou por um código de partilha ativo (NBP-...)
async function addIdPorCodigo(codigo) {
  const c = String(codigo || '').trim();
  if (!c) return null;
  const [rows] = await db.query('SELECT add_id FROM moradadigital WHERE add_code = ?', [c]);
  if (rows[0]) return rows[0].add_id;
  const partilha = await partilhaPorCodigo(c);
  return partilha && estadoPartilha(partilha) === 'ativa' ? partilha.add_id : null;
}

// GET /api/moradas/:codigo -> consultar uma morada pelo código
router.get('/:codigo', async (req, res) => {
  try {
    const addId = await addIdPorCodigo(req.params.codigo);
    if (!addId) return res.status(404).json({ erro: 'Não existe nenhuma morada com este código (ou o link expirou).' });
    res.json(await umaMorada(addId, req.utilizador.id));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao consultar a morada.' });
  }
});

// POST /api/moradas (multipart/form-data)
// Campos: nome, referencias, latitude, longitude, categorias (JSON, ex.: ["entrada","rua"])
// Ficheiros: fotos (1 a 6 imagens, pela mesma ordem das categorias)
router.post('/', upload.array('fotos', MAX_FOTOS), async (req, res) => {
  const files = req.files || [];
  const { nome, referencias, latitude, longitude } = req.body || {};
  const campos = {};

  let categorias = [];
  try { categorias = JSON.parse(req.body?.categorias || '[]'); } catch { categorias = null; }

  if (!nome || String(nome).trim().length < 2) campos.nome = 'Indica um nome com pelo menos 2 letras.';
  if (!referencias || String(referencias).trim().length < 3) campos.referencias = 'Indica pelo menos um ponto de referência.';

  const lat = Number(latitude), lng = Number(longitude);
  if (latitude === undefined || latitude === '' || !Number.isFinite(lat) || lat < -90 || lat > 90) campos.latitude = 'Latitude inválida.';
  if (longitude === undefined || longitude === '' || !Number.isFinite(lng) || lng < -180 || lng > 180) campos.longitude = 'Longitude inválida.';

  if (!files.length) {
    campos.fotos = 'Adiciona pelo menos uma fotografia.';
  } else if (!Array.isArray(categorias) || categorias.length !== files.length
      || categorias.some((c) => !CATEGORIAS_FOTO.includes(c))) {
    campos.fotos = `Cada fotografia precisa de uma categoria válida (${CATEGORIAS_FOTO.join(', ')}).`;
  }

  const useId = req.utilizador.id; // o dono vem do token, não do pedido
  let grupo = { ok: true, id: null };
  try { grupo = await grupoValido(req.body?.grupo, useId); } catch (err) { console.error(err); }
  if (!grupo.ok) campos.grupo = 'Escolhe um dos teus grupos.';

  if (Object.keys(campos).length) {
    apagarFicheiros(files);
    return res.status(400).json({ erro: 'Verifica os campos assinalados.', campos });
  }

  let ligacao;
  try {
    ligacao = await db.getConnection();
    await ligacao.beginTransaction();

    const [loc] = await ligacao.query(
      'INSERT INTO location (loc_latitude, loc_longitude) VALUES (?, ?)', [lat, lng]);

    const codigo = `NAB-${Date.now()}`;
    const [mor] = await ligacao.query(
      `INSERT INTO moradadigital (use_id, loc_id, add_name, add_description, add_code)
       VALUES (?, ?, ?, ?, ?)`,
      [useId, loc.insertId, String(nome).trim(), String(referencias).trim(), codigo]);

    for (let i = 0; i < files.length; i++) {
      await ligacao.query(
        `INSERT INTO photograph (loc_id, use_id, pho_file_path, pho_caption, pho_category)
         VALUES (?, ?, ?, ?, ?)`,
        [loc.insertId, useId, `/uploads/${files[i].filename}`, null, categorias[i]]);
    }

    await ligacao.query(
      'INSERT INTO saved_address (use_id, add_id, grp_id, sav_favorite) VALUES (?, ?, ?, 0)', [useId, mor.insertId, grupo.id]);

    await ligacao.commit();

    res.status(201).json(await umaMorada(mor.insertId, useId));
  } catch (err) {
    if (ligacao) await ligacao.rollback().catch(() => {});
    apagarFicheiros(files);
    console.error(err);
    res.status(500).json({ erro: 'Erro ao criar morada.' });
  } finally {
    if (ligacao) ligacao.release();
  }
});

// Procura a morada pelo id e confirma que pertence ao utilizador (autorização).
async function moradaDoUtilizador(req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ erro: 'Identificador de morada inválido.' });
    return null;
  }
  const [rows] = await db.query('SELECT add_id, use_id, loc_id FROM moradadigital WHERE add_id = ?', [id]);
  const m = rows[0];
  if (!m) {
    res.status(404).json({ erro: 'Esta morada já não existe.' });
    return null;
  }
  if (m.use_id !== req.utilizador.id) {
    res.status(403).json({ erro: 'Não podes alterar moradas de outra pessoa.' });
    return null;
  }
  return m;
}

// PUT /api/moradas/:id  { nome, referencias, latitude?, longitude? } -> editar a própria morada
router.put('/:id', async (req, res) => {
  const { nome, referencias, latitude, longitude } = req.body || {};
  const campos = {};
  if (!nome || String(nome).trim().length < 2) campos.nome = 'Indica um nome com pelo menos 2 letras.';
  if (!referencias || String(referencias).trim().length < 3) campos.referencias = 'Indica pelo menos um ponto de referência.';
  const mudaLocal = latitude !== undefined || longitude !== undefined;
  const lat = Number(latitude), lng = Number(longitude);
  if (mudaLocal) {
    if (!Number.isFinite(lat) || lat < -90 || lat > 90) campos.latitude = 'Latitude inválida.';
    if (!Number.isFinite(lng) || lng < -180 || lng > 180) campos.longitude = 'Longitude inválida.';
  }
  const mudaGrupo = req.body && 'grupo' in req.body;
  let grupo = { ok: true, id: null };
  if (mudaGrupo) {
    try { grupo = await grupoValido(req.body.grupo, req.utilizador.id); } catch (err) { console.error(err); grupo = { ok: false }; }
    if (!grupo.ok) campos.grupo = 'Escolhe um dos teus grupos.';
  }
  if (Object.keys(campos).length) return res.status(400).json({ erro: 'Verifica os campos assinalados.', campos });

  let ligacao;
  try {
    const m = await moradaDoUtilizador(req, res);
    if (!m) return;

    ligacao = await db.getConnection();
    await ligacao.beginTransaction();
    await ligacao.query('UPDATE moradadigital SET add_name = ?, add_description = ? WHERE add_id = ?',
      [String(nome).trim(), String(referencias).trim(), m.add_id]);
    if (mudaLocal) {
      await ligacao.query('UPDATE location SET loc_latitude = ?, loc_longitude = ? WHERE loc_id = ?',
        [lat, lng, m.loc_id]);
    }
    if (mudaGrupo) {
      await ligacao.query(
        `INSERT INTO saved_address (use_id, add_id, grp_id, sav_favorite) VALUES (?, ?, ?, 0)
         ON DUPLICATE KEY UPDATE grp_id = VALUES(grp_id)`, [req.utilizador.id, m.add_id, grupo.id]);
    }
    await ligacao.commit();

    res.json(await umaMorada(m.add_id, req.utilizador.id));
  } catch (err) {
    if (ligacao) await ligacao.rollback().catch(() => {});
    console.error(err);
    res.status(500).json({ erro: 'Erro ao guardar as alterações.' });
  } finally {
    if (ligacao) ligacao.release();
  }
});

// DELETE /api/moradas/:id -> eliminar a própria morada (e tudo o que depende dela)
router.delete('/:id', async (req, res) => {
  let ligacao;
  let ficheiros = [];
  try {
    const m = await moradaDoUtilizador(req, res);
    if (!m) return;

    ligacao = await db.getConnection();
    await ligacao.beginTransaction();
    const id = m.add_id;
    // Primeiro o que aponta para as partilhas desta morada, depois o resto
    await ligacao.query(
      'DELETE FROM consultation_history WHERE add_id = ? OR sha_id IN (SELECT sha_id FROM sharing WHERE add_id = ?)', [id, id]);
    await ligacao.query(
      'DELETE FROM notification WHERE add_id = ? OR sha_id IN (SELECT sha_id FROM sharing WHERE add_id = ?)', [id, id]);
    await ligacao.query('DELETE FROM report WHERE add_id = ?', [id]);
    await ligacao.query('DELETE FROM evaluation WHERE add_id = ?', [id]);
    await ligacao.query('DELETE FROM sharing WHERE add_id = ?', [id]);
    await ligacao.query('DELETE FROM saved_address WHERE add_id = ?', [id]);
    await ligacao.query('DELETE FROM moradareferencia WHERE id_descricao = ?', [id]);
    await ligacao.query('DELETE FROM moradadigital WHERE add_id = ?', [id]);

    // A localização (e as fotos) só se apagam se nenhuma outra morada a usar
    const [uso] = await ligacao.query('SELECT COUNT(*) AS n FROM moradadigital WHERE loc_id = ?', [m.loc_id]);
    if (Number(uso[0].n) === 0) {
      const [fotos] = await ligacao.query('SELECT pho_file_path FROM photograph WHERE loc_id = ?', [m.loc_id]);
      ficheiros = fotos.map((f) => f.pho_file_path).filter((c) => String(c).startsWith('/uploads/'));
      await ligacao.query('DELETE FROM photograph WHERE loc_id = ?', [m.loc_id]);
      await ligacao.query('DELETE FROM location WHERE loc_id = ?', [m.loc_id]);
    }
    await ligacao.commit();

    for (const c of ficheiros) {
      fs.promises.unlink(path.join(PASTA_UPLOADS, path.basename(c))).catch(() => {});
    }
    res.json({ mensagem: 'Morada eliminada.' });
  } catch (err) {
    if (ligacao) await ligacao.rollback().catch(() => {});
    console.error(err);
    res.status(500).json({ erro: 'Erro ao eliminar a morada.' });
  } finally {
    if (ligacao) ligacao.release();
  }
});

// ======================================================================
//  Organizar a lista: guardar moradas de outras pessoas, grupo e favorito
// ======================================================================

// POST /api/moradas/guardar { codigo, grupo? } -> guardar a morada de outra pessoa (ex.: da mãe) num grupo
router.post('/guardar', async (req, res) => {
  try {
    const useId = req.utilizador.id;
    const addId = await addIdPorCodigo(req.body?.codigo);
    if (!addId) return res.status(404).json({ erro: 'Não existe nenhuma morada com este código (ou o link expirou).' });
    const grupo = await grupoValido(req.body?.grupo, useId);
    if (!grupo.ok) return res.status(400).json({ erro: 'Verifica os campos assinalados.', campos: { grupo: 'Escolhe um dos teus grupos.' } });

    await db.query(
      `INSERT INTO saved_address (use_id, add_id, grp_id, sav_favorite) VALUES (?, ?, ?, 0)
       ON DUPLICATE KEY UPDATE grp_id = VALUES(grp_id)`, [useId, addId, grupo.id]);
    res.status(201).json(await umaMorada(addId, useId));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao guardar a morada.' });
  }
});

// Morada a que o utilizador tem acesso: é dele ou está na lista dele.
async function moradaNaLista(req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ erro: 'Identificador de morada inválido.' });
    return null;
  }
  const [rows] = await db.query(`${SELECT_MORADA} WHERE m.add_id = ?`, [req.utilizador.id, id]);
  const m = rows[0];
  if (!m) { res.status(404).json({ erro: 'Esta morada já não existe.' }); return null; }
  if (m.use_id !== req.utilizador.id && !m.sav_id) {
    res.status(403).json({ erro: 'Esta morada não está na tua lista.' });
    return null;
  }
  return m;
}

// PATCH /api/moradas/:id/guardada { grupo?, favorita? } -> mudar de grupo / marcar favorita
router.patch('/:id/guardada', async (req, res) => {
  try {
    const m = await moradaNaLista(req, res);
    if (!m) return;
    const body = req.body || {};
    const grupo = 'grupo' in body ? await grupoValido(body.grupo, req.utilizador.id) : { ok: true, id: m.grp_id ?? null };
    if (!grupo.ok) return res.status(400).json({ erro: 'Verifica os campos assinalados.', campos: { grupo: 'Escolhe um dos teus grupos.' } });
    const favorita = 'favorita' in body ? (body.favorita ? 1 : 0) : (m.sav_favorite ? 1 : 0);

    await db.query(
      `INSERT INTO saved_address (use_id, add_id, grp_id, sav_favorite) VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE grp_id = VALUES(grp_id), sav_favorite = VALUES(sav_favorite)`,
      [req.utilizador.id, m.add_id, grupo.id, favorita]);
    res.json(await umaMorada(m.add_id, req.utilizador.id));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao organizar a morada.' });
  }
});

// DELETE /api/moradas/:id/guardada -> tirar da minha lista uma morada de outra pessoa
router.delete('/:id/guardada', async (req, res) => {
  try {
    const m = await moradaNaLista(req, res);
    if (!m) return;
    if (m.use_id === req.utilizador.id) {
      return res.status(400).json({ erro: 'Esta morada é tua. Para a apagar usa "Eliminar morada".' });
    }
    await db.query('DELETE FROM saved_address WHERE use_id = ? AND add_id = ?', [req.utilizador.id, m.add_id]);
    res.json({ mensagem: 'Morada retirada da tua lista.' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao retirar a morada.' });
  }
});

// ======================================================================
//  Partilhas temporárias (link para quem quiseres, com prazo e revogação)
// ======================================================================
const ALFABETO = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // sem 0/O e 1/I para não haver confusões
function novoCodigoPartilha() {
  const bytes = crypto.randomBytes(8);
  return 'NBP-' + Array.from(bytes, (b) => ALFABETO[b % ALFABETO.length]).join('');
}

async function partilhaPorCodigo(codigo) {
  const [rows] = await db.query(
    `SELECT sha_id, add_id, use_id, sha_code, sha_creation_date, sha_expiration_date, sha_active
     FROM sharing WHERE sha_code = ?`, [codigo]);
  return rows[0] || null;
}

function estadoPartilha(p) {
  if (!p.sha_active) return 'revogada';
  if (p.sha_expiration_date && new Date(p.sha_expiration_date) <= new Date()) return 'expirada';
  return 'ativa';
}

const urlBase = (req) => require('../services/url_publico').urlPublico(req);

const formatarPartilha = (req, p) => ({
  id: p.sha_id,
  codigo: p.sha_code,
  link: `${urlBase(req)}/p/${p.sha_code}`,
  criada: p.sha_creation_date,
  expira: p.sha_expiration_date,
  estado: estadoPartilha(p),
  consultas: Number(p.consultas || 0),
});

// POST /api/moradas/:id/partilhas { duracao: 'entrega' | '24h' | '7d' | 'sempre' }
router.post('/:id/partilhas', async (req, res) => {
  try {
    const duracao = req.body?.duracao ?? 'entrega';
    if (!Object.prototype.hasOwnProperty.call(DURACOES_PARTILHA, duracao)) {
      return res.status(400).json({ erro: 'Escolhe quanto tempo o link fica ativo.', campos: { duracao: 'Duração inválida.' } });
    }
    const m = await moradaDoUtilizador(req, res);
    if (!m) return;

    const ms = DURACOES_PARTILHA[duracao];
    const agora = new Date();
    const expira = ms === null ? null : new Date(agora.getTime() + ms);
    let codigo = novoCodigoPartilha();
    for (let i = 0; i < 3 && (await partilhaPorCodigo(codigo)); i++) codigo = novoCodigoPartilha();

    const [r] = await db.query(
      `INSERT INTO sharing (add_id, use_id, sha_code, sha_creation_date, sha_expiration_date, sha_active)
       VALUES (?, ?, ?, ?, ?, 1)`, [m.add_id, req.utilizador.id, codigo, agora, expira]);
    res.status(201).json(formatarPartilha(req, {
      sha_id: r.insertId, sha_code: codigo, sha_creation_date: agora, sha_expiration_date: expira, sha_active: 1, consultas: 0,
    }));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao criar o link de partilha.' });
  }
});

// GET /api/moradas/:id/partilhas -> histórico de links desta morada (mais recentes primeiro)
router.get('/:id/partilhas', async (req, res) => {
  try {
    const m = await moradaDoUtilizador(req, res);
    if (!m) return;
    const [rows] = await db.query(
      `SELECT s.sha_id, s.sha_code, s.sha_creation_date, s.sha_expiration_date, s.sha_active,
              (SELECT COUNT(*) FROM consultation_history h WHERE h.sha_id = s.sha_id) AS consultas
       FROM sharing s WHERE s.add_id = ? ORDER BY s.sha_id DESC`, [m.add_id]);
    res.json(rows.map((p) => formatarPartilha(req, p)));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao carregar as partilhas.' });
  }
});

// POST /api/moradas/:id/partilhas/:sha/revogar -> o link deixa de funcionar logo
router.post('/:id/partilhas/:sha/revogar', async (req, res) => {
  try {
    const m = await moradaDoUtilizador(req, res);
    if (!m) return;
    const [r] = await db.query('UPDATE sharing SET sha_active = 0 WHERE sha_id = ? AND add_id = ?',
      [Number(req.params.sha), m.add_id]);
    if (!r.affectedRows) return res.status(404).json({ erro: 'Este link já não existe.' });
    res.json({ mensagem: 'Link desativado. Quem o tiver já não consegue ver a morada.' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao desativar o link.' });
  }
});

module.exports = router;
module.exports.partilhaPorCodigo = partilhaPorCodigo;
module.exports.estadoPartilha = estadoPartilha;

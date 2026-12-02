// Grupos de moradas — a "hierarquia" de cada utilizador.
// Ex.: Casa, Família (› Avós, Tios), Amigos, Trabalho, ou grupos criados pela pessoa.
// Cada grupo pertence a um utilizador e pode ter um grupo-pai (só 1 nível de subgrupos).
const express = require('express');
const db = require('../db');
const { autenticar } = require('../middleware/auth');
const { ICONES_GRUPO, CORES_GRUPO, GRUPOS_INICIAIS, MAX_GRUPOS } = require('../config');

const router = express.Router();
router.use(autenticar);

const SELECT_GRUPOS = `
  SELECT g.grp_id, g.grp_parent_id, g.grp_name, g.grp_icon, g.grp_color, g.grp_order,
         (SELECT COUNT(*) FROM saved_address s WHERE s.grp_id = g.grp_id AND s.use_id = g.use_id) AS total
  FROM address_group g
  WHERE g.use_id = ?
  ORDER BY g.grp_order, g.grp_id`;

const formatar = (g) => ({
  id: g.grp_id,
  pai: g.grp_parent_id ?? null,
  nome: g.grp_name,
  icone: g.grp_icon,
  cor: g.grp_color,
  ordem: g.grp_order,
  total: Number(g.total || 0),
});

async function listar(useId) {
  const [rows] = await db.query(SELECT_GRUPOS, [useId]);
  return rows.map(formatar);
}

// Valida nome/ícone/cor/pai. Devolve { campos } com erros ou { valores }.
async function validar(body, useId, grupoAtual = null) {
  const campos = {};
  const nome = String(body?.nome ?? grupoAtual?.grp_name ?? '').trim();
  const icone = body?.icone ?? grupoAtual?.grp_icon ?? 'outros';
  const cor = body?.cor ?? grupoAtual?.grp_color ?? 'vermelho';
  let pai = body && 'pai' in body ? body.pai : (grupoAtual?.grp_parent_id ?? null);
  if (pai === '' || pai === undefined) pai = null;

  if (nome.length < 1 || nome.length > 30) campos.nome = 'O nome do grupo deve ter entre 1 e 30 letras.';
  if (!ICONES_GRUPO.includes(icone)) campos.icone = 'Ícone inválido.';
  if (!CORES_GRUPO.includes(cor)) campos.cor = 'Cor inválida.';

  const grupos = await listar(useId);
  if (!campos.nome && grupos.some((g) => g.nome.toLowerCase() === nome.toLowerCase() && g.id !== grupoAtual?.grp_id)) {
    campos.nome = 'Já tens um grupo com este nome.';
  }
  if (pai !== null) {
    pai = Number(pai);
    const g = grupos.find((x) => x.id === pai);
    if (!g) campos.pai = 'O grupo principal escolhido não existe.';
    else if (g.pai !== null) campos.pai = 'Só é possível criar subgrupos dentro de um grupo principal.';
    else if (grupoAtual && pai === grupoAtual.grp_id) campos.pai = 'Um grupo não pode ficar dentro de si próprio.';
    else if (grupoAtual && grupos.some((x) => x.pai === grupoAtual.grp_id)) {
      campos.pai = 'Este grupo tem subgrupos, por isso tem de ficar como grupo principal.';
    }
  }
  return { campos, valores: { nome, icone, cor, pai }, grupos };
}

async function grupoDoUtilizador(req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ erro: 'Identificador de grupo inválido.' });
    return null;
  }
  const [rows] = await db.query(
    'SELECT grp_id, use_id, grp_parent_id, grp_name, grp_icon, grp_color FROM address_group WHERE grp_id = ?', [id]);
  const g = rows[0];
  if (!g) { res.status(404).json({ erro: 'Este grupo já não existe.' }); return null; }
  if (g.use_id !== req.utilizador.id) { res.status(403).json({ erro: 'Este grupo não é teu.' }); return null; }
  return g;
}

// GET /api/grupos -> grupos do utilizador (na primeira vez cria Casa, Família, Amigos e Trabalho)
router.get('/', async (req, res) => {
  try {
    const useId = req.utilizador.id;
    let grupos = await listar(useId);
    if (!grupos.length) {
      for (let i = 0; i < GRUPOS_INICIAIS.length; i++) {
        const g = GRUPOS_INICIAIS[i];
        await db.query(
          'INSERT INTO address_group (use_id, grp_parent_id, grp_name, grp_icon, grp_color, grp_order) VALUES (?, ?, ?, ?, ?, ?)',
          [useId, null, g.nome, g.icone, g.cor, i]);
      }
      grupos = await listar(useId);
    }
    res.json(grupos);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao carregar os grupos.' });
  }
});

// POST /api/grupos { nome, icone, cor, pai? }
router.post('/', async (req, res) => {
  try {
    const useId = req.utilizador.id;
    const { campos, valores, grupos } = await validar(req.body, useId);
    if (grupos.length >= MAX_GRUPOS) return res.status(400).json({ erro: `Podes ter no máximo ${MAX_GRUPOS} grupos.` });
    if (Object.keys(campos).length) return res.status(400).json({ erro: 'Verifica os campos assinalados.', campos });

    const [r] = await db.query(
      'INSERT INTO address_group (use_id, grp_parent_id, grp_name, grp_icon, grp_color, grp_order) VALUES (?, ?, ?, ?, ?, ?)',
      [useId, valores.pai, valores.nome, valores.icone, valores.cor, grupos.length]);
    const criado = (await listar(useId)).find((g) => g.id === r.insertId);
    res.status(201).json(criado);
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao criar o grupo.' });
  }
});

// PUT /api/grupos/:id { nome?, icone?, cor?, pai? }
router.put('/:id', async (req, res) => {
  try {
    const g = await grupoDoUtilizador(req, res);
    if (!g) return;
    const { campos, valores } = await validar(req.body, req.utilizador.id, g);
    if (Object.keys(campos).length) return res.status(400).json({ erro: 'Verifica os campos assinalados.', campos });
    await db.query(
      'UPDATE address_group SET grp_name = ?, grp_icon = ?, grp_color = ?, grp_parent_id = ? WHERE grp_id = ?',
      [valores.nome, valores.icone, valores.cor, valores.pai, g.grp_id]);
    res.json((await listar(req.utilizador.id)).find((x) => x.id === g.grp_id));
  } catch (err) {
    console.error(err);
    res.status(500).json({ erro: 'Erro ao guardar o grupo.' });
  }
});

// DELETE /api/grupos/:id -> as moradas não são apagadas, só ficam "sem grupo";
// os subgrupos passam a grupos principais.
router.delete('/:id', async (req, res) => {
  let ligacao;
  try {
    const g = await grupoDoUtilizador(req, res);
    if (!g) return;
    ligacao = await db.getConnection();
    await ligacao.beginTransaction();
    await ligacao.query('UPDATE saved_address SET grp_id = NULL WHERE grp_id = ?', [g.grp_id]);
    await ligacao.query('UPDATE address_group SET grp_parent_id = NULL WHERE grp_parent_id = ?', [g.grp_id]);
    await ligacao.query('DELETE FROM address_group WHERE grp_id = ?', [g.grp_id]);
    await ligacao.commit();
    res.json({ mensagem: 'Grupo eliminado. As moradas continuam guardadas.' });
  } catch (err) {
    if (ligacao) await ligacao.rollback().catch(() => {});
    console.error(err);
    res.status(500).json({ erro: 'Erro ao eliminar o grupo.' });
  } finally {
    if (ligacao) ligacao.release();
  }
});

// Usado pelas moradas: confirma que o grupo existe e é do utilizador.
async function grupoValido(grupo, useId) {
  if (grupo === undefined || grupo === null || grupo === '' || grupo === 'null') return { ok: true, id: null };
  const id = Number(grupo);
  if (!Number.isInteger(id) || id <= 0) return { ok: false };
  const [rows] = await db.query('SELECT grp_id, use_id FROM address_group WHERE grp_id = ?', [id]);
  if (!rows[0] || rows[0].use_id !== useId) return { ok: false };
  return { ok: true, id };
}

module.exports = router;
module.exports.grupoValido = grupoValido;

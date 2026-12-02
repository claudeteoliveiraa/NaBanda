// Página pública da morada partilhada: GET /p/:codigo
// Quem recebe o link (família, amigos, visitas, serviços...) vê a morada no browser, sem instalar a app.
// Só funciona enquanto a partilha estiver ativa e dentro do prazo.
const express = require('express');
const db = require('../db');
const { partilhaPorCodigo, estadoPartilha } = require('./moradas');

const router = express.Router();

const esc = (v) => String(v ?? '').replace(/[&<>"']/g, (c) => (
  { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

const NOMES_CATEGORIA = { entrada: 'Entrada', fachada: 'Fachada', referencia: 'Ponto de referência', rua: 'Rua' };

const CSS = `
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;background:#F5F4F7;color:#111111;min-height:100vh}
.topo{background:linear-gradient(135deg,#3A0D16 0%,#8B0E13 45%,#C8102E 100%);color:#fff;padding:28px 22px 70px;border-radius:0 0 32px 32px}
.marca{display:flex;align-items:center;gap:10px;font-weight:800;letter-spacing:.3px;opacity:.95}
.marca span{background:rgba(255,255,255,.18);border:1px solid rgba(255,255,255,.3);border-radius:999px;padding:4px 12px;font-size:12px;font-weight:600}
h1{font-size:30px;line-height:1.1;margin:22px 0 6px}
.sub{opacity:.85;font-size:14px}
.cartao{background:#fff;border-radius:24px;box-shadow:0 10px 30px rgba(20,10,30,.08);margin:-48px 16px 16px;padding:20px}
.cartao+.cartao{margin-top:0}
.rotulo{font-size:12px;text-transform:uppercase;letter-spacing:.8px;color:#8A8794;font-weight:700;margin-bottom:8px}
.ref{font-size:17px;line-height:1.45}
.fotos{display:flex;gap:10px;overflow-x:auto;scroll-snap-type:x mandatory;padding-bottom:4px}
.foto{flex:0 0 78%;scroll-snap-align:start;border-radius:18px;overflow:hidden;position:relative;background:#EDECF1}
.foto img{width:100%;height:220px;object-fit:cover;display:block}
.foto b{position:absolute;left:10px;bottom:10px;background:rgba(0,0,0,.6);color:#fff;font-size:12px;padding:4px 10px;border-radius:999px}
iframe{width:100%;height:220px;border:0;border-radius:18px}
.botoes{display:grid;gap:10px;margin-top:14px}
.bt{display:flex;align-items:center;justify-content:center;gap:8px;text-decoration:none;font-weight:700;border-radius:999px;padding:15px;font-size:16px;border:0;cursor:pointer}
.bt.pri{background:linear-gradient(135deg,#F0303F,#C8102E 60%,#7A0C14);color:#fff;box-shadow:0 8px 20px rgba(200,16,46,.3)}
.bt.sec{background:#EDECF1;color:#111111}
.coord{font-family:ui-monospace,Menlo,monospace;font-size:13px;color:#5A5766;margin-top:8px}
.aviso{display:flex;gap:8px;align-items:center;font-size:13px;color:#5A5766;margin:4px 20px 30px}
.erro{text-align:center;padding:40px 24px}
.erro .ic{font-size:54px;margin-bottom:12px}
.erro h2{font-size:22px;margin-bottom:8px}
.erro p{color:#5A5766;line-height:1.5}`;

function pagina(titulo, corpo) {
  return `<!DOCTYPE html><html lang="pt"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex">
<title>${esc(titulo)} · NaBanda</title><style>${CSS}</style></head><body>${corpo}</body></html>`;
}

function paginaErro(icone, titulo, texto) {
  return pagina(titulo, `
<div class="topo"><div class="marca">NaBanda <span>Morada partilhada</span></div></div>
<div class="cartao erro"><div class="ic">${icone}</div><h2>${esc(titulo)}</h2><p>${esc(texto)}</p></div>`);
}

function quandoExpira(data) {
  if (!data) return 'Link sem prazo — pode ser desativado a qualquer momento pelo dono.';
  const min = Math.max(1, Math.round((new Date(data) - Date.now()) / 60000));
  const t = min < 60 ? `${min} min` : min < 48 * 60 ? `${Math.round(min / 60)} h` : `${Math.round(min / 1440)} dias`;
  return `Este link expira dentro de ${t}. Depois disso a morada deixa de estar visível.`;
}

router.get('/:codigo', async (req, res) => {
  res.set('Cache-Control', 'no-store');
  try {
    const p = await partilhaPorCodigo(String(req.params.codigo || '').trim());
    if (!p) {
      return res.status(404).send(paginaErro('🔍', 'Link não encontrado',
        'Confirma se copiaste o link completo ou pede um novo a quem te enviou a morada.'));
    }
    const estado = estadoPartilha(p);
    if (estado !== 'ativa') {
      return res.status(410).send(paginaErro(estado === 'expirada' ? '⏰' : '🔒',
        estado === 'expirada' ? 'Este link já expirou' : 'Este link foi desativado',
        'Por segurança, as moradas partilhadas no NaBanda só ficam visíveis durante pouco tempo. Pede um novo link a quem te enviou a morada.'));
    }

    const [rows] = await db.query(
      `SELECT m.add_name, m.add_description, m.loc_id, l.loc_latitude, l.loc_longitude, u.use_name
       FROM moradadigital m
       JOIN location l ON m.loc_id = l.loc_id
       JOIN user u ON m.use_id = u.use_id
       WHERE m.add_id = ?`, [p.add_id]);
    const m = rows[0];
    if (!m) return res.status(404).send(paginaErro('🔍', 'Morada não encontrada', 'Esta morada foi eliminada pelo dono.'));

    const [fotos] = await db.query(
      'SELECT pho_file_path, pho_category FROM photograph WHERE loc_id = ? ORDER BY pho_id', [m.loc_id]);

    // Fica registado no histórico de consultas (quem partilhou consegue ver quantas vezes foi aberto)
    await db.query('INSERT INTO consultation_history (use_id, add_id, sha_id) VALUES (?, ?, ?)',
      [p.use_id, p.add_id, p.sha_id]).catch((err) => console.error('Histórico:', err.message));

    const lat = Number(m.loc_latitude), lng = Number(m.loc_longitude);
    const coords = `${lat.toFixed(6)},${lng.toFixed(6)}`;
    const d = 0.004;
    const mapa = `https://www.openstreetmap.org/export/embed.html?bbox=${lng - d},${lat - d},${lng + d},${lat + d}&layer=mapnik&marker=${lat},${lng}`;
    const primeiroNome = String(m.use_name || '').split(' ')[0];

    const htmlFotos = fotos.length ? `
<div class="cartao"><div class="rotulo">Fotografias</div><div class="fotos">
${fotos.map((f) => `<div class="foto"><img src="${esc(f.pho_file_path)}" alt="${esc(NOMES_CATEGORIA[f.pho_category] || 'Foto')}" loading="lazy"><b>${esc(NOMES_CATEGORIA[f.pho_category] || 'Foto')}</b></div>`).join('')}
</div></div>` : '';

    res.send(pagina(m.add_name, `
<div class="topo">
  <div class="marca">NaBanda <span>Morada partilhada</span></div>
  <h1>${esc(m.add_name)}</h1>
  <div class="sub">Enviada por ${esc(primeiroNome)}</div>
</div>
<div class="cartao">
  <div class="rotulo">Como chegar</div>
  <p class="ref">${esc(m.add_description)}</p>
  <div class="botoes">
    <a class="bt pri" href="nabanda://morada/${esc(p.sha_code)}">📱 Abrir na app NaBanda</a>
    <a class="bt sec" href="https://www.google.com/maps/dir/?api=1&destination=${coords}">🧭 Abrir no Google Maps</a>
    <a class="bt sec" href="https://waze.com/ul?ll=${coords}&navigate=yes">🚗 Abrir no Waze</a>
    <button class="bt sec" onclick="navigator.clipboard&&navigator.clipboard.writeText('${coords}').then(()=>{this.textContent='✅ Coordenadas copiadas'})">📋 Copiar coordenadas</button>
  </div>
  <div class="coord">${coords}</div>
</div>
${htmlFotos}
<div class="cartao"><div class="rotulo">Mapa</div><iframe src="${esc(mapa)}" loading="lazy" title="Mapa"></iframe></div>
<p class="aviso">⏳ ${esc(quandoExpira(p.sha_expiration_date))}</p>`));
  } catch (err) {
    console.error(err);
    res.status(500).send(paginaErro('⚠️', 'Algo correu mal', 'Tenta abrir o link outra vez daqui a pouco.'));
  }
});

// Deep link: /abrir/NAB-XXXX abre a app NaBanda (nabanda://morada/NAB-XXXX).
// O WhatsApp e o SMS só deixam clicar em links http(s), por isso partilha-se este link
// e é esta página que abre a app. Não mostra dados da morada (só o código).
router.abrir = (req, res) => {
  const codigo = String(req.params.codigo || '').trim().toUpperCase();
  if (!/^(NAB|NBP)-[A-Z0-9-]{3,40}$/.test(codigo)) {
    return res.status(404).send(paginaErro('🔍', 'Link inválido', 'Confirma se copiaste o link completo.'));
  }
  const deeplink = `nabanda://morada/${codigo}`;
  res.send(pagina('Abrir no NaBanda', `
<div class="topo">
  <div class="marca">NaBanda <span>Morada digital</span></div>
  <h1>Abrir no NaBanda</h1>
  <div class="sub">Código ${esc(codigo)}</div>
</div>
<div class="cartao">
  <p class="ref">Se tiveres a app NaBanda, ela abre sozinha. Se não abrir, carrega no botão.</p>
  <div class="botoes">
    <a class="bt pri" href="${esc(deeplink)}">📱 Abrir na app NaBanda</a>
    <button class="bt sec" onclick="navigator.clipboard&&navigator.clipboard.writeText('${esc(codigo)}').then(()=>{this.textContent='✅ Código copiado'})">📋 Copiar código</button>
  </div>
</div>
<script>setTimeout(function () { location.href = ${JSON.stringify(deeplink)}; }, 300);</script>`));
};

module.exports = router;

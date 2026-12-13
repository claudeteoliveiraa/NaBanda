// Testes da API com uma base de dados simulada em memória (não toca no MySQL).
const test = require('node:test');
const assert = require('node:assert');
const path = require('path');
const fs = require('fs');
const bcrypt = require('bcryptjs');

// ---------- Base de dados falsa ----------
const estado = { users: [], locs: [], moradas: [], fotos: [], codigos: [], sessoes: [], guardadas: [], grupos: [], partilhas: [], consultas: [] };
const norm = (s) => s.replace(/\s+/g, ' ').trim();
const USER_COLS = (u) => u && ({ ...u });

function q(sql, p = []) {
  const s = norm(sql);
  // eliminar conta
  if (s.startsWith('SELECT add_id, loc_id FROM moradadigital WHERE use_id')) return [estado.moradas.filter((m) => m.use_id === p[0]).map((m) => ({ add_id: m.add_id, loc_id: m.loc_id }))];
  if (s.startsWith('SELECT sha_id FROM sharing WHERE use_id')) return [estado.partilhas.filter((x) => x.use_id === p[0] || p[1].includes(x.add_id)).map((x) => ({ sha_id: x.sha_id }))];
  if (s.startsWith('SELECT pho_file_path FROM photograph WHERE use_id')) return [estado.fotos.filter((f) => f.use_id === p[0] || p[1].includes(f.loc_id))];
  if (s.startsWith('DELETE FROM photograph WHERE use_id')) { estado.fotos = estado.fotos.filter((f) => !(f.use_id === p[0] || p[1].includes(f.loc_id))); return [{}]; }
  if (s.startsWith('DELETE FROM moradadigital WHERE use_id')) { estado.moradas = estado.moradas.filter((m) => m.use_id !== p[0]); return [{}]; }
  if (s.startsWith('DELETE FROM location WHERE loc_id IN')) { estado.locs = estado.locs.filter((l) => !p[0].includes(l.loc_id) || estado.moradas.some((m) => m.loc_id === l.loc_id)); return [{}]; }
  if (s.startsWith('UPDATE address_group SET grp_parent_id = NULL WHERE use_id')) return [{}];
  if (s.startsWith('DELETE FROM address_group WHERE use_id')) { estado.grupos = estado.grupos.filter((g) => g.use_id !== p[0]); return [{}]; }
  if (s.startsWith('DELETE FROM user WHERE use_id')) {
    estado.users = estado.users.filter((u) => u.use_id !== p[0]);
    estado.sessoes = estado.sessoes.filter((x) => x.use_id !== p[0]); // ON DELETE CASCADE
    return [{}];
  }
  // user
  if (s.startsWith('INSERT INTO user (')) {
    if (estado.users.some((u) => u.use_email === p[1])) { const e = new Error('dup'); e.code = 'ER_DUP_ENTRY'; throw e; }
    const u = { use_id: estado.users.length + 1, use_name: p[0], use_email: p[1], use_password_hash: p[2], use_verified: 0, use_failed_logins: 0, use_locked: 0 };
    estado.users.push(u); return [{ insertId: u.use_id }];
  }
  if (s.startsWith('SELECT use_id, use_name') && s.includes('WHERE use_email = ?')) return [estado.users.filter((u) => u.use_email === p[0]).map(USER_COLS)];
  if (s.startsWith('SELECT use_id, use_name') && s.includes('WHERE use_id = ?')) return [estado.users.filter((u) => u.use_id === p[0]).map(USER_COLS)];
  if (s.startsWith('UPDATE user SET use_failed_logins = ?, use_locked = ?')) { const u = estado.users.find((x) => x.use_id === p[2]); u.use_failed_logins = p[0]; u.use_locked = p[1]; return [{}]; }
  if (s.startsWith('UPDATE user SET use_failed_logins = 0 WHERE')) { estado.users.find((x) => x.use_id === p[0]).use_failed_logins = 0; return [{}]; }
  if (s.startsWith('UPDATE user SET use_verified = 1 WHERE')) { estado.users.find((x) => x.use_id === p[0]).use_verified = 1; return [{}]; }
  if (s.startsWith('UPDATE user SET use_password_hash = ?')) { const u = estado.users.find((x) => x.use_id === p[1]); Object.assign(u, { use_password_hash: p[0], use_failed_logins: 0, use_locked: 0, use_verified: 1 }); return [{}]; }
  // verification_code
  if (s.startsWith('SELECT vco_created')) return [estado.codigos.filter((c) => c.use_id === p[0] && c.vco_type === p[1]).slice(-1)];
  if (s.startsWith('UPDATE verification_code SET vco_used = 1 WHERE use_id')) { estado.codigos.filter((c) => c.use_id === p[0] && c.vco_type === p[1]).forEach((c) => { c.vco_used = 1; }); return [{}]; }
  if (s.startsWith('INSERT INTO verification_code')) { estado.codigos.push({ vco_id: estado.codigos.length + 1, use_id: p[0], vco_type: p[1], vco_code_hash: p[2], vco_created: p[3], vco_expires: p[4], vco_attempts: 0, vco_used: 0 }); return [{}]; }
  if (s.startsWith('SELECT vco_id')) return [estado.codigos.filter((c) => c.use_id === p[0] && c.vco_type === p[1] && !c.vco_used).slice(-1).map((c) => ({ ...c }))];
  if (s.startsWith('UPDATE verification_code SET vco_attempts')) { estado.codigos.find((c) => c.vco_id === p[0]).vco_attempts += 1; return [{}]; }
  if (s.startsWith('UPDATE verification_code SET vco_used = 1 WHERE vco_id')) { estado.codigos.find((c) => c.vco_id === p[0]).vco_used = 1; return [{}]; }
  // user_session
  if (s.startsWith('INSERT INTO user_session')) { estado.sessoes.push({ ses_id: estado.sessoes.length + 1, use_id: p[0], ses_token_hash: p[1], ses_created: p[2], ses_last_used: p[3], ses_expires: p[4], ses_persistent: p[5], ses_device: p[6], ses_revoked: 0 }); return [{}]; }
  if (s.startsWith('SELECT s.ses_id')) {
    return [estado.sessoes.filter((x) => x.ses_token_hash === p[0] && !x.ses_revoked).map((x) => { const u = estado.users.find((y) => y.use_id === x.use_id); return { ...x, use_id: u.use_id, use_name: u.use_name, use_email: u.use_email, use_locked: u.use_locked }; })];
  }
  if (s.startsWith('UPDATE user_session SET ses_last_used')) { Object.assign(estado.sessoes.find((x) => x.ses_id === p[2]), { ses_last_used: p[0], ses_expires: p[1] }); return [{}]; }
  if (s.startsWith('UPDATE user_session SET ses_revoked = 1 WHERE ses_id')) { estado.sessoes.find((x) => x.ses_id === p[0]).ses_revoked = 1; return [{}]; }
  if (s.startsWith('UPDATE user_session SET ses_revoked = 1 WHERE use_id')) { const l = estado.sessoes.filter((x) => x.use_id === p[0] && !x.ses_revoked); l.forEach((x) => { x.ses_revoked = 1; }); return [{ affectedRows: l.length }]; }
  if (s.startsWith('SELECT ses_id, ses_device')) return [estado.sessoes.filter((x) => x.use_id === p[0] && !x.ses_revoked && x.ses_expires > p[1])];
  // moradas
  if (s.startsWith('INSERT INTO location')) { const id = estado.locs.length + 1; estado.locs.push({ loc_id: id, loc_latitude: p[0], loc_longitude: p[1] }); return [{ insertId: id }]; }
  if (s.startsWith('INSERT INTO moradadigital')) { const id = estado.moradas.length + 1; estado.moradas.push({ add_id: id, use_id: p[0], loc_id: p[1], add_name: p[2], add_description: p[3], add_code: p[4] }); return [{ insertId: id }]; }
  if (s.startsWith('INSERT INTO photograph')) { const id = estado.fotos.length + 1; estado.fotos.push({ pho_id: id, loc_id: p[0], use_id: p[1], pho_file_path: p[2], pho_caption: p[3], pho_category: p[4] }); return [{ insertId: id }]; }
  if (s.startsWith('INSERT INTO saved_address')) {
    const [use_id, add_id, grp_id = null, fav = 0] = p;
    const atual = estado.guardadas.find((g) => g.use_id === use_id && g.add_id === add_id);
    if (atual) { atual.grp_id = grp_id; if (s.includes('sav_favorite = VALUES')) atual.sav_favorite = fav; }
    else estado.guardadas.push({ sav_id: estado.guardadas.length + 1, use_id, add_id, grp_id, sav_favorite: fav });
    return [{}];
  }
  if (s.startsWith('DELETE FROM saved_address WHERE use_id')) { estado.guardadas = estado.guardadas.filter((g) => !(g.use_id === p[0] && g.add_id === p[1])); return [{}]; }
  if (s.startsWith('DELETE FROM saved_address WHERE add_id')) { estado.guardadas = estado.guardadas.filter((g) => g.add_id !== p[0]); return [{}]; }
  if (s.startsWith('SELECT add_id FROM moradadigital WHERE add_code')) return [estado.moradas.filter((m) => m.add_code === p[0]).map((m) => ({ add_id: m.add_id }))];
  // grupos
  if (s.startsWith('SELECT g.grp_id')) {
    return [estado.grupos.filter((g) => g.use_id === p[0]).sort((a, b) => a.grp_order - b.grp_order || a.grp_id - b.grp_id)
      .map((g) => ({ ...g, total: estado.guardadas.filter((x) => x.grp_id === g.grp_id && x.use_id === g.use_id).length }))];
  }
  if (s.startsWith('INSERT INTO address_group')) { const id = estado.grupos.length + 1; estado.grupos.push({ grp_id: id, use_id: p[0], grp_parent_id: p[1], grp_name: p[2], grp_icon: p[3], grp_color: p[4], grp_order: p[5] }); return [{ insertId: id }]; }
  if (s.startsWith('SELECT grp_id, use_id')) return [estado.grupos.filter((g) => g.grp_id === p[0]).map((g) => ({ ...g }))];
  if (s.startsWith('UPDATE address_group SET grp_name')) { Object.assign(estado.grupos.find((g) => g.grp_id === p[4]), { grp_name: p[0], grp_icon: p[1], grp_color: p[2], grp_parent_id: p[3] }); return [{}]; }
  if (s.startsWith('UPDATE saved_address SET grp_id = NULL')) { estado.guardadas.filter((g) => g.grp_id === p[0]).forEach((g) => { g.grp_id = null; }); return [{}]; }
  if (s.startsWith('UPDATE address_group SET grp_parent_id = NULL')) { estado.grupos.filter((g) => g.grp_parent_id === p[0]).forEach((g) => { g.grp_parent_id = null; }); return [{}]; }
  if (s.startsWith('DELETE FROM address_group')) { estado.grupos = estado.grupos.filter((g) => g.grp_id !== p[0]); return [{}]; }
  // partilhas
  if (s.startsWith('SELECT sha_id, add_id')) return [estado.partilhas.filter((x) => x.sha_code === p[0]).map((x) => ({ ...x }))];
  if (s.startsWith('INSERT INTO sharing')) { const id = estado.partilhas.length + 1; estado.partilhas.push({ sha_id: id, add_id: p[0], use_id: p[1], sha_code: p[2], sha_creation_date: p[3], sha_expiration_date: p[4], sha_active: 1 }); return [{ insertId: id }]; }
  if (s.startsWith('SELECT s.sha_id')) return [estado.partilhas.filter((x) => x.add_id === p[0]).reverse().map((x) => ({ ...x, consultas: estado.consultas.filter((c) => c.sha_id === x.sha_id).length }))];
  if (s.startsWith('UPDATE sharing SET sha_active = 0')) { const x = estado.partilhas.find((y) => y.sha_id === p[0] && y.add_id === p[1]); if (x) x.sha_active = 0; return [{ affectedRows: x ? 1 : 0 }]; }
  if (s.startsWith('INSERT INTO consultation_history')) { estado.consultas.push({ use_id: p[0], add_id: p[1], sha_id: p[2] }); return [{}]; }
  if (s.startsWith('SELECT m.add_name')) { const m = estado.moradas.find((x) => x.add_id === p[0]); if (!m) return [[]]; const l = estado.locs.find((x) => x.loc_id === m.loc_id); return [[{ ...m, loc_latitude: String(l.loc_latitude), loc_longitude: String(l.loc_longitude), use_name: estado.users.find((u) => u.use_id === m.use_id).use_name }]]; }
  if (s.startsWith('SELECT pho_file_path, pho_category')) return [estado.fotos.filter((f) => f.loc_id === p[0])];
  if (s.startsWith('SELECT add_id, use_id, loc_id FROM moradadigital')) return [estado.moradas.filter((m) => m.add_id === p[0]).map((m) => ({ add_id: m.add_id, use_id: m.use_id, loc_id: m.loc_id }))];
  if (s.startsWith('UPDATE moradadigital SET add_name')) { Object.assign(estado.moradas.find((m) => m.add_id === p[2]), { add_name: p[0], add_description: p[1] }); return [{}]; }
  if (s.startsWith('UPDATE location SET')) { Object.assign(estado.locs.find((l) => l.loc_id === p[2]), { loc_latitude: p[0], loc_longitude: p[1] }); return [{}]; }
  if (s.startsWith('DELETE FROM moradadigital')) { estado.moradas = estado.moradas.filter((m) => m.add_id !== p[0]); return [{}]; }
  if (s.startsWith('SELECT COUNT(*) AS n FROM moradadigital')) return [[{ n: estado.moradas.filter((m) => m.loc_id === p[0]).length }]];
  if (s.startsWith('SELECT pho_file_path FROM photograph')) return [estado.fotos.filter((f) => f.loc_id === p[0])];
  if (s.startsWith('DELETE FROM photograph')) { estado.fotosApagadas = estado.fotos.filter((f) => f.loc_id === p[0]); estado.fotos = estado.fotos.filter((f) => f.loc_id !== p[0]); return [{}]; }
  if (s.startsWith('DELETE FROM location')) { estado.locs = estado.locs.filter((l) => l.loc_id !== p[0]); return [{}]; }
  if (s.startsWith('DELETE FROM')) return [{}];
  if (s.startsWith('SELECT pho_id')) return [estado.fotos.filter((f) => p[0].includes(f.loc_id))];
  if (s.startsWith('SELECT m.add_id')) {
    const eu = p[0];
    const sav = (m) => estado.guardadas.find((g) => g.use_id === eu && g.add_id === m.add_id);
    const juntar = (m) => { const l = estado.locs.find((x) => x.loc_id === m.loc_id); const u = estado.users.find((x) => x.use_id === m.use_id); const g = sav(m) || {}; return { ...m, loc_latitude: String(l.loc_latitude), loc_longitude: String(l.loc_longitude), use_name: u.use_name, grp_id: g.grp_id ?? null, sav_favorite: g.sav_favorite ?? null, sav_id: g.sav_id ?? null }; };
    if (s.includes('WHERE m.use_id = ? OR s.sav_id IS NOT NULL')) return [estado.moradas.filter((m) => m.use_id === p[1] || sav(m)).reverse().map(juntar)];
    if (s.includes('WHERE m.add_id = ?')) return [estado.moradas.filter((m) => m.add_id === p[1]).map(juntar)];
  }
  throw new Error('SQL não simulado: ' + s);
}
const dbFalsa = {
  query: async (sql, p) => q(sql, p),
  getConnection: async () => ({ query: async (sql, p) => q(sql, p), beginTransaction: async () => {}, commit: async () => {}, rollback: async () => {}, release: () => {} }),
};
require.cache[require.resolve('../db')] = { id: 'db', filename: 'db', loaded: true, exports: dbFalsa };

// ---------- Email falso: guarda o último código enviado ----------
const emails = [];
require.cache[require.resolve('../services/email')] = {
  id: 'email', filename: 'email', loaded: true,
  exports: { enviarCodigo: async (para, nome, codigo, tipo) => { emails.push({ para, codigo, tipo }); }, emailAtivo: false },
};
const ultimoCodigo = (para, tipo) => [...emails].reverse().find((e) => e.para === para && e.tipo === tipo).codigo;
// Permite pedir outro código sem esperar 60 s
const envelhecerCodigos = () => estado.codigos.forEach((c) => { c.vco_created = new Date(Date.now() - 120000); });

const request = require('supertest');
const app = require('../app');
const IMG = path.join(__dirname, 'foto.jpg');
fs.writeFileSync(IMG, Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0x10]));

const EMAIL = 'claudete@teste.com';
let token, tokenOutro;

async function entrarCom2fa(email, password) {
  const r1 = await request(app).post('/api/auth/login').send({ email, password });
  assert.equal(r1.status, 200, JSON.stringify(r1.body));
  assert.equal(r1.body.precisa2fa, true);
  assert.equal(r1.body.token, undefined, 'a palavra-passe sozinha não dá sessão');
  const r2 = await request(app).post('/api/auth/login/2fa').send({ desafio: r1.body.desafio, codigo: ultimoCodigo(email, 'login') });
  assert.equal(r2.status, 200, JSON.stringify(r2.body));
  return r2.body.token;
}

test('registo valida campos e envia código de confirmação', async () => {
  let r = await request(app).post('/api/auth/registar').send({ nome: 'A', email: 'x', password: '1' });
  assert.equal(r.status, 400); assert.ok(r.body.campos.nome && r.body.campos.email && r.body.campos.password);

  r = await request(app).post('/api/auth/registar').send({ nome: 'Claudete', email: 'Claudete@Teste.com', password: 'segredo1' });
  assert.equal(r.status, 201); assert.equal(r.body.precisaVerificacao, true); assert.equal(r.body.token, undefined);
  assert.ok(estado.users[0].use_password_hash.startsWith('$2'), 'password guardada com hash');
  assert.match(ultimoCodigo(EMAIL, 'registo'), /^\d{6}$/);
  assert.equal(r.body.codigoDemo, ultimoCodigo(EMAIL, 'registo'), 'modo demo devolve o código');
  assert.notEqual(estado.codigos[0].vco_code_hash, ultimoCodigo(EMAIL, 'registo'), 'código guardado com hash');

  r = await request(app).post('/api/auth/registar').send({ nome: 'Outra', email: EMAIL, password: 'segredo1' });
  assert.equal(r.status, 409);
});

test('conta por confirmar não entra; código errado conta tentativas; código certo confirma', async () => {
  let r = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'segredo1' });
  assert.equal(r.status, 403); assert.equal(r.body.precisaVerificacao, true);

  r = await request(app).post('/api/auth/verificar-email').send({ email: EMAIL, codigo: '000000' === ultimoCodigo(EMAIL, 'registo') ? '111111' : '000000' });
  assert.equal(r.status, 400); assert.match(r.body.erro, /Restam 2/);

  r = await request(app).post('/api/auth/verificar-email').send({ email: EMAIL, codigo: ultimoCodigo(EMAIL, 'registo') });
  assert.equal(r.status, 200); assert.ok(r.body.token);
  assert.equal(estado.users[0].use_verified, 1);

  r = await request(app).post('/api/auth/verificar-email').send({ email: EMAIL, codigo: ultimoCodigo(EMAIL, 'registo') });
  assert.equal(r.status, 400, 'código não pode ser reutilizado');
});

test('login com 2 fatores', async () => {
  envelhecerCodigos();
  token = await entrarCom2fa(EMAIL, 'segredo1');
  assert.ok(token);

  // desafio inválido / código errado
  let r = await request(app).post('/api/auth/login/2fa').send({ desafio: 'lixo', codigo: '123456' });
  assert.equal(r.status, 401);
  envelhecerCodigos();
  const r1 = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'segredo1' });
  const errado = ultimoCodigo(EMAIL, 'login') === '999999' ? '888888' : '999999';
  for (let i = 0; i < 3; i++) await request(app).post('/api/auth/login/2fa').send({ desafio: r1.body.desafio, codigo: errado });
  r = await request(app).post('/api/auth/login/2fa').send({ desafio: r1.body.desafio, codigo: ultimoCodigo(EMAIL, 'login') });
  assert.equal(r.status, 400, 'ao fim de 3 códigos errados o código deixa de valer');

  // o desafio do 2FA não serve como token de sessão
  r = await request(app).get('/api/moradas').set('Authorization', `Bearer ${r1.body.desafio}`);
  assert.equal(r.status, 401);
});

test('3 palavras-passe erradas bloqueiam a conta', async () => {
  let r = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'errada' });
  assert.equal(r.status, 401); assert.equal(r.body.tentativasRestantes, 2);
  r = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'errada' });
  assert.equal(r.status, 401); assert.equal(r.body.tentativasRestantes, 1);
  r = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'errada' });
  assert.equal(r.status, 423); assert.equal(r.body.bloqueada, true);
  r = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'segredo1' });
  assert.equal(r.status, 423, 'mesmo com a palavra-passe certa continua bloqueada');
});

test('reset de palavra-passe desbloqueia a conta', async () => {
  envelhecerCodigos();
  let r = await request(app).post('/api/auth/recuperar').send({ email: 'naoexiste@x.com' });
  assert.equal(r.status, 200, 'não revela se o email existe');
  r = await request(app).post('/api/auth/recuperar').send({ email: EMAIL });
  assert.equal(r.status, 200);
  r = await request(app).post('/api/auth/recuperar').send({ email: EMAIL });
  assert.equal(r.status, 429, 'não deixa pedir códigos seguidos');

  r = await request(app).post('/api/auth/redefinir').send({ email: EMAIL, codigo: '12', password: '1' });
  assert.equal(r.status, 400); assert.ok(r.body.campos.codigo && r.body.campos.password);
  r = await request(app).post('/api/auth/redefinir').send({ email: EMAIL, codigo: ultimoCodigo(EMAIL, 'reset'), password: 'novapass1' });
  assert.equal(r.status, 200);
  assert.equal(estado.users[0].use_locked, 0);

  envelhecerCodigos();
  r = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'segredo1' });
  assert.equal(r.status, 401, 'palavra-passe antiga deixou de funcionar');
  envelhecerCodigos();
  token = await entrarCom2fa(EMAIL, 'novapass1');
});

test('reenviar código respeita o tempo de espera', async () => {
  envelhecerCodigos();
  const r1 = await request(app).post('/api/auth/login').send({ email: EMAIL, password: 'novapass1' });
  let r = await request(app).post('/api/auth/reenviar-codigo').send({ tipo: 'login', desafio: r1.body.desafio });
  assert.equal(r.status, 429); assert.ok(r.body.esperaSegundos > 0);
  envelhecerCodigos();
  r = await request(app).post('/api/auth/reenviar-codigo').send({ tipo: 'login', desafio: r1.body.desafio });
  assert.equal(r.status, 200);
});

test('utilizador de teste antigo entra depois da migração', async () => {
  estado.users.push({ use_id: 2, use_name: 'Gloria', use_email: 'gloria@x.com', use_password_hash: await bcrypt.hash('nabanda123', 10), use_verified: 1, use_failed_logins: 0, use_locked: 0 });
  tokenOutro = await entrarCom2fa('gloria@x.com', 'nabanda123');
});

test('moradas: token, validação, fotos e autorização', async () => {
  assert.equal((await request(app).get('/api/moradas')).status, 401);
  let r = await request(app).post('/api/moradas').set('Authorization', `Bearer ${token}`)
    .field('nome', '').field('referencias', '').field('latitude', '200').field('longitude', 'abc').field('categorias', '[]');
  assert.equal(r.status, 400);
  assert.deepEqual(Object.keys(r.body.campos).sort(), ['fotos', 'latitude', 'longitude', 'nome', 'referencias']);

  r = await request(app).post('/api/moradas').set('Authorization', `Bearer ${token}`)
    .field('nome', 'Casa').field('referencias', 'portão azul').field('latitude', '-8.83').field('longitude', '13.23')
    .field('use_id', '2').field('categorias', '["entrada","rua"]').attach('fotos', IMG).attach('fotos', IMG);
  assert.equal(r.status, 201, JSON.stringify(r.body));
  assert.equal(r.body.proprietario, 1);
  assert.deepEqual(r.body.fotografias.map((f) => f.categoria), ['entrada', 'rua']);
  assert.equal((await request(app).get(r.body.fotografias[0].url)).status, 200);

  assert.equal((await request(app).get('/api/moradas').set('Authorization', `Bearer ${token}`)).body.length, 1);
  assert.equal((await request(app).get('/api/moradas').set('Authorization', `Bearer ${tokenOutro}`)).body.length, 0);
  r = await request(app).get(`/api/moradas/${r.body.add_code}`).set('Authorization', `Bearer ${tokenOutro}`);
  assert.equal(r.status, 200);
});

test('erros devolvem JSON', async () => {
  let r = await request(app).post('/api/auth/login').set('Content-Type', 'application/json').send('{mau');
  assert.equal(r.status, 400);
  r = await request(app).get('/nao/existe');
  assert.equal(r.status, 404); assert.ok(r.body.erro);
});

test('editar e eliminar: só o dono pode', async () => {
  envelhecerCodigos();
  const dono = await entrarCom2fa(EMAIL, 'novapass1');
  envelhecerCodigos();
  const outro = await entrarCom2fa('gloria@x.com', 'nabanda123');
  let r = await request(app).post('/api/moradas').set('Authorization', `Bearer ${dono}`)
    .field('nome', 'Trabalho').field('referencias', 'prédio branco').field('latitude', '-8.81').field('longitude', '13.23')
    .field('categorias', '["fachada"]').attach('fotos', IMG);
  assert.equal(r.status, 201);
  const id = r.body.add_id;
  const ficheiro = path.join(__dirname, '..', r.body.fotografias[0].url);
  assert.ok(fs.existsSync(ficheiro));

  r = await request(app).put(`/api/moradas/${id}`).set('Authorization', `Bearer ${outro}`).send({ nome: 'Roubada', referencias: 'xxx' });
  assert.equal(r.status, 403);
  r = await request(app).put(`/api/moradas/${id}`).set('Authorization', `Bearer ${dono}`).send({ nome: '', referencias: '' });
  assert.equal(r.status, 400); assert.ok(r.body.campos.nome && r.body.campos.referencias);
  r = await request(app).put(`/api/moradas/${id}`).set('Authorization', `Bearer ${dono}`)
    .send({ nome: 'Escritório', referencias: 'prédio branco, 2.º andar', latitude: -8.82, longitude: 13.24 });
  assert.equal(r.status, 200); assert.equal(r.body.add_name, 'Escritório'); assert.equal(r.body.loc_latitude, '-8.82');
  r = await request(app).put('/api/moradas/9999').set('Authorization', `Bearer ${dono}`).send({ nome: 'Casa', referencias: 'abc' });
  assert.equal(r.status, 404);

  r = await request(app).delete(`/api/moradas/${id}`).set('Authorization', `Bearer ${outro}`);
  assert.equal(r.status, 403);
  r = await request(app).delete(`/api/moradas/${id}`).set('Authorization', `Bearer ${dono}`);
  assert.equal(r.status, 200);
  assert.ok(!estado.moradas.some((m) => m.add_id === id));
  await new Promise((ok) => setTimeout(ok, 50));
  assert.ok(!fs.existsSync(ficheiro), 'a foto foi apagada do disco');
  r = await request(app).delete(`/api/moradas/${id}`).set('Authorization', `Bearer ${dono}`);
  assert.equal(r.status, 404);
});

test.after(() => {
  for (const f of estado.fotos) fs.rmSync(path.join(__dirname, '..', f.pho_file_path), { force: true });
  fs.rmSync(IMG, { force: true });
});

test('sessões guardadas no servidor: eu, listar, sair e sair em todos', async () => {
  envelhecerCodigos();
  const t1 = await entrarCom2fa('gloria@x.com', 'nabanda123');
  envelhecerCodigos();
  const t2 = await entrarCom2fa('gloria@x.com', 'nabanda123');
  assert.notEqual(t1, t2);
  assert.ok(estado.sessoes.every((x) => x.ses_token_hash !== t1), 'na BD fica só o hash do token');

  let r = await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${t1}`);
  assert.equal(r.status, 200); assert.equal(r.body.sessao.persistente, true);
  r = await request(app).get('/api/auth/sessoes').set('Authorization', `Bearer ${t1}`);
  assert.ok(r.body.length >= 2); assert.equal(r.body.filter((x) => x.atual).length, 1);

  r = await request(app).post('/api/auth/sair').set('Authorization', `Bearer ${t1}`);
  assert.equal(r.status, 200);
  assert.equal((await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${t1}`)).status, 401, 'token terminado deixa de valer');
  assert.equal((await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${t2}`)).status, 200);

  r = await request(app).post('/api/auth/sair-todos').set('Authorization', `Bearer ${t2}`);
  assert.ok(r.body.sessoesTerminadas >= 1);
  assert.equal((await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${t2}`)).status, 401);
});

test('sessão sem "manter" é curta e sessão expirada é recusada', async () => {
  envelhecerCodigos();
  const r1 = await request(app).post('/api/auth/login').send({ email: 'gloria@x.com', password: 'nabanda123', manterSessao: false });
  assert.equal(r1.body.codigoDemo, ultimoCodigo('gloria@x.com', 'login'));
  const r2 = await request(app).post('/api/auth/login/2fa').send({ desafio: r1.body.desafio, codigo: r1.body.codigoDemo });
  assert.equal(r2.body.sessao.persistente, false);
  const horas = (new Date(r2.body.sessao.expira) - Date.now()) / 3600000;
  assert.ok(horas > 11 && horas <= 12, `sessão curta de 12 h (${horas})`);

  estado.sessoes[estado.sessoes.length - 1].ses_expires = new Date(Date.now() - 1000);
  assert.equal((await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${r2.body.token}`)).status, 401);
});

test('nova palavra-passe termina as sessões abertas', async () => {
  envelhecerCodigos();
  const t = await entrarCom2fa('gloria@x.com', 'nabanda123');
  envelhecerCodigos();
  await request(app).post('/api/auth/recuperar').send({ email: 'gloria@x.com' });
  const r = await request(app).post('/api/auth/redefinir').send({ email: 'gloria@x.com', codigo: ultimoCodigo('gloria@x.com', 'reset'), password: 'outra123' });
  assert.equal(r.status, 200);
  assert.equal((await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${t}`)).status, 401);
});

test('grupos: iniciais, criar subgrupo, validar e só o dono mexe', async () => {
  envelhecerCodigos();
  const eu = await entrarCom2fa(EMAIL, 'novapass1');
  envelhecerCodigos();
  const outra = await entrarCom2fa('gloria@x.com', 'outra123');

  let r = await request(app).get('/api/grupos').set('Authorization', `Bearer ${eu}`);
  assert.equal(r.status, 200);
  assert.deepEqual(r.body.map((g) => g.nome), ['Casa', 'Família', 'Amigos', 'Trabalho']);
  const familia = r.body.find((g) => g.nome === 'Família');
  assert.equal((await request(app).get('/api/grupos').set('Authorization', `Bearer ${eu}`)).body.length, 4, 'não duplica os iniciais');

  r = await request(app).post('/api/grupos').set('Authorization', `Bearer ${eu}`).send({ nome: 'Avós', icone: 'coracao', cor: 'rosa', pai: familia.id });
  assert.equal(r.status, 201); assert.equal(r.body.pai, familia.id);
  const avos = r.body;

  r = await request(app).post('/api/grupos').set('Authorization', `Bearer ${eu}`).send({ nome: 'família', icone: 'nada', cor: 'x', pai: avos.id });
  assert.equal(r.status, 400);
  assert.ok(r.body.campos.nome && r.body.campos.icone && r.body.campos.cor && r.body.campos.pai, 'nome repetido, ícone/cor inválidos e só 1 nível');

  r = await request(app).put(`/api/grupos/${avos.id}`).set('Authorization', `Bearer ${outra}`).send({ nome: 'Meu' });
  assert.equal(r.status, 403);
  r = await request(app).put(`/api/grupos/${avos.id}`).set('Authorization', `Bearer ${eu}`).send({ nome: 'Avós de Luanda' });
  assert.equal(r.status, 200); assert.equal(r.body.nome, 'Avós de Luanda'); assert.equal(r.body.pai, familia.id);
  r = await request(app).put(`/api/grupos/${familia.id}`).set('Authorization', `Bearer ${eu}`).send({ pai: avos.id });
  assert.equal(r.status, 400, 'um grupo com subgrupos não pode ir para dentro de outro');
});

test('moradas com grupo, guardar morada de outra pessoa e favorita', async () => {
  envelhecerCodigos();
  const eu = await entrarCom2fa(EMAIL, 'novapass1');
  envelhecerCodigos();
  const mae = await entrarCom2fa('gloria@x.com', 'outra123');
  const grupos = (await request(app).get('/api/grupos').set('Authorization', `Bearer ${eu}`)).body;
  const casa = grupos.find((g) => g.nome === 'Casa');
  const familia = grupos.find((g) => g.nome === 'Família');
  const gruposMae = (await request(app).get('/api/grupos').set('Authorization', `Bearer ${mae}`)).body;

  let r = await request(app).post('/api/moradas').set('Authorization', `Bearer ${eu}`)
    .field('nome', 'Casa nova').field('referencias', 'ao lado da farmácia').field('latitude', '38.71').field('longitude', '-9.13')
    .field('grupo', String(gruposMae[0].id)).field('categorias', '["entrada"]').attach('fotos', IMG);
  assert.equal(r.status, 400, 'não pode usar o grupo de outra pessoa'); assert.ok(r.body.campos.grupo);

  r = await request(app).post('/api/moradas').set('Authorization', `Bearer ${eu}`)
    .field('nome', 'Casa nova').field('referencias', 'ao lado da farmácia').field('latitude', '38.71').field('longitude', '-9.13')
    .field('grupo', String(casa.id)).field('categorias', '["entrada"]').attach('fotos', IMG);
  assert.equal(r.status, 201); assert.equal(r.body.grupo, casa.id); assert.equal(r.body.minha, true);

  // a "mãe" cria a morada dela e eu guardo-a no grupo Família
  r = await request(app).post('/api/moradas').set('Authorization', `Bearer ${mae}`)
    .field('nome', 'Casa da mãe').field('referencias', 'portão verde').field('latitude', '38.72').field('longitude', '-9.14')
    .field('categorias', '["fachada"]').attach('fotos', IMG);
  const daMae = r.body;
  r = await request(app).post('/api/moradas/guardar').set('Authorization', `Bearer ${eu}`).send({ codigo: daMae.add_code, grupo: familia.id });
  assert.equal(r.status, 201); assert.equal(r.body.minha, false); assert.equal(r.body.grupo, familia.id);
  r = await request(app).post('/api/moradas/guardar').set('Authorization', `Bearer ${eu}`).send({ codigo: 'NAB-NAOEXISTE' });
  assert.equal(r.status, 404);

  r = await request(app).get('/api/moradas').set('Authorization', `Bearer ${eu}`);
  const daMaeNaMinhaLista = r.body.find((m) => m.add_id === daMae.add_id);
  assert.ok(daMaeNaMinhaLista && daMaeNaMinhaLista.use_name === 'Gloria');
  assert.equal((await request(app).get('/api/grupos').set('Authorization', `Bearer ${eu}`)).body.find((g) => g.id === familia.id).total, 1);

  r = await request(app).patch(`/api/moradas/${daMae.add_id}/guardada`).set('Authorization', `Bearer ${eu}`).send({ favorita: true });
  assert.equal(r.status, 200); assert.equal(r.body.favorita, true); assert.equal(r.body.grupo, familia.id, 'mantém o grupo');
  r = await request(app).put(`/api/moradas/${daMae.add_id}`).set('Authorization', `Bearer ${eu}`).send({ nome: 'Minha!', referencias: 'xxx' });
  assert.equal(r.status, 403, 'guardar não dá direito a editar');

  // apagar o grupo não apaga as moradas
  r = await request(app).delete(`/api/grupos/${familia.id}`).set('Authorization', `Bearer ${eu}`);
  assert.equal(r.status, 200);
  r = await request(app).get('/api/moradas').set('Authorization', `Bearer ${eu}`);
  assert.equal(r.body.find((m) => m.add_id === daMae.add_id).grupo, null);
  assert.ok(!(await request(app).get('/api/grupos').set('Authorization', `Bearer ${eu}`)).body.some((g) => g.pai === familia.id), 'subgrupos sobem a principais');

  r = await request(app).delete(`/api/moradas/${daMae.add_id}/guardada`).set('Authorization', `Bearer ${eu}`);
  assert.equal(r.status, 200);
  assert.ok(!(await request(app).get('/api/moradas').set('Authorization', `Bearer ${eu}`)).body.some((m) => m.add_id === daMae.add_id));
  assert.equal((await request(app).get('/api/moradas').set('Authorization', `Bearer ${mae}`)).body.length, 1, 'a morada da mãe continua a existir');
});

test('partilha temporária: link público, expira, revoga e conta consultas', async () => {
  envelhecerCodigos();
  const eu = await entrarCom2fa(EMAIL, 'novapass1');
  envelhecerCodigos();
  const outra = await entrarCom2fa('gloria@x.com', 'outra123');
  const minha = (await request(app).get('/api/moradas').set('Authorization', `Bearer ${eu}`)).body.find((m) => m.minha);

  let r = await request(app).post(`/api/moradas/${minha.add_id}/partilhas`).set('Authorization', `Bearer ${outra}`).send({ duracao: '24h' });
  assert.equal(r.status, 403, 'só o dono partilha');
  r = await request(app).post(`/api/moradas/${minha.add_id}/partilhas`).set('Authorization', `Bearer ${eu}`).send({ duracao: '1ano' });
  assert.equal(r.status, 400);

  r = await request(app).post(`/api/moradas/${minha.add_id}/partilhas`).set('Authorization', `Bearer ${eu}`).send({ duracao: 'entrega' });
  assert.equal(r.status, 201); assert.equal(r.body.estado, 'ativa');
  assert.match(r.body.codigo, /^NBP-[A-Z2-9]{8}$/);
  assert.match(r.body.link, /\/p\/NBP-/);
  const horas = (new Date(r.body.expira) - Date.now()) / 3600000;
  assert.ok(horas > 2.9 && horas <= 3, 'entrega = 3 h');
  const partilha = r.body;

  // o estafeta abre o link sem conta nenhuma
  r = await request(app).get(`/p/${partilha.codigo}`);
  assert.equal(r.status, 200); assert.match(r.text, new RegExp(minha.add_name)); assert.match(r.text, /google\.com\/maps/);
  // HTML escapado
  assert.ok(!r.text.includes('<script>'));
  // a app também consegue abrir pelo código da partilha
  r = await request(app).get(`/api/moradas/${partilha.codigo}`).set('Authorization', `Bearer ${outra}`);
  assert.equal(r.status, 200); assert.equal(r.body.add_id, minha.add_id);

  r = await request(app).get(`/api/moradas/${minha.add_id}/partilhas`).set('Authorization', `Bearer ${eu}`);
  assert.equal(r.body[0].consultas, 1);

  r = await request(app).post(`/api/moradas/${minha.add_id}/partilhas/${partilha.id}/revogar`).set('Authorization', `Bearer ${eu}`);
  assert.equal(r.status, 200);
  r = await request(app).get(`/p/${partilha.codigo}`);
  assert.equal(r.status, 410); assert.match(r.text, /desativado/);
  assert.equal((await request(app).get(`/api/moradas/${partilha.codigo}`).set('Authorization', `Bearer ${outra}`)).status, 404);

  // link expirado
  r = await request(app).post(`/api/moradas/${minha.add_id}/partilhas`).set('Authorization', `Bearer ${eu}`).send({ duracao: '24h' });
  estado.partilhas.find((x) => x.sha_id === r.body.id).sha_expiration_date = new Date(Date.now() - 1000);
  r = await request(app).get(`/p/${r.body.codigo}`);
  assert.equal(r.status, 410); assert.match(r.text, /expirou/);
  assert.equal((await request(app).get('/p/NBP-INVENTAD')).status, 404);

  r = await request(app).get(`/api/moradas/${minha.add_id}/partilhas`).set('Authorization', `Bearer ${eu}`);
  assert.deepEqual(r.body.map((x) => x.estado), ['expirada', 'revogada']);
});

test('eliminar conta (RGPD): pede a palavra-passe e apaga tudo', async () => {
  const hash = await bcrypt.hash('apagar123', 10);
  const novoId = Math.max(...estado.users.map((u) => u.use_id)) + 1;
  estado.users.push({ use_id: novoId, use_name: 'Apagar', use_email: 'apagar@x.com', use_password_hash: hash, use_verified: 1, use_failed_logins: 0, use_locked: 0 });
  estado.grupos.push({ grp_id: 900, use_id: novoId, grp_parent_id: null, grp_name: 'Casa', grp_icon: 'casa', grp_color: 'vermelho', grp_order: 0 });
  envelhecerCodigos();
  const t = await entrarCom2fa('apagar@x.com', 'apagar123');

  let r = await request(app).delete('/api/auth/conta').set('Authorization', `Bearer ${t}`).send({});
  assert.equal(r.status, 400);
  r = await request(app).delete('/api/auth/conta').set('Authorization', `Bearer ${t}`).send({ password: 'errada' });
  assert.equal(r.status, 403, 'palavra-passe errada não apaga (e não termina a sessão)');
  assert.ok(estado.users.some((u) => u.use_id === novoId));

  r = await request(app).delete('/api/auth/conta').set('Authorization', `Bearer ${t}`).send({ password: 'apagar123' });
  assert.equal(r.status, 200, JSON.stringify(r.body));
  assert.ok(!estado.users.some((u) => u.use_id === novoId), 'utilizador apagado');
  assert.ok(!estado.grupos.some((g) => g.use_id === novoId), 'grupos apagados');
  assert.equal((await request(app).get('/api/auth/eu').set('Authorization', `Bearer ${t}`)).status, 401, 'a sessão deixa de valer');
  r = await request(app).post('/api/auth/login').send({ email: 'apagar@x.com', password: 'apagar123' });
  assert.equal(r.status, 401, 'já não é possível entrar');
});

// Desbloqueia uma conta à mão (útil nas demonstrações):  npm run desbloquear -- email@exemplo.com
const db = require('../db');

const email = String(process.argv[2] || '').trim().toLowerCase();
if (!email) {
  console.log('Uso: npm run desbloquear -- email@exemplo.com');
  process.exit(1);
}

db.query('UPDATE user SET use_locked = 0, use_failed_logins = 0 WHERE use_email = ?', [email])
  .then(([r]) => console.log(r.affectedRows ? `✔ Conta ${email} desbloqueada.` : `✘ Não existe a conta ${email}.`))
  .catch((err) => { console.error('✘ Erro:', err.message); process.exitCode = 1; })
  .finally(() => db.end());

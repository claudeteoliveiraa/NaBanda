const nodemailer = require('nodemailer');
const { EMAIL, CODIGO_VALIDADE_MIN } = require('../config');
const { ErroApi } = require('./erro');

const transporte = EMAIL.user && EMAIL.pass
  ? nodemailer.createTransport({
      host: EMAIL.host,
      port: EMAIL.port,
      secure: EMAIL.port === 465,
      auth: { user: EMAIL.user, pass: EMAIL.pass },
    })
  : null;

const ASSUNTOS = {
  registo: 'Confirma a tua conta NaBanda',
  login: 'Código de acesso NaBanda',
  reset: 'Redefinir a palavra-passe NaBanda',
};
const FRASES = {
  registo: 'Para confirmares o teu registo, usa este código:',
  login: 'Para concluíres o início de sessão, usa este código:',
  reset: 'Para redefinires a palavra-passe, usa este código:',
};

// Envia o código por email. Sem SMTP configurado, mostra-o no Terminal (modo de desenvolvimento).
async function enviarCodigo(para, nome, codigo, tipo) {
  const texto = `Olá ${nome},\n\n${FRASES[tipo]}\n\n    ${codigo}\n\n`
    + `O código é válido durante ${CODIGO_VALIDADE_MIN} minutos. `
    + 'Se não foste tu a pedir, ignora este email.\n\nNaBanda';

  if (!transporte) {
    console.log('\n┌──────────────── EMAIL (modo de desenvolvimento) ────────────────');
    console.log(`│ Para: ${para}`);
    console.log(`│ Assunto: ${ASSUNTOS[tipo]}`);
    console.log(`│ Código: ${codigo}`);
    console.log('└─────────────────────────────────────────────────────────────────\n');
    return;
  }

  try {
    await transporte.sendMail({
      from: EMAIL.remetente || `NaBanda <${EMAIL.user}>`,
      to: para,
      subject: ASSUNTOS[tipo],
      text: texto,
    });
  } catch (err) {
    console.error('Falha ao enviar email:', err.message);
    throw new ErroApi(502, 'Não foi possível enviar o email com o código. Tenta mais tarde.');
  }
}

module.exports = { enviarCodigo, emailAtivo: Boolean(transporte) };

const app = require('./app');
const { PORT, MODO_DEMO_CODIGOS } = require('./config');
const { emailAtivo } = require('./services/email');

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Servidor a correr em http://localhost:${PORT}`);
  const ip = require('./services/url_publico').ipNaRede();
  if (ip) console.log(`📱 Links e QR codes usam http://${ip}:${PORT} (o telemóvel tem de estar na mesma rede Wi-Fi)`);
  console.log(emailAtivo
    ? '✉  Email ativo: os códigos são enviados por email.'
    : '✉  Email NÃO configurado: os códigos aparecem neste Terminal.');
  if (MODO_DEMO_CODIGOS) {
    console.log('⚠  MODO DEMO: a API devolve o código para a app o preencher sozinha.'
      + ' Desliga com MODO_DEMO_CODIGOS=0 (ou configurando o email).');
  }
});

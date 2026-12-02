const os = require('os');
const { URL_PUBLICO, PORT } = require('../config');

// IP do Mac na rede Wi-Fi (ex.: 192.168.1.20) — é o endereço que um telemóvel real consegue abrir.
function ipNaRede() {
  const ips = [];
  for (const lista of Object.values(os.networkInterfaces())) {
    for (const i of lista || []) {
      if (i.family === 'IPv4' && !i.internal) ips.push(i.address);
    }
  }
  return ips.find((ip) => ip.startsWith('192.168.')) || ips.find((ip) => ip.startsWith('172.')) || ips[0] || null;
}

// Endereço a pôr nos links e QR codes.
// O emulador fala com o servidor por 10.0.2.2 (e o simulador por localhost), mas esses endereços
// só existem dentro do computador: num telemóvel real dão ecrã preto. Por isso troca-os pelo IP do Mac.
// Em produção define-se URL_PUBLICO (ex.: https://nabanda.pt) e usa-se esse.
function urlPublico(req) {
  if (URL_PUBLICO) return URL_PUBLICO.replace(/\/$/, '');
  const host = req.get('host') || `localhost:${PORT}`;
  const [nome, porta] = host.split(':');
  if (['localhost', '127.0.0.1', '10.0.2.2'].includes(nome)) {
    const ip = ipNaRede();
    if (ip) return `http://${ip}:${porta || PORT}`;
  }
  return `${req.protocol}://${host}`;
}

module.exports = { urlPublico, ipNaRede };

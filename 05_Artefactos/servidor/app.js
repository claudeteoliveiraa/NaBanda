const express = require('express');
const cors = require('cors');
const path = require('path');
const multer = require('multer');
const { MAX_FOTOS, MAX_TAMANHO_FOTO_MB } = require('./config');

const app = express();

app.use(cors());
app.use(express.json());

// Fotografias enviadas pela app (ex.: http://localhost:3000/uploads/123.jpg)
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

app.get('/', (req, res) => res.send('API NaBanda ativa!'));

app.use('/api/auth', require('./routes/auth'));
app.use('/api/moradas', require('./routes/moradas'));
app.use('/api/grupos', require('./routes/grupos'));

// Página pública da morada partilhada (abre no browser de quem recebe o link, sem app)
app.use('/p', require('./routes/publico'));
// Endereço público para os links/QR (o IP do Mac na rede, para funcionar num telemóvel real)
app.get('/api/config', (req, res) => res.json({ urlPublico: require('./services/url_publico').urlPublico(req) }));
app.get('/abrir/:codigo', require('./routes/publico').abrir); // deep link para a app

// Rota inexistente
app.use((req, res) => res.status(404).json({ erro: 'Rota não encontrada.' }));

// Tratamento central de erros: responde sempre em JSON com { erro }
app.use((err, req, res, next) => {
  if (err instanceof multer.MulterError) {
    const mensagens = {
      LIMIT_FILE_SIZE: `Cada fotografia pode ter no máximo ${MAX_TAMANHO_FOTO_MB} MB.`,
      LIMIT_FILE_COUNT: `Podes enviar no máximo ${MAX_FOTOS} fotografias.`,
      LIMIT_UNEXPECTED_FILE: `Podes enviar no máximo ${MAX_FOTOS} fotografias.`,
    };
    return res.status(400).json({ erro: mensagens[err.code] || 'Erro no envio das fotografias.' });
  }
  if (err.code === 'TIPO_INVALIDO') return res.status(400).json({ erro: err.message });
  if (err.type === 'entity.parse.failed') return res.status(400).json({ erro: 'Pedido com JSON inválido.' });

  console.error(err);
  res.status(500).json({ erro: 'Erro interno do servidor.' });
});

module.exports = app;

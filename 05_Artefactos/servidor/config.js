// Configuração central do servidor NaBanda.
// Em produção, o segredo e as credenciais devem vir de variáveis de ambiente.
module.exports = {
  PORT: process.env.PORT || 3000,
  JWT_SECRET: process.env.JWT_SECRET || 'nabanda-segredo-apenas-para-desenvolvimento',

  // Sessões guardadas no servidor (tabela user_session).
  // A validade renova-se sempre que a app faz um pedido.
  SESSAO_PERSISTENTE_DIAS: 30, // "Manter sessão iniciada"
  SESSAO_CURTA_HORAS: 12,      // sem "Manter sessão iniciada"

  // Segurança do login
  MAX_TENTATIVAS_LOGIN: 3,   // ao fim de 3 palavras-passe erradas a conta fica bloqueada
  CODIGO_VALIDADE_MIN: 10,   // os códigos enviados por email valem 10 minutos
  CODIGO_MAX_TENTATIVAS: 3,  // cada código só pode ser tentado 3 vezes
  CODIGO_ESPERA_REENVIO_S: 60, // tempo mínimo entre dois códigos do mesmo tipo

  // Email (SMTP). Sem SMTP_USER/SMTP_PASS, os códigos aparecem no Terminal do servidor.
  EMAIL: {
    host: process.env.SMTP_HOST || 'smtp.gmail.com',
    port: Number(process.env.SMTP_PORT || 465),
    user: process.env.SMTP_USER || '',
    pass: process.env.SMTP_PASS || '',
    remetente: process.env.SMTP_FROM || '',
  },

  // Modo demo: enquanto não houver email configurado (e fora de produção), o servidor
  // devolve também o código na resposta para a app o preencher sozinha.
  // Desligar com MODO_DEMO_CODIGOS=0.
  MODO_DEMO_CODIGOS: !process.env.SMTP_USER
    && process.env.NODE_ENV !== 'production'
    && process.env.MODO_DEMO_CODIGOS !== '0',

  // Categorias aceites para as fotografias de uma morada
  CATEGORIAS_FOTO: ['entrada', 'fachada', 'referencia', 'rua'],
  MAX_FOTOS: 6,
  MAX_TAMANHO_FOTO_MB: 5,

  // Grupos de moradas: ícones e cores que a app sabe desenhar
  ICONES_GRUPO: ['casa', 'familia', 'amigos', 'trabalho', 'estrela', 'coracao', 'escola', 'saude', 'loja', 'outros'],
  CORES_GRUPO: ['vermelho', 'dourado', 'preto', 'azul', 'verde', 'roxo', 'laranja', 'rosa'],
  GRUPOS_INICIAIS: [
    { nome: 'Casa', icone: 'casa', cor: 'vermelho' },
    { nome: 'Família', icone: 'familia', cor: 'dourado' },
    { nome: 'Amigos', icone: 'amigos', cor: 'azul' },
    { nome: 'Trabalho', icone: 'trabalho', cor: 'preto' },
  ],
  MAX_GRUPOS: 30,

  // Partilhas temporárias: quanto tempo o link fica válido
  DURACOES_PARTILHA: {
    entrega: 3 * 3600 * 1000, // "3 horas" (uma visita rápida)
    '24h': 24 * 3600 * 1000,
    '7d': 7 * 24 * 3600 * 1000,
    sempre: null,
  },
  // Endereço público do servidor para os links (opcional). Sem isto usa o endereço do pedido.
  URL_PUBLICO: process.env.URL_PUBLICO || '',
};

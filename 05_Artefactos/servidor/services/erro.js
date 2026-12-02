// Erro com código HTTP e dados extra, para responder sempre { erro, ... }.
class ErroApi extends Error {
  constructor(status, mensagem, extra = {}) {
    super(mensagem);
    this.status = status;
    this.extra = extra;
  }
}
module.exports = { ErroApi };

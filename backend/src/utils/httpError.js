// Erro com código HTTP. O middleware de erros converte-o em resposta JSON.
class HttpError extends Error {
  constructor(status, message, detalhes) {
    super(message);
    this.status = status;
    this.detalhes = detalhes;
  }
}
module.exports = HttpError;

// Pequeno construtor de validações encadeáveis (sem bibliotecas externas,
// para ser fácil de explicar). Cada método valida um campo e guarda o valor limpo.
class Validator {
  constructor(body) {
    this.body = body && typeof body === 'object' && !Array.isArray(body) ? body : {};
    this.errors = [];
    this.value = {};
  }

  _fail(campo, mensagem) {
    this.errors.push({ campo, mensagem });
  }

  _vazio(v) {
    return v === undefined || v === null || (typeof v === 'string' && v.trim() === '');
  }

  // Devolve true se o campo está vazio (e trata de required/opcional).
  _tratarVazio(campo, required, label) {
    const v = this.body[campo];
    if (!this._vazio(v)) return false;
    if (required) this._fail(campo, `${label} é obrigatório.`);
    else this.value[campo] = null;
    return true;
  }

  text(campo, { label = campo, min = 1, max = 255, required = true } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const v = this.body[campo];
    if (typeof v !== 'string') this._fail(campo, `${label} tem de ser texto.`);
    else if (v.trim().length < min) this._fail(campo, `${label} deve ter pelo menos ${min} caracteres.`);
    else if (v.trim().length > max) this._fail(campo, `${label} deve ter no máximo ${max} caracteres.`);
    else this.value[campo] = v.trim();
    return this;
  }

  email(campo, { label = 'O email', required = true } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const v = this.body[campo];
    if (typeof v !== 'string' || v.trim().length > 150 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v.trim())) {
      this._fail(campo, `${label} não é válido.`);
    } else this.value[campo] = v.trim().toLowerCase();
    return this;
  }

  password(campo, { label = 'A palavra-passe' } = {}) {
    const v = this.body[campo];
    if (this._vazio(v)) this._fail(campo, `${label} é obrigatória.`);
    else if (typeof v !== 'string' || v.length < 8) this._fail(campo, `${label} deve ter pelo menos 8 caracteres.`);
    else if (v.length > 72) this._fail(campo, `${label} deve ter no máximo 72 caracteres.`);
    else if (!/[A-Za-z]/.test(v) || !/\d/.test(v)) this._fail(campo, `${label} deve conter letras e números.`);
    else this.value[campo] = v;
    return this;
  }

  number(campo, { label = campo, min, max, integer = false, required = true } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const v = this.body[campo];
    const n = typeof v === 'number' ? v : Number(v);
    if (typeof v === 'boolean' || !Number.isFinite(n)) this._fail(campo, `${label} tem de ser um número.`);
    else if (integer && !Number.isInteger(n)) this._fail(campo, `${label} tem de ser um número inteiro.`);
    else if (min !== undefined && n < min) this._fail(campo, `${label} deve ser no mínimo ${min}.`);
    else if (max !== undefined && n > max) this._fail(campo, `${label} deve ser no máximo ${max}.`);
    else this.value[campo] = n;
    return this;
  }

  oneOf(campo, lista, { label = campo, required = true } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const v = this.body[campo];
    if (!lista.includes(v)) this._fail(campo, `${label} deve ser um de: ${lista.join(', ')}.`);
    else this.value[campo] = v;
    return this;
  }

  url(campo, { label = campo, required = false } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const v = this.body[campo];
    let ok = typeof v === 'string' && v.trim().length <= 500;
    if (ok) {
      try {
        ok = ['http:', 'https:'].includes(new URL(v.trim()).protocol);
      } catch {
        ok = false;
      }
    }
    if (!ok) this._fail(campo, `${label} deve ser um URL http(s) válido.`);
    else this.value[campo] = v.trim();
    return this;
  }

  // Aceita "2026-12-01T09:30" ou "2026-12-01 09:30:00"; guarda "YYYY-MM-DD HH:MM:SS".
  dateTime(campo, { label = campo, required = true } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const m = /^(\d{4}-\d{2}-\d{2})[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?$/.exec(String(this.body[campo]).trim());
    if (!m || !dataValida(m[1]) || Number(m[2]) > 23 || Number(m[3]) > 59) {
      this._fail(campo, `${label} deve estar no formato AAAA-MM-DDTHH:MM.`);
    } else this.value[campo] = `${m[1]} ${m[2]}:${m[3]}:${m[4] || '00'}`;
    return this;
  }

  date(campo, { label = campo, required = true } = {}) {
    if (this._tratarVazio(campo, required, label)) return this;
    const v = String(this.body[campo]).trim();
    if (!dataValida(v)) this._fail(campo, `${label} deve estar no formato AAAA-MM-DD.`);
    else this.value[campo] = v;
    return this;
  }

  result() {
    return { errors: this.errors, value: this.value };
  }
}

// Verifica que "AAAA-MM-DD" existe mesmo no calendário (rejeita 2026-02-31).
function dataValida(s) {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (!m) return false;
  const [a, me, d] = [Number(m[1]), Number(m[2]), Number(m[3])];
  const dt = new Date(Date.UTC(a, me - 1, d));
  return dt.getUTCFullYear() === a && dt.getUTCMonth() === me - 1 && dt.getUTCDate() === d;
}

module.exports = { Validator, dataValida };

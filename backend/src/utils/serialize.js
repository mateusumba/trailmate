// Converte linhas SQL no JSON que a API devolve.
// Datas/horas: "2026-12-01 09:30:00" -> "2026-12-01T09:30:00" (hora local, sem fuso).
const iso = (s) => (s ? String(s).replace(' ', 'T') : null);

const user = (u) => ({ id: u.id, nome: u.nome, email: u.email, criado_em: iso(u.criado_em) });

const route = (r) => ({
  id: r.id,
  user_id: r.user_id,
  nome: r.nome,
  descricao: r.descricao,
  localizacao: r.localizacao,
  distancia_km: r.distancia_km,
  duracao_min: r.duracao_min,
  dificuldade: r.dificuldade,
  tipo: r.tipo,
  imagem_url: r.imagem_url,
  autor_nome: r.autor_nome,
  is_favorito: !!r.is_favorito,
  is_dono: !!r.is_dono,
  criado_em: iso(r.criado_em),
});

module.exports = { iso, user, route };

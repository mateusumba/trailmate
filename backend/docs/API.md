# TrailMate – Documentação da API REST

Base URL (emulador Android): `http://10.0.2.2:3000/api` · (PC/Postman): `http://localhost:3000/api`
Formato: JSON (`Content-Type: application/json`). Datas/horas **locais, sem fuso**: `AAAA-MM-DDTHH:MM:SS`; datas: `AAAA-MM-DD`.

**Autenticação:** todas as rotas, exceto `/auth/*` e `/health`, exigem o cabeçalho `Authorization: Bearer <token>`.
**Erros:** sempre `{ "erro": "mensagem", "detalhes": [{ "campo": "...", "mensagem": "..." }] }` (`detalhes` só em validação).

| Código | Significado |
|---|---|
| 200 / 201 / 204 | Sucesso / criado / sucesso sem corpo (eliminações) |
| 400 | Dados inválidos (validação no servidor) |
| 401 | Sem token, token inválido/expirado ou credenciais erradas |
| 403 | Autenticado, mas o recurso pertence a outro utilizador |
| 404 | Recurso inexistente |
| 409 | Conflito (email repetido, percurso em uso) |
| 429 | Demasiadas tentativas de login/registo |

Valores permitidos — `tipo`: `caminhada | bicicleta | trail | passeio` · `dificuldade`: `facil | moderada | dificil` · `estado`: `planeada | concluida | cancelada`.

## Autenticação e utilizador
| Método | Endpoint | Corpo | Resposta |
|---|---|---|---|
| POST | `/auth/register` | `nome, email, password, confirmar_password?` | 201 `{ token, user }` |
| POST | `/auth/login` | `email, password` | 200 `{ token, user }` |
| GET | `/users/me` | – | 200 utilizador |
| PUT | `/users/me` | `nome, email` | 200 utilizador |
| PUT | `/users/me/password` | `password_atual, password_nova` | 200 `{ mensagem }` |

Password: 8–72 caracteres, com letras e números.

## Percursos (CRUD)
| Método | Endpoint | Notas |
|---|---|---|
| GET | `/routes?q=&tipo=&dificuldade=` | `q` pesquisa por nome/localização. Devolve `is_favorito` e `is_dono` |
| GET | `/routes/:id` | 404 se não existir |
| POST | `/routes` | 201. Campos abaixo |
| PUT | `/routes/:id` | Só o autor (403 caso contrário). Substitui todos os campos |
| DELETE | `/routes/:id` | Só o autor. 409 se tiver aventuras/atividades associadas. 204 |

Campos: `nome` (3–120), `descricao` (10–2000), `localizacao`, `distancia_km` (>0), `duracao_min` (inteiro ≥1), `dificuldade`, `tipo`, `imagem_url` (opcional, http/https).

## Favoritos
| Método | Endpoint | Notas |
|---|---|---|
| GET | `/favorites` | Percursos favoritos do utilizador autenticado |
| POST | `/favorites/:routeId` | 201 (novo) ou 200 (já era favorito). 404 se o percurso não existir |
| DELETE | `/favorites/:routeId` | 204 |

## Aventuras (CRUD)
| Método | Endpoint | Notas |
|---|---|---|
| GET | `/adventures?estado=&de=&ate=` | Agenda do utilizador, por data crescente. `de/ate` = `AAAA-MM-DD` |
| GET | `/adventures/:id` | 403 se for de outro utilizador |
| POST | `/adventures` | 201 |
| PUT | `/adventures/:id` | Substitui os dados **e a lista de participantes** |
| PATCH | `/adventures/:id/estado` | `{ "estado": "cancelada" }` |
| DELETE | `/adventures/:id` | 204 (as atividades ligadas mantêm-se, sem a ligação) |

Corpo: `route_id`, `data_hora`, `notas?`, `estado?`, `participantes?: [{ nome, email? }]` (máx. 20).
Resposta: `{ id, route_id, data_hora, notas, estado, percurso: {...}, participantes: [{ id, nome, email }] }`.

## Atividades / histórico
| Método | Endpoint | Notas |
|---|---|---|
| GET | `/activities?tipo=&de=&ate=` | Mais recentes primeiro |
| GET | `/activities/stats` | `{ total_atividades, distancia_total_km, tempo_total_min, por_tipo[], por_mes[] }` |
| GET | `/activities/:id` | 403 se for de outro utilizador |
| POST | `/activities` | 201. `route_id` **ou** `adventure_id`; `data`, `distancia_km`, `duracao_min`, `observacoes?`. Com `adventure_id`, a aventura passa a `concluida` |
| DELETE | `/activities/:id` | 204 |

## Outros
| Método | Endpoint | Resposta |
|---|---|---|
| GET | `/dashboard` | `{ utilizador, resumo, proximas_aventuras[], percursos_recomendados[] }` |
| GET | `/health` | `{ "estado": "ok" }` |

## Exemplo rápido (curl)
```bash
curl -X POST http://localhost:3000/api/auth/login -H "Content-Type: application/json" \
     -d '{"email":"demo@trailmate.pt","password":"Trail1234"}'
curl http://localhost:3000/api/routes?tipo=trail -H "Authorization: Bearer <token>"
```

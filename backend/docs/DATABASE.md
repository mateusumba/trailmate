# Modelo de dados

```mermaid
erDiagram
  users ||--o{ routes : "cria"
  users ||--o{ favorites : "guarda"
  routes ||--o{ favorites : "é guardado"
  users ||--o{ adventures : "planeia"
  routes ||--o{ adventures : "usado em"
  adventures ||--o{ adventure_participants : "tem"
  users ||--o{ activities : "regista"
  routes ||--o{ activities : "percorrido em"
  adventures |o--o{ activities : "origina (opcional)"
```

| Relação | Tipo | Comportamento ao eliminar |
|---|---|---|
| users → routes / adventures / activities / favorites | 1:N | CASCADE |
| routes ↔ users (favorites) | N:M | CASCADE (apagar o percurso remove o favorito) |
| adventures → adventure_participants | 1:N | CASCADE |
| routes → adventures / activities | 1:N | **RESTRICT** (percurso em uso não se apaga → API devolve 409) |
| adventures → activities | 1:N (opcional) | SET NULL (a atividade mantém-se) |

Script completo: `database/schema.sql`. Dados de demonstração: `database/seed.sql`.

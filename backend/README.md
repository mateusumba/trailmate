# TrailMate – Backend (API REST)

Node.js + Express + MySQL. Autenticação JWT, palavras-passe com hash (bcrypt), validação no servidor.

## Requisitos
- Node.js 18 ou superior
- MySQL 8 (ou MariaDB 10.5+), a correr localmente

## Instalação e arranque
```bash
cd backend
npm install
cp .env.example .env        # (Windows: copy .env.example .env) e editar os valores
```
1. Cria um utilizador MySQL com permissões (exemplo, como administrador):
   ```sql
   CREATE USER 'trailmate'@'localhost' IDENTIFIED BY 'a_tua_password';
   GRANT ALL PRIVILEGES ON trailmate.* TO 'trailmate'@'localhost';
   GRANT ALL PRIVILEGES ON trailmate_test.* TO 'trailmate'@'localhost';  -- só para os testes
   ```
2. Põe as mesmas credenciais no `.env` (`DB_USER`, `DB_PASSWORD`) e um `JWT_SECRET` próprio.
3. Cria a base de dados, as tabelas e os dados de demonstração (**apaga e recria as tabelas**):
   ```bash
   npm run db:setup
   ```
   Alternativa manual: `CREATE DATABASE trailmate;` e executar `database/schema.sql` e `database/seed.sql`.
4. Arrancar o servidor:
   ```bash
   npm start          # ou: npm run dev (reinicia ao guardar ficheiros)
   ```
   A API fica em `http://localhost:3000/api` (teste: `/api/health`). No emulador Android é `http://10.0.2.2:3000/api`.

## Credenciais de demonstração
| Email | Palavra-passe |
|---|---|
| `demo@trailmate.pt` | `Trail1234` |
| `ana@trailmate.pt` | `Trail1234` |

## Testes
```bash
npm test
```
Corre 24 testes de integração (pedidos HTTP reais + MySQL) sobre a base `trailmate_test`, criada e preenchida automaticamente. Não toca nos dados da base `trailmate`.

## Documentação
- Endpoints: [`docs/API.md`](docs/API.md)
- Modelo de dados: [`docs/DATABASE.md`](docs/DATABASE.md)

## Estrutura (arquitetura em camadas)
```
backend/
├── app.js / server.js        # configuração do Express / arranque
├── database/                 # schema.sql e seed.sql
├── docs/                     # API.md, DATABASE.md
├── test/api.test.js          # testes de integração
└── src/
    ├── config/               # variáveis de ambiente e pool MySQL
    ├── routes/               # mapa URL -> controller (+ middlewares)
    ├── middleware/           # auth (JWT), validate, tratamento de erros
    ├── validators/           # regras de validação do corpo dos pedidos
    ├── controllers/          # lógica de cada pedido (regras e autorização)
    ├── models/               # queries SQL (acesso à BD)
    └── utils/                # constantes, serialização, erros HTTP
```
Fluxo de um pedido: `routes` → `auth` (JWT) → `validate` → `controller` → `model` (SQL) → resposta JSON.

## Segurança
- Palavras-passe guardadas só como hash bcrypt (`bcryptjs`, custo 10).
- JWT assinado com `JWT_SECRET` (do `.env`, nunca no código); expira em `JWT_EXPIRES_IN`.
- Queries parametrizadas (contra SQL injection); `helmet`; limite de tentativas em login/registo.
- Autorização por utilizador: aventuras, atividades e favoritos só são acessíveis ao dono (403 caso contrário); percursos só são editáveis/eliminados pelo autor.
- `.env` está no `.gitignore`; só `.env.example` (sem segredos) vai para o repositório.

## Recursos de terceiros / ferramentas de apoio
Bibliotecas npm: express, mysql2, jsonwebtoken, bcryptjs, dotenv, cors, helmet, express-rate-limit. Imagens de demonstração: URLs do Unsplash. Código desenvolvido com apoio de uma ferramenta de IA (Claude), revisto e compreendido pelo autor.

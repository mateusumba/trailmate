# TrailMate

**Aplicação de descoberta de percursos, planeamento de aventuras e registo de atividades.**

O TrailMate é uma aplicação desenvolvida em Flutter, com backend em Node.js e base de dados MariaDB, que permite aos utilizadores explorar percursos, guardar favoritos, planear aventuras e acompanhar as suas atividades.

## Funcionalidades

### 1. Autenticação
- Registo de utilizadores.
- Início e encerramento de sessão.
- Manutenção da sessão do utilizador.

### 2. Percursos
- Exploração e pesquisa de percursos.
- Consulta dos detalhes dos percursos.
- Filtragem por tipo e dificuldade.

### 3. Favoritos
- Adicionar percursos aos favoritos.
- Remover percursos dos favoritos.
- Consultar a lista de favoritos.

### 4. Aventuras
- Criar e planear aventuras.
- Associar percursos às aventuras.
- Editar e consultar aventuras.
- Gerir participantes e observações.
- Atualizar o estado das aventuras.

### 5. Atividades
- Registar atividades realizadas.
- Associar atividades a percursos ou aventuras.
- Consultar o histórico de atividades.
- Filtrar atividades por tipo e período.
- Consultar detalhes e eliminar atividades.

### 6. Estatísticas
- Número total de atividades.
- Distância total percorrida.
- Tempo total de atividade.
- Estatísticas por tipo de percurso.
- Evolução mensal das atividades.

## Tecnologias utilizadas

| Tecnologia | Utilização |
|---|---|
| Flutter | Desenvolvimento da aplicação |
| Dart | Linguagem da aplicação |
| Node.js | Ambiente de execução do backend |
| Express.js | Desenvolvimento da API REST |
| MariaDB | Sistema de gestão de base de dados |
| Git e GitHub | Controlo de versões |

## Estrutura do projeto

```text
trailmate/
│
├── backend/
│   ├── src/
│   ├── package.json
│   └── ...
│
├── lib/
│   ├── controllers/
│   ├── models/
│   ├── services/
│   ├── views/
│   └── main.dart
│
├── test/
│
├── README.md
└── pubspec.yaml
```

## Requisitos

Antes de executar o projeto, é necessário ter instalado:

- Flutter SDK
- Dart SDK
- Node.js e npm
- MariaDB
- Microsoft Edge ou outro navegador compatível com Flutter Web

## Instalação e execução

### 1. Clonar o repositório

```bash
git clone https://github.com/mateusumba/trailmate.git
cd trailmate
```

### 2. Configurar o backend

```bash
cd backend
npm install
```

Configurar as credenciais e os parâmetros da base de dados no ficheiro `.env`, de acordo com a configuração do backend.

Preparar a base de dados:

```bash
npm run db:setup
```

Iniciar o servidor:

```bash
npm start
```

### 3. Executar a aplicação Flutter

Num segundo terminal, voltar à pasta principal do projeto:

```bash
flutter pub get
flutter run -d edge --web-port 5000
```

## Testes

Para executar os testes automatizados da aplicação:

```bash
flutter test
```

Para analisar o código:

```bash
flutter analyze
```

Na validação da Fase 6 foram aprovados **154 testes automatizados**.

## Estado do projeto

O projeto encontra-se desenvolvido até à **Fase 6**, incluindo autenticação, percursos, favoritos, aventuras, registo de atividades e estatísticas.

## Segurança

- Não partilhar credenciais da base de dados.
- Não incluir ficheiros `.env` no repositório.
- Utilizar variáveis de ambiente para configurações sensíveis.

## Repositório

[GitHub – TrailMate](https://github.com/mateusumba/trailmate)

Obrigado pelo tempo.
-- TrailMate – esquema da base de dados (MySQL 8 / MariaDB 10.5+)
-- Executar com a base de dados já selecionada (ou usar: npm run db:setup).
-- ATENÇÃO: apaga as tabelas existentes e recria-as.

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS activities, adventure_participants, adventures, favorites, routes, users;
SET FOREIGN_KEY_CHECKS = 1;

-- Utilizadores (a palavra-passe nunca é guardada em texto: só o hash bcrypt)
CREATE TABLE users (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome          VARCHAR(100) NOT NULL,
  email         VARCHAR(150) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  criado_em     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Percursos (criados por um utilizador; visíveis a todos, editáveis só pelo autor)
CREATE TABLE routes (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id      INT UNSIGNED NOT NULL,
  nome         VARCHAR(120) NOT NULL,
  descricao    TEXT NOT NULL,
  localizacao  VARCHAR(150) NOT NULL,
  distancia_km DECIMAL(7,2) NOT NULL CHECK (distancia_km > 0),
  duracao_min  INT UNSIGNED NOT NULL CHECK (duracao_min > 0),
  dificuldade  ENUM('facil','moderada','dificil') NOT NULL,
  tipo         ENUM('caminhada','bicicleta','trail','passeio') NOT NULL,
  imagem_url   VARCHAR(500) NULL,
  criado_em    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_routes_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_routes_tipo (tipo),
  INDEX idx_routes_dificuldade (dificuldade)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Favoritos: relação N:M entre utilizadores e percursos
CREATE TABLE favorites (
  user_id   INT UNSIGNED NOT NULL,
  route_id  INT UNSIGNED NOT NULL,
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, route_id),
  CONSTRAINT fk_fav_user  FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
  CONSTRAINT fk_fav_route FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Aventuras planeadas (um utilizador agenda um percurso para uma data/hora)
-- route_id RESTRICT: um percurso usado por aventuras/atividades não pode ser apagado.
CREATE TABLE adventures (
  id        INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id   INT UNSIGNED NOT NULL,
  route_id  INT UNSIGNED NOT NULL,
  data_hora DATETIME NOT NULL,
  notas     TEXT NULL,
  estado    ENUM('planeada','concluida','cancelada') NOT NULL DEFAULT 'planeada',
  criado_em DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_adv_user  FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE,
  CONSTRAINT fk_adv_route FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE RESTRICT,
  INDEX idx_adv_user_data (user_id, data_hora)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Participantes de cada aventura (nome + email introduzidos pelo utilizador)
CREATE TABLE adventure_participants (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  adventure_id INT UNSIGNED NOT NULL,
  nome         VARCHAR(100) NOT NULL,
  email        VARCHAR(150) NULL,
  CONSTRAINT fk_part_adv FOREIGN KEY (adventure_id) REFERENCES adventures(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Registo de atividades concluídas (alimenta histórico e estatísticas)
CREATE TABLE activities (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id      INT UNSIGNED NOT NULL,
  route_id     INT UNSIGNED NOT NULL,
  adventure_id INT UNSIGNED NULL,
  data         DATE NOT NULL,
  distancia_km DECIMAL(7,2) NOT NULL CHECK (distancia_km > 0),
  duracao_min  INT UNSIGNED NOT NULL CHECK (duracao_min > 0),
  observacoes  TEXT NULL,
  criado_em    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_act_user  FOREIGN KEY (user_id)      REFERENCES users(id)      ON DELETE CASCADE,
  CONSTRAINT fk_act_route FOREIGN KEY (route_id)     REFERENCES routes(id)     ON DELETE RESTRICT,
  CONSTRAINT fk_act_adv   FOREIGN KEY (adventure_id) REFERENCES adventures(id) ON DELETE SET NULL,
  INDEX idx_act_user_data (user_id, data)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

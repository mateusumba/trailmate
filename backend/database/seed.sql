-- TrailMate – dados de demonstração.
-- Utilizadores: demo@trailmate.pt e ana@trailmate.pt, ambos com a palavra-passe  Trail1234
-- Distâncias/durações dos percursos são aproximadas (dados de demonstração).
SET NAMES utf8mb4;

INSERT INTO users (id, nome, email, password_hash) VALUES
  (1, 'Utilizador Demo', 'demo@trailmate.pt', '$2b$10$ua/UlbKVScJjADnOiNxJ0u97RJ7DmxOszs9LXOEMUE7GJNlEZ6b9W'),
  (2, 'Ana Ferreira',    'ana@trailmate.pt',  '$2b$10$ua/UlbKVScJjADnOiNxJ0u97RJ7DmxOszs9LXOEMUE7GJNlEZ6b9W');

-- Imagens: URLs externas por tipo de atividade. A app Flutter mostra um
-- substituto por tipo se alguma imagem não carregar (imagem_url também pode ser NULL).
INSERT INTO routes (id, user_id, nome, descricao, localizacao, distancia_km, duracao_min, dificuldade, tipo, imagem_url) VALUES
 (1, 1, 'Passadiços do Paiva', 'Percurso em passadiços de madeira ao longo do rio Paiva, com vistas sobre o desfiladeiro e a Garganta do Paiva. Ideal para um dia de natureza.', 'Arouca', 8.70, 180, 'moderada', 'caminhada', 'https://images.unsplash.com/photo-1551632811-561732d1e306?auto=format&fit=crop&w=900&q=70'),
 (2, 2, 'Ecopista do Dão', 'Antigo canal ferroviário convertido em ciclovia, praticamente plano e sombreado, a atravessar vinhas e pinhais.', 'Viseu – Santa Comba Dão', 49.00, 240, 'facil', 'bicicleta', 'https://images.unsplash.com/photo-1541625602330-2277a4c46182?auto=format&fit=crop&w=900&q=70'),
 (3, 1, 'Trilho dos Pescadores: Porto Covo – Milfontes', 'Etapa de falésias e praias selvagens da Costa Vicentina, sobre areia e trilhos de pescadores. Leva água e proteção solar.', 'Costa Vicentina', 20.50, 360, 'moderada', 'caminhada', 'https://images.unsplash.com/photo-1469474968028-56623f02e42e?auto=format&fit=crop&w=900&q=70'),
 (4, 2, 'Trail Manteigas – Torre', 'Subida exigente ao ponto mais alto de Portugal continental, com vales glaciares e planaltos de granito.', 'Serra da Estrela', 17.00, 240, 'dificil', 'trail', 'https://images.unsplash.com/photo-1502904550040-7534597429ae?auto=format&fit=crop&w=900&q=70'),
 (5, 1, 'Passeio Ribeirinho Belém – Cais do Sodré', 'Passeio tranquilo junto ao Tejo, a passar por monumentos, esplanadas e miradouros sobre a ponte.', 'Lisboa', 6.50, 90, 'facil', 'passeio', 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=900&q=70'),
 (6, 1, 'Ciclovia Belém – Cascais', 'Ciclovia à beira-mar entre o Tejo e o Atlântico, com várias paragens para café e praia.', 'Lisboa – Cascais', 25.00, 120, 'facil', 'bicicleta', 'https://images.unsplash.com/photo-1517649763962-0c623066013b?auto=format&fit=crop&w=900&q=70'),
 (7, 2, 'Montanha do Pico', 'Ascensão ao vulcão mais alto de Portugal, em terreno de lava e com condições meteorológicas variáveis. Exige boa forma física.', 'Ilha do Pico, Açores', 8.00, 480, 'dificil', 'caminhada', 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=900&q=70'),
 (8, 1, 'Circuito da Lagoa das Sete Cidades', 'Caminhada panorâmica à volta das lagoas gémeas, entre hortênsias, miradouros e antigas crateras.', 'São Miguel, Açores', 12.00, 240, 'moderada', 'caminhada', 'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=900&q=70'),
 (9, 1, 'Trail Sintra – Peninha', 'Trilhos de floresta húmida, rochas de granito e vistas sobre o Atlântico, com subidas curtas e técnicas.', 'Serra de Sintra', 14.00, 150, 'moderada', 'trail', 'https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?auto=format&fit=crop&w=900&q=70'),
 (10, 2, 'Piódão – Foz d''Égua', 'Percurso curto entre casas de xisto e o rio Alva, com praia fluvial e pontes antigas.', 'Aldeias do Xisto, Arganil', 4.50, 90, 'facil', 'caminhada', 'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?auto=format&fit=crop&w=900&q=70'),
 (11, 2, 'Miradouros da Graça a Alfama', 'Passeio pelos miradouros e becos de Lisboa, com paragens para fotografias e petiscos.', 'Lisboa', 3.50, 120, 'facil', 'passeio', 'https://images.unsplash.com/photo-1472214103451-9374bd1c798e?auto=format&fit=crop&w=900&q=70'),
 (12, 2, 'Trail Serra da Arrábida', 'Trilhos entre mata mediterrânica e falésias, com descida final até uma praia de águas claras.', 'Setúbal', 16.00, 180, 'moderada', 'trail', 'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?auto=format&fit=crop&w=900&q=70');

INSERT INTO favorites (user_id, route_id) VALUES (1,2),(1,4),(1,7),(2,1),(2,3),(2,6);

-- Datas relativas a hoje, para a agenda ter sempre aventuras futuras.
INSERT INTO adventures (id, user_id, route_id, data_hora, notas, estado) VALUES
 (1, 1, 1, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 3 DAY),  '09:30:00'), 'Levar água, bastões e lanche.', 'planeada'),
 (2, 1, 6, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 10 DAY), '10:00:00'), 'Passeio de fim de semana com bicicletas.', 'planeada'),
 (3, 1, 9, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 20 DAY), '08:30:00'), NULL, 'planeada'),
 (4, 1, 3, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 20 DAY), '08:00:00'), 'Dia de sol, muito bonito.', 'concluida'),
 (5, 2, 4, TIMESTAMP(DATE_ADD(CURDATE(), INTERVAL 7 DAY),  '07:30:00'), 'Treino para a prova de trail.', 'planeada');

INSERT INTO adventure_participants (adventure_id, nome, email) VALUES
 (1, 'Ana Ferreira', 'ana@trailmate.pt'),
 (1, 'Rui Costa', 'rui.costa@example.com'),
 (2, 'Marta Silva', 'marta.silva@example.com'),
 (4, 'Ana Ferreira', 'ana@trailmate.pt'),
 (5, 'Utilizador Demo', 'demo@trailmate.pt');

INSERT INTO activities (user_id, route_id, adventure_id, data, distancia_km, duracao_min, observacoes) VALUES
 (1, 11, NULL, DATE_SUB(CURDATE(), INTERVAL 3 DAY),   3.60, 110, 'Fim de tarde em Alfama.'),
 (1, 6,  NULL, DATE_SUB(CURDATE(), INTERVAL 5 DAY),  25.80, 125, 'Vento de frente na volta.'),
 (1, 9,  NULL, DATE_SUB(CURDATE(), INTERVAL 12 DAY), 14.20, 160, 'Terreno molhado, cuidado nas descidas.'),
 (1, 3,  4,    DATE_SUB(CURDATE(), INTERVAL 20 DAY), 21.30, 395, 'Praias fantásticas.'),
 (1, 1,  NULL, DATE_SUB(CURDATE(), INTERVAL 35 DAY),  8.90, 170, NULL),
 (1, 5,  NULL, DATE_SUB(CURDATE(), INTERVAL 50 DAY),  6.70,  85, 'Passeio com a família.'),
 (1, 2,  NULL, DATE_SUB(CURDATE(), INTERVAL 70 DAY), 49.50, 235, 'Ritmo constante, sem pressa.'),
 (1, 4,  NULL, DATE_SUB(CURDATE(), INTERVAL 90 DAY), 17.40, 265, 'Chegada à Torre com nevoeiro.'),
 (2, 1,  NULL, DATE_SUB(CURDATE(), INTERVAL 15 DAY),  8.70, 165, NULL),
 (2, 12, NULL, DATE_SUB(CURDATE(), INTERVAL 8 DAY),  16.20, 185, 'Trilho muito bonito.');

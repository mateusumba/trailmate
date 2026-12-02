# TrailMate

Aplicação Flutter com backend Node.js e MariaDB.

## Executar localmente

Terminal 1 — backend:

powershell: cd backend npm start

Terminal 2 — aplicação Flutter (Microsoft Edge):

powershell: flutter pub get

flutter run -d edge --web-port 5000

## Fase 6 — Atividades e estatísticas

- Registo de atividades associado a um percurso ou a uma aventura planeada.
- Histórico com filtros por tipo e período.
- Detalhe com distância, duração, ritmo e velocidade média.
- Estatísticas gerais, por tipo e por mês.
- Eliminação com aviso quando a atividade está ligada a uma aventura.
- A API e a base de dados mantêm-se inalteradas.

A duração é enviada à API em minutos. Quando uma atividade é registada a partir de uma aventura planeada, o backend marca essa aventura como concluída.

# Base de Dados NaBanda — modelos e scripts

| Ficheiro | O que é |
|---|---|
| `modelo_conceptual.png` / `.svg` | **Modelo conceptual** (diagrama Entidade-Relacionamento, notação de Chen) |
| `modelo_logico.png` / `.svg` | **Modelo lógico** (tabelas com PK, FK e ligações 1:N) — cópia de segurança do diagrama do Workbench |
| `create.sql` | Script de criação das 15 tabelas (modelo físico) |
| `populate.sql` | Dados de exemplo (correr depois do `create.sql`) |
| `queries.sql` | Consultas de exemplo |

## Ver o modelo lógico no MySQL Workbench

1. Abre o **MySQL Workbench**.
2. Menu **File → Import → Reverse Engineer MySQL Create Script…**
3. Escolhe o ficheiro `create.sql` desta pasta e marca **"Place imported objects on a diagram"**.
4. Carrega em **Execute → Next → Finish**.
5. Abre o separador **EER Diagram**. Se as tabelas estiverem amontoadas: menu **Arrange → Auto-Layout**.
6. Guarda com **File → Save Model As…** → `nabanda.mwb` (é este ficheiro que mostras ao professor).
7. Para tirar uma imagem: **File → Export → Export as PNG…**

## Criar a base de dados do zero (opcional)

Numa base de dados vazia: corre `create.sql` e depois `populate.sql`.
Atenção: não corras o `create.sql` na base de dados que a app já usa — ela já tem as tabelas e os dados.

## Resumo do modelo

- **Utilizador** cria várias **Moradas Digitais** (1:N); cada morada fica num ponto **Localização** (N:1).
- Uma morada é descrita por várias **Referências** e uma referência serve várias moradas (N:M → tabela `moradareferencia`).
- Uma **Localização** tem várias **Fotografias** (1:N), com categoria (entrada, fachada, referência, rua).
- O utilizador **guarda** moradas (as suas e as de outras pessoas) — N:M → tabela `saved_address`, com favorita e grupo.
- **Grupos** (Casa, Família, Amigos, Trabalho…) pertencem a um utilizador e podem ter **subgrupos**: auto-relacionamento (`grp_parent_id`).
- Uma morada tem várias **Partilhas** (links com prazo); cada vez que um link é aberto fica uma **Consulta** (`consultation_history`).
- O utilizador **avalia** e **denuncia** moradas (N:M com atributos → `evaluation` e `report`).
- Segurança: **Sessões** (`user_session`) e **Códigos de verificação** (`verification_code`) — ambos 1:N com o utilizador, apagados em cascata.

# Documentação REST — API NaBanda

Formato baseado em [Documenting your API (Bocoup)](https://bocoup.com/blog/documenting-your-api).

- **URL base (desenvolvimento):** `http://localhost:3000` (emulador Android: `http://10.0.2.2:3000`)
- **Formato:** JSON (`Content-Type: application/json`), exceto na criação de moradas (`multipart/form-data`)
- **Autenticação:** as rotas marcadas como "(autenticada)" exigem o cabeçalho `Authorization: Bearer <token>`. O token é devolvido no fim do login (2.º passo) ou da confirmação do email.
- **Erros:** todas as respostas de erro têm o formato `{ "erro": "mensagem" }`. Quando o erro é de validação, vem também `"campos": { "<campo>": "mensagem" }`.

| Código | Significado |
|---|---|
| 200 / 201 | Pedido bem-sucedido / recurso criado |
| 400 | Dados inválidos (ver `campos`) |
| 401 | Sessão em falta, expirada ou credenciais erradas |
| 403 | Sem permissão (ex.: morada de outra pessoa) ou palavra-passe incorreta ao eliminar a conta |
| 404 | Recurso não encontrado |
| 409 | Email já registado |
| 410 | Link de partilha expirado ou desativado (página pública) |
| 423 | Conta bloqueada após 3 palavras-passe erradas |
| 429 | Pedido de código repetido demasiado cedo |
| 500 | Erro interno do servidor |

## Índice

**Autenticação (`/api/auth`)**
1. [Registar conta](#1-registar-conta)
2. [Confirmar email](#2-confirmar-email)
3. [Iniciar sessão — 1.º passo](#3-iniciar-sessão--1º-passo)
4. [Iniciar sessão — 2.º passo (2FA)](#4-iniciar-sessão--2º-passo-2fa)
5. [Reenviar código](#5-reenviar-código)
6. [Recuperar palavra-passe](#6-recuperar-palavra-passe)
7. [Redefinir palavra-passe](#7-redefinir-palavra-passe)
8. [Sessão atual](#8-sessão-atual)
9. [Listar sessões](#9-listar-sessões)
10. [Terminar sessão](#10-terminar-sessão)
11. [Terminar todas as sessões](#11-terminar-todas-as-sessões)
12. [Eliminar conta](#12-eliminar-conta)

**Moradas (`/api/moradas`)**
13. [Listar moradas](#13-listar-moradas)
14. [Consultar morada por código](#14-consultar-morada-por-código)
15. [Criar morada](#15-criar-morada)
16. [Editar morada](#16-editar-morada)
17. [Eliminar morada](#17-eliminar-morada)
18. [Guardar morada de outra pessoa](#18-guardar-morada-de-outra-pessoa)
19. [Mudar grupo / favorita](#19-mudar-grupo--favorita)
20. [Retirar morada da lista](#20-retirar-morada-da-lista)

**Partilhas**
21. [Criar link de partilha](#21-criar-link-de-partilha)
22. [Listar links de uma morada](#22-listar-links-de-uma-morada)
23. [Desativar link](#23-desativar-link)
24. [Página pública da partilha](#24-página-pública-da-partilha)

**Grupos (`/api/grupos`)**
25. [Listar grupos](#25-listar-grupos)
26. [Criar grupo](#26-criar-grupo)
27. [Editar grupo](#27-editar-grupo)
28. [Eliminar grupo](#28-eliminar-grupo)

---

## Autenticação

### 1. Registar conta

Cria uma conta por confirmar e envia um código de 6 dígitos para o email.

- **URL:** `/api/auth/registar`
- **Método:** `POST`
- **Parâmetros de URL:** nenhum
- **Dados:**
  ```json
  { "nome": "Gloria Pedro", "email": "gloria.pedro@example.com", "password": "23456789" }
  ```
  `nome` com 2 ou mais letras; `email` válido; `password` com 6 ou mais caracteres.
- **Resposta de sucesso:** `201 Created`
  ```json
  { "precisaVerificacao": true, "email": "gloria.pedro@example.com",
    "mensagem": "Enviámos um código de confirmação para g***********@example.com." }
  ```
- **Respostas de erro:**
  - `400` — `{ "erro": "Verifica os campos assinalados.", "campos": { "email": "Email inválido." } }`
  - `409` — `{ "erro": "Já existe uma conta com este email.", "campos": { "email": "Este email já está registado." } }`
- **Exemplo:**
  ```bash
  curl -X POST http://localhost:3000/api/auth/registar \
    -H "Content-Type: application/json" \
    -d '{"nome":"Gloria Pedro","email":"gloria.pedro@example.com","password":"23456789"}'
  ```
- **Notas:** a palavra-passe é guardada encriptada com bcrypt. Sem email configurado no servidor, o código aparece no terminal.

### 2. Confirmar email

Confirma o registo com o código recebido e inicia sessão.

- **URL:** `/api/auth/verificar-email`
- **Método:** `POST`
- **Dados:**
  ```json
  { "email": "gloria.pedro@example.com", "codigo": "482913", "manterSessao": true, "dispositivo": "App NaBanda · iOS" }
  ```
- **Resposta de sucesso:** `200 OK`
  ```json
  { "token": "c1f0…",
    "sessao": { "persistente": true, "expira": "2027-01-01T10:00:00.000Z" },
    "utilizador": { "id": 1, "nome": "Gloria Pedro", "email": "gloria.pedro@example.com" } }
  ```
- **Respostas de erro:** `400` — código inválido, expirado ou com 3 tentativas falhadas (`campos.codigo`).
- **Notas:** `manterSessao: true` dá uma sessão de 30 dias; `false` dá uma sessão de 12 horas.

### 3. Iniciar sessão — 1.º passo

Valida o email e a palavra-passe e envia um código de acesso (2.º fator).

- **URL:** `/api/auth/login`
- **Método:** `POST`
- **Dados:**
  ```json
  { "email": "gloria.pedro@example.com", "password": "23456789", "manterSessao": true }
  ```
- **Resposta de sucesso:** `200 OK`
  ```json
  { "precisa2fa": true, "desafio": "eyJhbGciOi…", "email": "gloria.pedro@example.com",
    "mensagem": "Enviámos um código de acesso para g***********@example.com." }
  ```
- **Respostas de erro:**
  - `401` — `{ "erro": "Email ou palavra-passe incorretos. Resta(m) 2 tentativa(s)…", "tentativasRestantes": 2 }`
  - `403` — email ainda por confirmar (`"precisaVerificacao": true`)
  - `423` — conta bloqueada após 3 tentativas (`"bloqueada": true`)
- **Notas:** o `desafio` é um token temporário (10 minutos) que **não** dá acesso à API; serve só para o 2.º passo.

### 4. Iniciar sessão — 2.º passo (2FA)

- **URL:** `/api/auth/login/2fa`
- **Método:** `POST`
- **Dados:**
  ```json
  { "desafio": "eyJhbGciOi…", "codigo": "731402", "dispositivo": "App NaBanda · Android" }
  ```
- **Resposta de sucesso:** `200 OK` — igual à de [Confirmar email](#2-confirmar-email) (`token`, `sessao`, `utilizador`).
- **Respostas de erro:**
  - `400` — código incorreto ou expirado
  - `401` — desafio expirado (`"desafioExpirado": true`)
  - `423` — conta bloqueada

### 5. Reenviar código

- **URL:** `/api/auth/reenviar-codigo`
- **Método:** `POST`
- **Dados:**
  ```json
  { "tipo": "login", "desafio": "eyJhbGciOi…" }
  ```
  `tipo`: `registo` ou `reset` (com `email`), ou `login` (com `desafio`).
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Se os dados estiverem certos, enviámos um novo código." }`
- **Respostas de erro:** `400` (tipo inválido), `401` (desafio expirado), `429` (pedido demasiado cedo).
- **Notas:** a resposta é igual quer o email exista quer não, para não revelar que contas existem.

### 6. Recuperar palavra-passe

- **URL:** `/api/auth/recuperar`
- **Método:** `POST`
- **Dados:** `{ "email": "gloria.pedro@example.com" }`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Se existir uma conta com este email, enviámos um código…" }`
- **Respostas de erro:** `400` — email inválido.

### 7. Redefinir palavra-passe

- **URL:** `/api/auth/redefinir`
- **Método:** `POST`
- **Dados:**
  ```json
  { "email": "gloria.pedro@example.com", "codigo": "105377", "password": "novaPass1" }
  ```
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Palavra-passe alterada e conta desbloqueada. Já podes entrar." }`
- **Respostas de erro:** `400` — código com formato errado, expirado ou palavra-passe curta.
- **Notas:** desbloqueia a conta e termina todas as sessões abertas.

### 8. Sessão atual (autenticada)

- **URL:** `/api/auth/eu`
- **Método:** `GET`
- **Resposta de sucesso:** `200 OK`
  ```json
  { "utilizador": { "id": 1, "nome": "Gloria Pedro", "email": "gloria.pedro@example.com" },
    "sessao": { "id": 12, "persistente": true } }
  ```
- **Respostas de erro:** `401` — `{ "erro": "Sessão expirada. Inicia sessão novamente." }`

### 9. Listar sessões (autenticada)

Dispositivos com sessão iniciada.

- **URL:** `/api/auth/sessoes`
- **Método:** `GET`
- **Resposta de sucesso:** `200 OK`
  ```json
  [ { "id": 12, "dispositivo": "App NaBanda · iOS", "criada": "…", "ultimoUso": "…",
      "expira": "…", "persistente": true, "atual": true } ]
  ```

### 10. Terminar sessão (autenticada)

- **URL:** `/api/auth/sair`
- **Método:** `POST`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Sessão terminada." }`

### 11. Terminar todas as sessões (autenticada)

- **URL:** `/api/auth/sair-todos`
- **Método:** `POST`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Sessão terminada em 2 dispositivo(s).", "sessoesTerminadas": 2 }`

### 12. Eliminar conta (autenticada)

Apaga a conta e todos os dados do utilizador: moradas, fotografias, grupos, partilhas e sessões (RGPD, direito ao apagamento).

- **URL:** `/api/auth/conta`
- **Método:** `DELETE`
- **Dados:** `{ "password": "23456789" }`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Conta eliminada. Todos os teus dados foram apagados." }`
- **Respostas de erro:**
  - `400` — palavra-passe em falta
  - `403` — `{ "erro": "Palavra-passe incorreta.", "campos": { "password": "Palavra-passe incorreta." } }`
- **Exemplo:**
  ```bash
  curl -X DELETE http://localhost:3000/api/auth/conta \
    -H "Authorization: Bearer <token>" -H "Content-Type: application/json" \
    -d '{"password":"23456789"}'
  ```
- **Notas:** a operação é feita numa transação: se algo falhar, nada é apagado.

---

## Moradas

Todas as rotas de moradas exigem sessão. Uma morada é devolvida neste formato:

```json
{
  "add_id": 7,
  "add_name": "Casa da avó",
  "add_code": "NAB-1764612345678",
  "add_description": "Portão azul, ao lado da escola",
  "loc_latitude": "38.70690000",
  "loc_longitude": "-9.15310000",
  "use_name": "Gloria Pedro",
  "proprietario": 1,
  "minha": true,
  "grupo": 2,
  "favorita": false,
  "fotografias": [ { "id": 15, "url": "/uploads/1764612345678-ab12cd34.jpg", "categoria": "entrada", "legenda": null } ]
}
```

### 13. Listar moradas (autenticada)

As moradas do utilizador e as que guardou de outras pessoas.

- **URL:** `/api/moradas`
- **Método:** `GET`
- **Resposta de sucesso:** `200 OK` — lista de moradas (mais recentes primeiro).

### 14. Consultar morada por código (autenticada)

- **URL:** `/api/moradas/:codigo`
- **Método:** `GET`
- **Parâmetros de URL:** `codigo` — código da morada (`NAB-…`) ou de um link de partilha ativo (`NBP-…`)
- **Resposta de sucesso:** `200 OK` — uma morada.
- **Respostas de erro:** `404` — `{ "erro": "Não existe nenhuma morada com este código (ou o link expirou)." }`
- **Notas:** é a rota usada quando a app é aberta por um deep link `nabanda://morada/<codigo>`.

### 15. Criar morada (autenticada)

- **URL:** `/api/moradas`
- **Método:** `POST` (`multipart/form-data`)
- **Dados:**

  | Campo | Tipo | Obrigatório | Descrição |
  |---|---|---|---|
  | `nome` | texto | sim | Nome da morada (2 ou mais letras) |
  | `referencias` | texto | sim | Pontos de referência (3 ou mais letras) |
  | `latitude` | número | sim | Entre -90 e 90 |
  | `longitude` | número | sim | Entre -180 e 180 |
  | `fotos` | ficheiros | sim | 1 a 6 imagens, máx. 5 MB cada |
  | `categorias` | texto JSON | sim | Uma por foto: `entrada`, `fachada`, `referencia` ou `rua` |
  | `grupo` | número | não | Id de um grupo do utilizador |

- **Resposta de sucesso:** `201 Created` — a morada criada, com o código `NAB-…`.
- **Respostas de erro:** `400` — `{ "erro": "Verifica os campos assinalados.", "campos": { "fotos": "Adiciona pelo menos uma fotografia." } }`
- **Exemplo:**
  ```bash
  curl -X POST http://localhost:3000/api/moradas -H "Authorization: Bearer <token>" \
    -F nome="Casa" -F referencias="Portão azul" -F latitude=38.7069 -F longitude=-9.1531 \
    -F categorias='["entrada"]' -F fotos=@entrada.jpg
  ```
- **Notas:** a localização, a morada, as fotografias e a ligação ao grupo são gravadas numa única transação.

### 16. Editar morada (autenticada)

- **URL:** `/api/moradas/:id`
- **Método:** `PUT`
- **Parâmetros de URL:** `id` — id da morada
- **Dados:**
  ```json
  { "nome": "Casa", "referencias": "Portão azul", "latitude": 38.7069, "longitude": -9.1531, "grupo": 1 }
  ```
  `latitude`, `longitude` e `grupo` são opcionais.
- **Resposta de sucesso:** `200 OK` — a morada atualizada.
- **Respostas de erro:** `400` (dados inválidos), `403` (`"Não podes alterar moradas de outra pessoa."`), `404`.

### 17. Eliminar morada (autenticada)

- **URL:** `/api/moradas/:id`
- **Método:** `DELETE`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Morada eliminada." }`
- **Respostas de erro:** `403` (morada de outra pessoa), `404`.
- **Notas:** apaga também as partilhas, consultas e fotografias da morada.

### 18. Guardar morada de outra pessoa (autenticada)

- **URL:** `/api/moradas/guardar`
- **Método:** `POST`
- **Dados:** `{ "codigo": "NAB-1764612345678", "grupo": 2 }`
- **Resposta de sucesso:** `201 Created` — a morada guardada.
- **Respostas de erro:** `400` (grupo inválido), `404` (código inexistente ou link expirado).

### 19. Mudar grupo / favorita (autenticada)

- **URL:** `/api/moradas/:id/guardada`
- **Método:** `PATCH`
- **Dados:** `{ "grupo": 3, "favorita": true }` (ambos opcionais; `grupo: null` tira do grupo)
- **Resposta de sucesso:** `200 OK` — a morada atualizada.
- **Respostas de erro:** `400`, `403` (`"Esta morada não está na tua lista."`), `404`.

### 20. Retirar morada da lista (autenticada)

- **URL:** `/api/moradas/:id/guardada`
- **Método:** `DELETE`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Morada retirada da tua lista." }`
- **Respostas de erro:** `400` — a morada é do próprio utilizador (deve usar "Eliminar morada").

---

## Partilhas

Um link de partilha tem este formato:

```json
{ "id": 4, "codigo": "NBP-KAQ2SR33", "link": "http://192.168.1.34:3000/p/NBP-KAQ2SR33",
  "criada": "…", "expira": "…", "estado": "ativa", "consultas": 2 }
```

`estado`: `ativa`, `expirada` ou `revogada`. Na app, o link partilhado é o deep link `nabanda://morada/<codigo>`.

### 21. Criar link de partilha (autenticada)

- **URL:** `/api/moradas/:id/partilhas`
- **Método:** `POST`
- **Dados:** `{ "duracao": "24h" }` — `entrega` (3 horas), `24h`, `7d` ou `sempre`
- **Resposta de sucesso:** `201 Created` — o link criado.
- **Respostas de erro:** `400` (duração inválida), `403`, `404`.

### 22. Listar links de uma morada (autenticada)

- **URL:** `/api/moradas/:id/partilhas`
- **Método:** `GET`
- **Resposta de sucesso:** `200 OK` — lista de links, mais recentes primeiro, com o número de consultas de cada um.

### 23. Desativar link (autenticada)

- **URL:** `/api/moradas/:id/partilhas/:sha/revogar`
- **Método:** `POST`
- **Parâmetros de URL:** `id` — id da morada; `sha` — id do link
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Link desativado. Quem o tiver já não consegue ver a morada." }`
- **Respostas de erro:** `404` — `{ "erro": "Este link já não existe." }`

### 24. Página pública da partilha

Página HTML, sem autenticação, para quem recebe um link no browser.

- **URL:** `/p/:codigo`
- **Método:** `GET`
- **Resposta de sucesso:** `200 OK` — página com nome, referências, fotografias, mapa e botões de navegação.
- **Respostas de erro:** `404` (link inexistente), `410` (link expirado ou desativado).
- **Notas:** cada abertura fica registada em `consultation_history`.

---

## Grupos

Todas as rotas de grupos exigem sessão. Um grupo tem este formato:

```json
{ "id": 2, "pai": null, "nome": "Família", "icone": "familia", "cor": "vermelho", "ordem": 1, "total": 3 }
```

- `pai`: id do grupo principal (só existe 1 nível de subgrupos)
- `icone`: `casa`, `familia`, `amigos`, `trabalho`, `estrela`, `coracao`, `escola`, `saude`, `loja` ou `outros`
- `cor`: `vermelho`, `dourado`, `preto`, `azul`, `verde`, `roxo`, `laranja` ou `rosa`
- `total`: número de moradas no grupo

### 25. Listar grupos (autenticada)

- **URL:** `/api/grupos`
- **Método:** `GET`
- **Resposta de sucesso:** `200 OK` — lista de grupos.
- **Notas:** na primeira vez cria os grupos iniciais Casa, Família, Amigos e Trabalho.

### 26. Criar grupo (autenticada)

- **URL:** `/api/grupos`
- **Método:** `POST`
- **Dados:** `{ "nome": "Avós", "icone": "familia", "cor": "vermelho", "pai": 2 }` (`pai` é opcional)
- **Resposta de sucesso:** `201 Created` — o grupo criado.
- **Respostas de erro:** `400` — nome repetido, ícone/cor inválidos, subgrupo dentro de subgrupo ou limite de 30 grupos.

### 27. Editar grupo (autenticada)

- **URL:** `/api/grupos/:id`
- **Método:** `PUT`
- **Dados:** `{ "nome": "Avós", "icone": "coracao", "cor": "rosa", "pai": 2 }`
- **Resposta de sucesso:** `200 OK` — o grupo atualizado.
- **Respostas de erro:** `400`, `403` (`"Este grupo não é teu."`), `404`.

### 28. Eliminar grupo (autenticada)

- **URL:** `/api/grupos/:id`
- **Método:** `DELETE`
- **Resposta de sucesso:** `200 OK` — `{ "mensagem": "Grupo eliminado. As moradas continuam guardadas." }`
- **Respostas de erro:** `403`, `404`.
- **Notas:** as moradas do grupo ficam "sem grupo" e os subgrupos passam a grupos principais.

# Memória Descritiva — NaBanda

## 1. Identificação

- **Nome do projeto:** NaBanda — A tua localização, sempre por perto
- **Ano letivo:** 2026-2027
- **Semestre:** 3.º semestre
- **Curso:** Licenciatura em Engenharia Informática — IADE, Universidade Europeia
- **Grupo:** 01 — Claudete Oliveira, José Luemba, Silva Nlenvo, Subhan Haji
- **Unidades curriculares:** Projeto de Desenvolvimento Móvel, Programação de Dispositivos Móveis, Bases de Dados, Interfaces e Usabilidade, Redes e Comunicação de Dados, Matemática Discreta
- **Docentes:** Fabio Guilherme, João Monge, Miguel Boavida, Paula Neves, Nathan Campos, Pedro Rosa, André Torcato, Ricardo Sousa

## 2. Resumo

O NaBanda é uma aplicação móvel, para Android e iOS, que transforma a localização GPS do telemóvel numa morada digital. Nasceu de um problema real: em muitas cidades, como Luanda, grande parte das casas não tem uma morada formal com rua e número. Para explicar onde se mora, as pessoas recorrem a referências ("depois da bomba", "portão azul", "ao lado da escola"), o que leva a que estafetas, técnicos, táxis e visitas se percam, telefonem várias vezes ou nem cheguem ao destino.

Na aplicação, o utilizador marca o ponto exato da entrada no mapa, dá um nome à morada, escreve referências e tira fotografias da porta e da rua. Cada morada recebe um código único (por exemplo, NAB-7K2P9Q) e um QR Code. A partir daí pode ser partilhada de duas formas: com um código permanente, pensado para família e amigos, ou com um link temporário (3 horas, 24 horas, 7 dias ou sem prazo) que expira sozinho e pode ser desativado a qualquer momento. Os links usam deep links `nabanda://`, que abrem a morada diretamente na app de quem a recebe.

O utilizador também guarda as moradas de outras pessoas e organiza-as em grupos e subgrupos (Casa, Família, Amigos, Trabalho), com favoritas. Quem consulta uma morada pode abrir a navegação no Google Maps ou no Waze e chegar à porta certa.

Um dos focos do projeto foi a precisão. Uma única leitura do GPS pode ter um erro de vários metros, por isso a aplicação faz várias leituras seguidas e aplica estatística (média, desvio padrão e deteção de outliers por z-score). Depois usa o método de Monte Carlo, com 10 000 simulações, para calcular o raio de confiança a 95 % da morada. O resultado é validado com a fórmula exata da distribuição de Rayleigh e mostrado ao utilizador ("GPS preciso · 8 m").

A aplicação funciona também sem internet: as moradas ficam em cache e as que são criadas offline são enviadas automaticamente quando a ligação volta. Tem modo claro e escuro e está disponível em português e inglês. A segurança segue o RGPD: palavras-passe encriptadas, verificação em dois passos, sessões com prazo e moradas privadas por omissão.

Tecnicamente, o projeto é composto por uma app em Flutter/Dart organizada em MVC, uma API REST em Node.js/Express e uma base de dados relacional MySQL com 15 tabelas. Todos os dados usados são fictícios.

## 3. Contexto

### 3.1 Problema abordado
Muitas habitações, sobretudo em bairros informais, não têm uma morada oficial. Explicar uma localização por telefone é lento e pouco fiável, e um simples ponto no mapa não diz qual é a porta, nem como ela é.

### 3.2 Motivação
Os elementos do grupo conhecem este problema de perto, porque vários têm ligação a Angola. Também se interessaram por resolvê-lo com tecnologias móveis que estão em todos os telemóveis: GPS, câmara e mapas.

### 3.3 Objetivos
- Criar uma morada digital precisa e reutilizável a partir do GPS.
- Juntar à localização contexto humano: referências e fotografias da entrada.
- Partilhar moradas de forma simples e segura, com prazo e possibilidade de revogação.
- Organizar as moradas de família, amigos e trabalho num único sítio.
- Garantir boa usabilidade, validada com testes com utilizadores reais (18–25 anos).

## 4. Processo

### 4.1 Metodologia utilizada
Metodologia ágil, com iterações curtas e três entregas (proposta, protótipo alfa e versão final). As tarefas foram geridas no GitHub Projects e o código versionado no GitHub. Em cada entrega, as funcionalidades foram apresentadas aos docentes e ajustadas com base no feedback recebido (por exemplo, a substituição do leitor de QR por deep links).

### 4.2 Ferramentas utilizadas
Android Studio, Xcode, Visual Studio Code, MAMP (MySQL), MySQL Workbench, Figma, GitHub, GitHub Projects.

### 4.3 Tecnologias utilizadas
Flutter e Dart; Node.js e Express; MySQL; flutter_map com OpenStreetMap/Esri; geolocator; image_picker; qr_flutter; app_links (deep links); shared_preferences e cached_network_image (modo offline); bcrypt e tokens de sessão.

### 4.4 Estrutura da equipa
| Elemento | Responsabilidades principais |
|---|---|
| Claudete Oliveira | Gestão do projeto e GitHub, UX/UI e Figma, app Flutter (com o Subhan), matemática (estatística e Monte Carlo), testes, vídeo, poster, relatórios e manual |
| José Luemba | Servidor e API REST (Node.js + Express), apoio nos protótipos no Figma, nos testes de usabilidade e na revisão dos relatórios |
| Silva Nlenvo | Base de dados MySQL (modelo ER, create, populate, queries) |
| Subhan Haji | App Flutter (ecrãs, GPS e mapas, integração com a API) |

## 5. Resultados

### 5.1 Descrição da solução desenvolvida
A aplicação Flutter comunica com uma API REST em Node.js, que guarda os dados numa base de dados MySQL. A app está organizada em camadas: modelos, controladores, ecrãs, serviços e widgets. O servidor está organizado em rotas, serviços e middleware de autenticação.

### 5.2 Funcionalidades principais
- Registo e login com verificação por código e sessões com prazo.
- Criação de moradas com GPS de alta precisão (estatística + Monte Carlo), mapa, referências e fotografias.
- Código único NAB-… e QR Code para cada morada.
- Partilha com links temporários e revogáveis, e deep links `nabanda://`.
- Guardar moradas de outras pessoas, com grupos, subgrupos e favoritas.
- Navegação até à morada (Google Maps, Waze).
- Mapa com todas as moradas e pesquisa de localizações.
- Modo offline com sincronização automática.
- Modo claro/escuro e português/inglês.

### 5.3 Contributos relevantes
- Uma morada que inclui a **porta** (fotografias e referências) e não só as coordenadas.
- Uma **precisão medida e explicada** ao utilizador (raio de confiança a 95 %).
- **Partilha temporária**, que protege a privacidade de quem partilha.

## 6. Reflexão

### 6.1 Lições aprendidas
- A integração entre app, servidor e base de dados exige contratos REST bem definidos desde o início.
- Testar em telemóveis reais é essencial: o GPS, a câmara e os deep links comportam-se de forma diferente no emulador.
- As diferenças entre Android e iOS (permissões, assinatura de apps, deep links) tomam bastante tempo e devem ser previstas no planeamento.

### 6.2 Limitações
- O servidor corre localmente: o telemóvel tem de estar na mesma rede Wi-Fi.
- Os deep links `nabanda://` só abrem em telemóveis com a app instalada. Links `https` (Universal/App Links) exigiriam um domínio próprio e uma conta Apple Developer paga.
- Com a conta Apple gratuita, a app instalada no iPhone deixa de abrir ao fim de 7 dias.

### 6.3 Trabalho futuro
- Alojar o servidor na cloud com um domínio próprio e links `https`.
- Publicar a app na Play Store e na App Store.
- Fazer parcerias com empresas de entregas e serviços em Angola.
- Permitir partilhar a localização em tempo real até à porta.

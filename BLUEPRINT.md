# Eva 2.0 — Blueprint de reconstrução

**Patrulha Maria da Penha · 3º BPM**
Repositórios: `NexusLabSystems/app-eva` (app Flutter das guarnições) e `NexusLabSystems/eva` (painel web dos gestores)
Projeto Firebase: `patrulha-maria-da-penha`
Data da varredura: 07/10/2026

---

## Sumário

1. [Objetivo](#1-objetivo)
2. [Diagnóstico da versão atual](#2-diagnóstico-da-versão-atual)
3. [Princípios da nova versão](#3-princípios-da-nova-versão)
4. [Segurança e LGPD](#4-segurança-e-lgpd)
5. [Modelo de dados](#5-modelo-de-dados)
6. [Custo e desempenho (leituras do Firestore)](#6-custo-e-desempenho)
7. [Arquitetura do app](#7-arquitetura-do-app)
8. [Design system e nova identidade visual](#8-design-system-e-nova-identidade-visual)
9. [Módulos e funcionalidades](#9-módulos-e-funcionalidades)
10. [Notificações (e botão de pânico descontinuado)](#10-botão-de-pânico-e-notificações)
11. [Painel web (gestores)](#11-painel-web-gestores)
12. [Qualidade, testes e observabilidade](#12-qualidade-testes-e-observabilidade)
13. [Distribuição e atualização do app](#13-distribuição-e-atualização-do-app)
14. [Roadmap por fases](#14-roadmap-por-fases)
15. [Decisões em aberto](#15-decisões-em-aberto)

---

## 1. Objetivo

Reconstruir o Eva como um produto **seguro, barato de operar, rápido em campo e com visual profissional**, mantendo tudo o que as guarnições e os gestores já usam.

Metas mensuráveis:

| Meta | Indicador |
|---|---|
| Custo previsível | Leituras/dia do Firestore estáveis, sem crescer junto com o histórico de visitas |
| Abertura rápida | Painel inicial carregado em menos de 2 s em 4G |
| Uso em campo | Registrar uma visita em menos de 1 minuto, inclusive **sem sinal** |
| Segurança | 100% das regras do Firestore/Storage versionadas e testadas; nenhum acesso a dados sem perfil ativo |
| Atualização | 100% dos celulares na versão mínima em até 48 h após cada release |

---

## 2. Diagnóstico da versão atual

### 2.1 Visão geral

| Item | App (`app-eva`) | Web (`eva`) |
|---|---|---|
| Stack | Flutter 3.9, Firebase (Auth, Firestore, Storage, FCM), Google Maps | React 18 + Vite + MUI 5, Leaflet, Recharts, Netlify |
| Tamanho | ~13.200 linhas em 46 arquivos | ~7.100 linhas |
| Perfis | admin, gestor, guarnicao | admin, gestor |
| Testes | 1 teste padrão do template (quebrado) | nenhum |
| Histórico Git | 2 commits | — |

### 2.2 Problemas críticos (corrigir primeiro)

| # | Problema | Onde | Risco |
|---|---|---|---|
| C0 | **Dados de pânico públicos na internet.** `panic_tokens` e `alertas_panico` tinham `allow read: if true` e `allow create: if true`, o que permite **listar** as coleções sem login, usando a config pública do Firebase que está no bundle do web. Isso expõe nome e id das assistidas com botão, **nome e GPS de quem acionou o pânico**, e permite criar alertas falsos. Como o recurso foi **descontinuado**, `firestore.rules` fecha as duas coleções (só gestor/admin leem) — **publicar no console**. Ver 10.0 para a desativação completa. | regras | **Crítico** |
| C1 | **Storage totalmente aberto** (`allow read, write;` sem condição): qualquer pessoa na internet lista, baixa, apaga e envia arquivos — fotos de vítimas e autores expostas e bucket utilizável por terceiros. Corrigido em `storage.rules` (só usuários ativos; só imagens até 5 MB; exclusão por gestor/admin) — **publicar no console**. Regras do Firestore e do Storage agora versionadas no repositório. | Storage | **Crítico** |
| C2 | **Qualquer pessoa pode criar conta** pelo app. As regras atuais **bloqueiam** o acesso a dados até um admin marcar `ativo: true` (mitigado), mas o autocadastro continua aberto e cada regra faz `get()` no perfil (1 leitura extra por consulta). | `login_page.dart`, `firestore.rules` | Médio |
| C3 | Autopromoção (`ativo`/`role`) **já está bloqueada** nas regras atuais (campos editáveis limitados). | `firestore.rules` | Mitigado |
| C3b | ~~`alertas_panico` aceitava `create` público sem validação~~ — resolvido com o fechamento da coleção (recurso descontinuado). | regras | Resolvido |
| C3c | Guarnição pode **criar e editar assistidas e autores** e **editar visitas e relatórios de outras guarnições**; vínculos podem ser apagados por guarnição. Confirmar se é intencional. | `firestore.rules` | Médio |
| C4 | Fotos exibidas por **URL de download com token** (`getDownloadURL`), que funciona sem login para quem tiver o link, independentemente das regras. Os links só ficam no Firestore (protegido), mas devem ser substituídos por caminhos privados na 2.0 (seção 4.3). | `storage_service.dart` | Médio |
| C5 | (Descontinuado) O QR Code do link de pânico é gerado por **API pública de terceiros** (`api.qrserver.com`), que recebe o link com o token da assistida. | `PanicLinkCard.tsx` | Alto |
| C6 | (Descontinuado) A notificação de pânico mostra **nome da vítima e coordenadas na tela bloqueada** de todos os policiais ativos. | `functions/index.js`, `fcm_service.dart` | Alto (LGPD) |
| C7 | O PWA do botão de pânico (`eva-panico.netlify.app`) foi um piloto nunca divulgado às assistidas, mas **continua no ar**. Tirar do ar por limpeza (ver 10.0). | Netlify | Baixo |
| C8 | Exclusão de assistida/autor **apaga definitivamente** visitas e vínculos, sem trilha de auditoria. Um `batch` com mais de 500 operações falha. | `assistida_service.dart`, `autor_service.dart` | Alto |
| C9 | Repositório web tem **58.478 arquivos de `node_modules` commitados** e nenhum `.gitignore`. | `eva` | Médio |
| C10 | `xlsx@0.18.5` tem vulnerabilidades conhecidas (prototype pollution e ReDoS) e não recebe mais correções pelo npm. | `eva/package.json` | Médio |

### 2.3 Custo (leituras)

Causa da conta alta, já analisada e parcialmente corrigida no branch `otimizar-leituras-firestore`:

- Painel inicial lia **todas** as assistidas, autores e visitas a cada abertura do app só para exibir 4 números. → trocado por `count()`.
- Lista de visitas, mapa de visitas e formulário de relatório liam a coleção `visitas` inteira. → limitados (100 / 300 / visitas do dia).
- Streams criados dentro do `build()`, recriando listeners a cada tecla digitada nas buscas. → streams guardados no estado.

Ainda pendente na versão atual:

- `listarAssistidas()` e `listarAutores()` continuam sem limite em 6 telas, só para resolver nomes.
- `assistida_detail_page` e `autor_detail_page` fazem um `buscarPorId` **por vínculo, a cada rebuild** (padrão N+1).
- Nenhum alerta de orçamento configurado no Google Cloud.

### 2.4 Código e arquitetura

- Telas de **900 a 1.000+ linhas** misturando UI, regra de negócio e consultas (`guarnicao_planejada_page`, `assistida_form_page`, `guarnicao_agenda_page`, `relatorio_servico_dia_form_page`).
- Sem gerenciamento de estado: tudo em `StatefulWidget` + `StreamBuilder` aninhados.
- Sem rotas nomeadas: navegação com `Navigator.push` espalhado.
- **Lista de guarnições fixa no código em 7 lugares** (`'PMP Alfa'`, …). Criar ou renomear uma guarnição exige novo APK.
- Dois serviços para a mesma coleção `relatorios_servico` com modelos diferentes (`RelatorioServicoService` e `RelatorioServicoDiaService`); o primeiro não é usado.
- Telas e arquivos mortos: `agenda_guarnicoes_page.dart` (app), `DashboardPage1` e `MapaPage.tsx` (web, fora das rotas).
- `dataHora` gravado como `int` (ms) no app, mas o web também trata `Timestamp`, porque há documentos nos dois formatos.
- Guarnição gravada com grafias diferentes; o código precisa de `normalizeGuarnicaoKeyFromAny` para comparar.
- Erros engolidos com `catch (_) {}` em vários pontos.
- Apenas tema escuro; uso de APIs depreciadas (`withOpacity`, `surfaceVariant`, `background`).
- README padrão do Flutter; `description: "A new Flutter project."`.
- Build Android **falha sem `key.properties`**, sem instrução de onde está o keystore.

### 2.5 O que já funciona bem (manter)

- Separação de perfis (admin / gestor / guarnição) — o conceito está certo, falta reforçar no servidor.
- Planejamento de agenda por guarnição e dia, com reordenação por arrastar.
- Relatório de serviço diário com resumo automático.
- Infraestrutura de push (FCM) com canal de alta prioridade — reaproveitável para outras notificações.
- Painel web já otimizado: cache, `limit` e `getDocs` no lugar de `onSnapshot`.
- Persistência offline do Firestore (padrão no mobile).

---

## 3. Princípios da nova versão

1. **Segurança no servidor, não na tela.** Toda permissão é garantida por regras do Firebase e por Cloud Functions; a interface só esconde o que o usuário não pode usar.
2. **Mínimo de dados para cada perfil.** A guarnição vê o necessário para a visita; dados sensíveis (CPF, NIS, histórico de violência) ficam restritos.
3. **Nunca ler uma coleção inteira.** Toda consulta tem filtro e `limit`; totais vêm de contadores ou `count()`.
4. **Funciona sem sinal.** Registrar visita, consultar a agenda do dia e ver a ficha da assistida devem funcionar offline.
5. **Configuração fora do código.** Guarnições, versão mínima e listas de opções ficam no Firestore.
6. **Um só visual.** App e painel web compartilham as mesmas cores, tipografia e linguagem.
7. **Nada é apagado sem rastro.** Exclusão vira inativação; toda alteração sensível gera registro de auditoria.

---

## 4. Segurança e LGPD

Os dados tratados são **dados pessoais sensíveis** (LGPD, art. 5º, II e art. 11): vítimas de violência doméstica, endereço, GPS, filhos, tipos de violência, processos judiciais.

### 4.1 Autenticação e perfis

- [ ] **Desativar o autocadastro** no app. Novos usuários entram por **convite** do admin (Cloud Function cria a conta e envia o link para definir a senha).
- [ ] Perfis passam a ser **custom claims** do Firebase Auth (`role`, `ativo`, `guarnicaoId`), definidas apenas por Cloud Function chamada pelo admin. As regras leem `request.auth.token.role`, sem ler o documento `users` (mais seguro e sem custo de leitura).
- [ ] Usuário só pode editar no próprio perfil: `nomeGuerra`, `numeroOrdem`, `fcmToken`, `tema`.
- [ ] Bloqueio de sessão: **PIN ou biometria** ao reabrir o app após X minutos em segundo plano (o celular pode ser perdido em serviço).
- [ ] **MFA (2FA)** obrigatório para admin e gestor no painel web.
- [ ] Desativar um usuário revoga os tokens (`revokeRefreshTokens`) e ele perde acesso na hora.

### 4.2 Regras do Firestore (versionadas em `firestore.rules`)

Matriz de acesso proposta:

| Coleção | guarnicao | gestor | admin | anônimo |
|---|---|---|---|---|
| `assistidas` (dados operacionais) | ler | ler/escrever | ler/escrever | — |
| `assistidas/{id}/privado` (CPF, RG, NIS, filhos, histórico) | — ou só leitura, a decidir | ler/escrever | ler/escrever | — |
| `autores` | ler | ler/escrever | ler/escrever | — |
| `visitas` | criar; editar as próprias nas primeiras 24 h | ler/escrever | ler/escrever | — |
| `agendas_planejadas` | ler a da própria guarnição | ler/escrever | ler/escrever | — |
| `relatorios_servico` | criar/editar o da própria guarnição no dia | ler/escrever | ler/escrever | — |
| `alertas_panico` | ler; atualizar status | ler/escrever | ler/escrever | **não** (via Function) |
| `users` | ler o próprio | ler | ler/escrever (via Function) | — |
| `config/*` | ler | ler | escrever | ler `config/app` |
| `auditoria` | — | ler | ler | — (só Functions escrevem) |

Regras gerais:

- [ ] Toda consulta de lista com `request.query.limit <= N` (impede baixar a coleção inteira, inclusive por versões antigas do app).
- [ ] Validação de esquema em `create`/`update` (tipos, campos obrigatórios, campos proibidos).
- [ ] **Testes automatizados das regras** com o Emulator Suite (`@firebase/rules-unit-testing`), rodando no CI.

### 4.3 Storage

- [ ] `storage.rules` versionado: leitura só para usuários ativos; escrita só para gestor/admin; apenas imagens até 2 MB.
- [ ] Parar de gravar `downloadURL` pública no Firestore. Gravar o **caminho** (`assistidas/{id}/foto.jpg`) e obter a URL autenticada no app.
- [ ] Revogar os tokens de download já existentes (script único).
- [ ] Comprimir no celular antes do envio (já existe `maxWidth: 800`; adicionar `imageQuality: 75`).

### 4.4 App Check

- [ ] Ativar **Firebase App Check** (Play Integrity no Android, reCAPTCHA Enterprise no web). Só o app e o painel oficiais conseguem falar com o Firestore, o que bloqueia scripts e bots que geram leituras.

### 4.5 LGPD

- [ ] Elaborar o **RIPD** (Relatório de Impacto à Proteção de Dados) com o encarregado de dados da PM.
- [ ] Política de **retenção**: definir por quanto tempo manter assistidas inativas e visitas; anonimizar depois.
- [ ] **Trilha de auditoria** (coleção `auditoria`, escrita só por Functions): quem viu ou alterou ficha, exportou relatório ou excluiu registro.
- [ ] Exportação de planilha registrada na auditoria, com marca d'água do usuário.
- [ ] Notificações **sem dados pessoais na tela bloqueada** (`visibility: private`), valendo para qualquer push do app (e para o pânico, se for retomado).
- [ ] Bloquear captura de tela nas fichas sensíveis (`FLAG_SECURE` no Android).

---

## 5. Modelo de dados

### 5.1 Padronizações

| Campo | Hoje | Novo |
|---|---|---|
| Datas (`dataHora`, `criadoEm`…) | `int` (ms) e `Timestamp` misturados | Sempre `Timestamp` (migração única via script) |
| Guarnição | texto livre com grafias variadas (`"PMP Alfa"`, `"pmp alfa"`…) | `guarnicaoId` (ex.: `alfa`) referenciando `config/guarnicoes` |
| Exclusão | `delete()` físico | `ativo: false` + `excluidoEm` + `excluidoPor` |
| Metadados | inconsistentes | `criadoEm`, `criadoPor`, `atualizadoEm`, `atualizadoPor` em todos os documentos |

### 5.2 Coleções

```
config/
  app                 { versaoMinima, versaoAtual, urlApk, mensagem }
  guarnicoes          { lista: [{ id, nome, cor, ativa }] }
  opcoes              { tiposViolencia[], grausRisco[], motivosInativacao[], ... }

users/{uid}           { nomeGuerra, numeroOrdem, email, guarnicaoId, fcmTokens[], ... }
                      (role/ativo como custom claims; espelho somente-leitura aqui)

assistidas/{id}       dados operacionais: nome, endereço, GPS, guarnicaoId, grauRisco,
                      medida (número, validade, situação), ativa, resumo:
                      { ultimaVisitaEm, totalVisitas, totalDescumprimentos }
assistidas/{id}/privado/dados
                      CPF, RG, NIS, filhos, renda, histórico, tipos de violência

autores/{id}          idem, com subcoleção privado/dados
vinculos/{id}         { assistidaId, autorId, tipo, assistidaNome, autorNome }   (denormalizado)

visitas/{id}          { assistidaId, assistidaNome, guarnicaoId, dataHora (Timestamp),
                        dia: "2026-10-07", houveDescumprimento, situacao, fotos[],
                        local: GeoPoint, registradoPor }

agendas/{dia_guarnicaoId}
                      UM documento por dia e guarnição, com a lista ordenada de pontos
                      (hoje: um documento por ponto → N leituras por agenda)

relatorios/{dia_guarnicaoId}
alertas_panico/{id}   { assistidaId, local, status: aberto|em_atendimento|encerrado,
                        assumidoPor, timeline[] }
panic_tokens/{token}  (somente Functions)

stats/resumo          contadores do painel (mantidos por Functions)
stats/dias/{dia}      totais por dia (visitas, descumprimentos, por guarnição)

auditoria/{id}        (somente Functions)
```

### 5.3 Ganhos dessa modelagem

- **Nome da assistida dentro da visita**: listas e mapa não precisam mais carregar todas as assistidas para mostrar nomes.
- **Agenda em um documento por dia**: abrir a agenda custa 1 leitura em vez de N.
- **Contadores em `stats`**: o painel inicial custa 1 leitura, qualquer que seja o tamanho do banco.
- **Resumo dentro da assistida** (`ultimaVisitaEm`): alertas de "sem visita há X dias" sem varrer visitas.

### 5.4 Migração

- [ ] Script Node (Admin SDK) idempotente e com `--dry-run`: converte datas, cria `guarnicaoId`, denormaliza nomes, gera `stats`, move campos sensíveis para `privado`.
- [ ] Backup completo antes (`gcloud firestore export`).
- [ ] Executar com o app antigo bloqueado pela versão mínima.

---

## 6. Custo e desempenho

| Ação | Onde |
|---|---|
| Painel inicial lendo `stats/resumo` (1 leitura) | app e web |
| Todas as listas paginadas (`limit` + "carregar mais"/scroll infinito) | app e web |
| Busca de assistidas por prefixo no servidor (`nomeBusca` normalizado, `>=`/`<`), não filtrando a lista inteira no celular | app |
| `.get()` em vez de `snapshots()` onde tempo real não é necessário; tempo real só em: agenda do dia e perfil | app |
| Streams e futures criados uma vez por tela (no `initState` ou no provider) | app |
| Cache local com `Source.cache` para listas de referência (guarnições, opções) | app |
| Índices compostos versionados em `firestore.indexes.json` | ambos |
| **Alerta de orçamento** no Google Cloud Billing (e-mail em 50%, 90% e 100%) | console |
| Painel de leituras por coleção (Cloud Monitoring) e revisão mensal | console |
| Imagens: miniatura de 200 px gerada por Function (extensão *Resize Images*); listas carregam a miniatura | Storage |

---

## 7. Arquitetura do app

### 7.1 Estrutura de pastas (feature-first)

```
lib/
  main.dart
  app/
    app.dart                # MaterialApp.router, temas
    router.dart             # go_router com guardas por perfil
    env.dart                # dev / prod
  core/
    theme/                  # tokens, tema claro/escuro, tipografia
    widgets/                # componentes do design system
    firebase/               # conversores, helpers de consulta, paginação
    utils/                  # datas, máscaras (CPF, telefone), validadores
    errors/                 # Failure, tratamento e mensagens amigáveis
  features/
    auth/                   # login, convite, PIN/biometria, perfil
    dashboard/
    assistidas/
      data/                 # repository + DTOs (withConverter)
      domain/               # modelos imutáveis
      presentation/         # telas, controllers (Riverpod)
    autores/
    vinculos/
    visitas/
    agenda/
    relatorios/
    panico/
    mapa/
    admin/
    config/                 # versão mínima, guarnições, opções
```

### 7.2 Tecnologias

| Necessidade | Escolha recomendada |
|---|---|
| Estado e injeção de dependência | **Riverpod** (`flutter_riverpod` + `riverpod_generator`) |
| Rotas e guardas por perfil | **go_router** |
| Modelos imutáveis e serialização | **freezed** + **json_serializable** |
| Acesso ao Firestore tipado | `withConverter` em todos os repositories |
| Formulários | `reactive_forms` ou formulários próprios com validadores centralizados |
| Mapas | `google_maps_flutter` + `google_maps_cluster_manager` (agrupamento de marcadores) |
| Erros e quedas | **Firebase Crashlytics** |
| Desempenho | **Firebase Performance Monitoring** |
| Configuração remota | Firestore `config/*` ou **Remote Config** |
| Ambientes | 2 projetos Firebase (`-dev` e produção) + *flavors* Android |

### 7.3 Regras de código

- Nenhuma tela com mais de ~300 linhas; widgets extraídos em arquivos próprios.
- Telas não falam com o Firestore: **tela → controller → repository**.
- Proibido `catch (_) {}` silencioso: todo erro vira `Failure` com mensagem amigável e registro no Crashlytics.
- `analysis_options.yaml` mais rígido (`very_good_analysis` ou equivalente).
- Textos centralizados (preparado para internacionalização, mesmo só em português).

---

## 8. Design system e nova identidade visual

### 8.1 Direção visual

Visual **institucional, sóbrio e acolhedor**, em vez do rosa neon atual: transmitir confiança (é um serviço policial) e cuidado (é um serviço de proteção à mulher). O roxo continua como referência à campanha *Agosto Lilás* e ao símbolo da Lei Maria da Penha.

### 8.2 Tokens

| Token | Claro | Escuro | Uso |
|---|---|---|---|
| `primary` | `#5B3FA8` (roxo) | `#B9A4FF` | Ações principais, destaques |
| `secondary` | `#1E3A5F` (azul institucional) | `#9DB8DD` | Cabeçalhos, navegação |
| `surface` | `#FFFFFF` | `#14161C` | Cartões |
| `background` | `#F5F6FA` | `#0D0F14` | Fundo |
| `success` | `#1F8A5B` | `#4CC38A` | Visita cumprida |
| `warning` | `#B7791F` | `#F0B54A` | Medida vencendo, sem visita há X dias |
| `danger` | `#C62828` | `#FF6B6B` | Descumprimento, pânico, risco alto |
| `info` | `#1565C0` | `#64A8FF` | Informações neutras |

- **Risco**: Baixo (verde), Médio (âmbar), Alto (laranja), Extremo (vermelho) — sempre **cor + ícone + texto**, nunca só cor.
- Tipografia: **Inter** (já há `google_fonts`), com escala 12 / 14 / 16 / 20 / 24 / 32. Números grandes com `tabularFigures`.
- Espaçamento em múltiplos de 4; raio 12 (cartões) e 999 (chips).
- **Tema claro como padrão** (melhor leitura sob sol em patrulha), escuro opcional e automático à noite.

### 8.3 Componentes

`EvaScaffold`, `EvaAppBar`, `EvaCard`, `KpiCard`, `RiskBadge`, `StatusChip`, `EvaListTile`, `EmptyState`, `ErrorState`, `SkeletonList` (shimmer no lugar de spinners), `ConfirmDialog` (com digitação para ações destrutivas), `SectionHeader`, `Stepper` de formulário, `PhotoPicker`, `MapPreview`, `OfflineBanner`.

### 8.4 Navegação

Barra inferior conforme o perfil:

| Guarnição | Gestor / Admin |
|---|---|
| **Hoje** (agenda do dia) | **Painel** |
| **Assistidas** | **Assistidas** |
| **Registrar visita** (botão central) | **Agenda** (planejamento) |
| **Mapa** | **Visitas** |
| **Mais** (relatório, perfil) | **Mais** (autores, vínculos, relatórios, usuários, configurações) |

### 8.5 Acessibilidade e uso em campo

- Alvos de toque de no mínimo 48 dp; botões principais com 56 dp, fáceis de usar com luva ou em movimento.
- Contraste AA (4,5:1) em todo texto.
- Suporte a fonte grande do sistema sem quebrar o layout.
- Ações principais alcançáveis com o polegar (parte inferior da tela).
- Feedback tátil ao salvar visita e em alertas.

---

## 9. Módulos e funcionalidades

### 9.1 Login e acesso
- Login com e-mail/senha; "esqueci a senha"; **sem autocadastro**.
- Primeiro acesso por convite: define senha e completa nome de guerra e número de ordem.
- PIN/biometria para reabrir o app.
- Tela de "versão desatualizada" com botão de download (lê `config/app`).

### 9.2 Painel (Início)
- **Guarnição**: agenda de hoje com progresso (x de y visitadas), assistidas da guarnição sem visita há mais de N dias.
- **Gestor**: KPIs (assistidas ativas, visitas no período, descumprimentos, medidas vencendo em 15 dias), gráfico de visitas por dia, ranking por guarnição, lista de "pontos de atenção" (a lógica já existe no código atual, mas nunca foi exibida).
- Tudo vindo de `stats/*`, com puxar para atualizar.

### 9.3 Assistidas
- Lista paginada com busca no servidor, filtros (guarnição, risco, bairro, situação da medida) e ordenação.
- **Ficha em abas**: Resumo · Medida protetiva · Endereço e mapa · Visitas (linha do tempo) · Autores vinculados · Dados sensíveis (restrito).
- Alertas visuais: **medida vencida/vencendo**, risco alto, sem visita há X dias, descumprimento recente.
- Ações rápidas: ligar, WhatsApp, abrir rota no Google Maps/Waze, registrar visita.
- Formulário em etapas (hoje com mais de 1.000 linhas em uma tela), com rascunho salvo automaticamente e validação de CPF/telefone/CEP (preenchimento de endereço por CEP).
- Inativação com motivo obrigatório; reativação; **sem exclusão definitiva** para guarnição/gestor.

### 9.4 Autores
- Mesma estrutura da ficha da assistida, com destaque para **situação** (solto, preso, monitorado) e **posse de arma**.
- Linha do tempo de descumprimentos vinculada às visitas.

### 9.5 Vínculos assistida × autor
- Criados dentro da ficha (da assistida ou do autor), não em tela separada.
- Nomes denormalizados: sem consultas N+1.

### 9.6 Visitas
- **Registro em até 3 toques** a partir da agenda: GPS automático, horário automático, situação encontrada (opções rápidas), descumprimento sim/não, observação, fotos opcionais.
- Funciona **offline**: salva na fila local e sincroniza ao voltar o sinal (indicador "pendente de envio").
- Validação de distância: aviso se o GPS estiver a mais de X metros do endereço cadastrado.
- Edição pelo autor da visita nas primeiras 24 h; depois, só gestor.
- Lista com filtros (período, guarnição, descumprimento) e paginação.

### 9.7 Agenda e planejamento
- Gestor monta a agenda por dia e guarnição (arrastar para ordenar, já existe).
- **Sugestão automática de rota** (ordenação por proximidade a partir da base) e sugestão de assistidas prioritárias (risco alto, mais tempo sem visita, medida vencendo).
- Copiar agenda de um dia para outro ou criar agenda recorrente semanal.
- Guarnição vê a agenda do dia com status de cada ponto e botão "Navegar".

### 9.8 Relatório de serviço
- Preenchido automaticamente com visitas, descumprimentos e agenda do dia.
- Efetivo, viatura, KM inicial e final, ocorrências e observações.
- **Exportação em PDF** com cabeçalho institucional, para impressão e assinatura.
- Gestor: consolidação por período (já existe no web) e exportação.

### 9.9 Mapa
- Camadas: assistidas (por risco) e visitas recentes.
- Agrupamento de marcadores (cluster) e mapa de calor de descumprimentos (já existe no web).
- Filtro por guarnição e período.

### 9.10 Administração
- Usuários: convidar, ativar/desativar, mudar perfil e guarnição (via Function, gerando auditoria).
- Configurações: guarnições, listas de opções, versão mínima do app, dias para o alerta "sem visita".
- Consulta da trilha de auditoria.

---

## 10. Botão de pânico e notificações

> **Situação (07/10/2026): o botão de pânico foi um piloto, nunca divulgado às assistidas, e foi descontinuado.** As regras foram fechadas (só gestor/admin leem o histórico; ninguém cria alertas). A versão 2.0 **não** traz o recurso de volta por padrão; esta seção fica como referência caso ele seja retomado.

### 10.0 Desativação completa (Fase 0)
- [ ] Publicar o `firestore.rules` fechado.
- [ ] Tirar do ar o PWA `eva-panico.netlify.app` (desativar o site no Netlify), por limpeza.
- [ ] Desativar todos os documentos de `panic_tokens` (`ativo: false`).
- [ ] Remover a Cloud Function `notificarAlertaPanico` (`firebase functions:delete notificarAlertaPanico --region southamerica-east1`).
- [ ] Exportar o histórico de `alertas_panico` para arquivo seguro, se for necessário guardar, e apagar a coleção (contém nome e GPS de vítimas).
- [ ] Remover do web `PanicLinkCard.tsx` e `AlertasPanicoPage.tsx`; do app, o canal de alarme e o tratamento de pânico em `fcm_service.dart` (manter o FCM para as notificações da seção 10.3).

### 10.1 Fluxo (somente se o recurso for retomado)

```
Assistida (PWA) ──POST──▶ Cloud Function `acionarPanico`
                             ├─ valida token (ativo, não expirado)
                             ├─ limita frequência (rate limit por token)
                             ├─ grava alertas_panico/{id} (status: aberto)
                             └─ envia push para a guarnição responsável
                                + gestores (tópicos FCM)

Policial ──toque──▶ App abre o alerta ──▶ "Assumir ocorrência"
                                         ├─ status: em_atendimento, assumidoPor
                                         └─ demais recebem "assumido por Sd. X"
Encerramento ──▶ status: encerrado + desfecho + vínculo com a visita
```

### 10.2 Itens
- [ ] Trazer o código do PWA `eva-panico` para um repositório da organização (ou para um *monorepo* com os três projetos).
- [ ] Gravação **somente via Cloud Function** (sem escrita anônima direta no Firestore).
- [ ] QR Code gerado **localmente** (biblioteca `qrcode`), sem serviço de terceiros.
- [ ] Token com validade, revogável, e um token ativo por assistida.
- [ ] **Tela de alertas no app** (hoje o app só recebe o push, sem lista nem status).
- [ ] Push enviado por **tópico** (`guarnicao_alfa`, `gestores`) em vez de buscar todos os usuários a cada alerta.
- [ ] Conteúdo da notificação sem dados pessoais na tela bloqueada.
- [ ] Teste mensal do fluxo (alerta de teste marcado como `teste: true`).

### 10.3 Outras notificações
- Medida protetiva vencendo em 15 e em 7 dias (gestor).
- Agenda do dia publicada ou alterada (guarnição).
- Nova versão do app disponível.

---

## 11. Painel web (gestores)

### 11.1 Limpeza imediata
- [ ] Remover `node_modules` do Git e criar `.gitignore`.
- [ ] Mover a configuração do Firebase para variáveis de ambiente (`import.meta.env`) e usar o projeto `-dev` no desenvolvimento.
- [ ] Trocar `xlsx@0.18.5` pela versão atual do SheetJS (distribuída pelo CDN oficial) ou por `exceljs`.
- [ ] Apagar `DashboardPage1` e `MapaPage.tsx` (ou colocá-lo nas rotas).
- [ ] Ativar App Check e MFA.

### 11.2 Evolução
- Mesmo design system do app (tokens compartilhados em um tema MUI).
- Divisão do bundle por rota (`React.lazy`) — mapas e gráficos só carregam quando usados.
- Dashboard lendo `stats/*`.
- Relatórios: por período, por guarnição, por assistida; exportação em PDF e XLSX com registro na auditoria.
- Gestão de usuários e configurações (hoje só existe no app).
- Responsivo para tablet.

---

## 12. Qualidade, testes e observabilidade

| Camada | O que testar | Ferramenta |
|---|---|---|
| Regras do Firestore/Storage | Matriz de acesso da seção 4.2 | Emulator Suite + `@firebase/rules-unit-testing` |
| Modelos e conversores | Serialização, datas, campos opcionais | `flutter_test` |
| Repositories | Consultas com `limit`, paginação | `fake_cloud_firestore` |
| Fluxos principais | Login, registrar visita offline, agenda do dia | testes de widget / `integration_test` |
| Cloud Functions | Pânico, convite, contadores | Emulator + Jest/Mocha |

**CI (GitHub Actions)** em todo *pull request*: `flutter analyze`, `flutter test`, testes de regras, build do APK de release e build do web.

**Observabilidade**: Crashlytics (app), Sentry ou similar (web), Performance Monitoring, alerta de orçamento, painel de leituras por coleção.

**Documentação**: README real (como rodar, ambientes, keystore, deploy), `CHANGELOG.md`, arquitetura e este blueprint mantido atualizado.

---

## 13. Distribuição e atualização do app

- [ ] **Keystore**: localizar o keystore atual, guardar com backup seguro (cofre de senhas da equipe) e documentar. Sem ele não há como atualizar os apps instalados.
- [ ] Versionamento semântico (`2.0.0+N`), com `versionCode` sempre crescente.
- [ ] **Versão mínima obrigatória** (`config/app.versaoMinima`): o app bloqueia o uso e mostra o botão de atualização.
- [ ] Canal de distribuição, por ordem de preferência:
  1. **Google Play — teste fechado** (privado, atualização automática; conta de desenvolvedor com taxa única de US$ 25).
  2. **Firebase App Distribution** (convite por e-mail, aviso de nova versão).
  3. APK direto (situação atual), só como contingência.
- [ ] Notas de versão visíveis no app ("O que há de novo").
- [ ] Rollout gradual: grupo piloto (1 guarnição) → todos.

### Transição da versão 1 para a 2
1. Publicar a versão 1.0.1 (correções de leitura já feitas) **com a verificação de versão mínima**.
2. Aplicar regras com `limit` máximo, que cortam o custo das versões antigas.
3. Lançar a 2.0 para o grupo piloto e coletar retorno.
4. Executar a migração de dados e subir a versão mínima para a 2.0.

---

## 14. Roadmap por fases

### Fase 0 — Emergência (segurança e custo)
- [ ] **Publicar `firestore.rules` corrigido (C0)** e concluir a desativação do pânico (seção 10.0)
- [ ] **Publicar `storage.rules` corrigido (C1)** e testar envio de foto no app e no web
- [ ] Commit e release 1.0.1 com as correções de leitura + versão mínima
- [ ] Desativar autocadastro
- [ ] Alerta de orçamento no Google Cloud
- [ ] Localizar e fazer backup do keystore
- [ ] Limpar o repositório web (`node_modules`, `.gitignore`)

### Fase 1 — Fundação
- [ ] Projeto Firebase `-dev` e *flavors*
- [ ] Nova estrutura de pastas, Riverpod, go_router, freezed
- [ ] Design system (tokens, temas, componentes base)
- [ ] Custom claims + Functions de administração de usuários
- [ ] Regras completas + testes + CI
- [ ] Crashlytics e App Check

### Fase 2 — Dados
- [ ] Novo modelo (seção 5) e Functions de contadores e denormalização
- [ ] Script de migração com dry-run e backup
- [ ] Storage com caminhos privados e miniaturas

### Fase 3 — App 2.0
- [ ] Login, convite, PIN/biometria
- [ ] Painel por perfil
- [ ] Assistidas e autores (ficha em abas, formulário em etapas)
- [ ] Visitas offline em 3 toques
- [ ] Agenda com sugestão de rota
- [ ] Relatório com PDF
- [ ] Mapa com camadas e cluster
- [ ] Piloto com uma guarnição → lançamento geral

### Fase 4 — Painel web 2.0
- [ ] Design system compartilhado
- [ ] Dashboard via `stats`
- [ ] Usuários, configurações, auditoria
- [ ] Relatórios PDF/XLSX

### Fase 5 — Evolução contínua
- [ ] Indicadores de efetividade (reincidência, tempo médio entre visitas, cobertura por bairro)
- [ ] Integrações institucionais (se autorizadas)
- [ ] Revisão trimestral de custo, segurança e LGPD

---

## 15. Decisões em aberto

| # | Pergunta | Recomendação |
|---|---|---|
| D1 | A guarnição pode ver CPF, RG, NIS e histórico das assistidas? | Não por padrão; liberar campo a campo se a operação exigir |
| D2 | Canal de distribuição do app | Google Play em teste fechado |
| D3 | O botão de pânico volta em algum momento? | Não na 2.0; se voltar, seguir o fluxo da seção 10.1 (via Cloud Function) |
| D4 | Por quanto tempo manter dados de assistidas inativas? | Definir com o encarregado de dados da PM |
| D5 | Gerenciamento de estado | Riverpod |
| D6 | Tema padrão | Claro, com escuro opcional |
| D7 | Reescrever do zero ou evoluir o código atual? | **Reescrever a camada de UI e a arquitetura** aproveitando modelos, regras de negócio e fluxos já validados em campo |
| D8 | Monorepo (app + web + functions + regras) ou repositórios separados? | Monorepo, para versionar regras, Functions e clientes juntos |

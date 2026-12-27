# Segurança e autorização — implementação inicial

## Estado

A migration `0002_schema_security_hardening.sql` adiciona a base de autorização e corrige o schema sem reescrever a migration `0001`. Ela ainda não foi executada nem validada contra um projeto Supabase real.

O acesso de `anon` não recebe grants. As tabelas continuam com RLS habilitada. O portal (`portal_client`) não possui políticas e permanece bloqueado.

## Papéis e unidades

- `profiles` contém somente dados de perfil; não armazena autorização.
- `user_roles` guarda papéis separados. Apenas owner pode alterar.
- `user_business_units` guarda vínculo por unidade. Apenas owner pode alterar.
- `has_role(user_id, role)` e `has_bu(user_id, unit)` são funções SECURITY DEFINER com `search_path` vazio e execução concedida apenas a authenticated.
- O signup cria um perfil sem papel. A atribuição inicial de owner exige bootstrap administrativo pelo SQL Editor/serviço seguro do Supabase; não existe promoção automática do primeiro usuário.

## O que está efetivamente liberado nesta primeira versão

| Área | Owner | Operations | Agent | Finance | Manager |
|---|---|---|---|---|---|
| Perfis | Leitura; atualização limitada por grant | Leitura; próprio nome | Leitura; próprio nome | Leitura; próprio nome | Leitura; próprio nome |
| Papéis/unidades | Administração | Próprios | Próprios | Próprios | Próprios |
| Contatos | CRUD | CRUD | Leitura da carteira/criados; criação; sem alteração ainda | Sem acesso operacional | Sem acesso operacional |
| Dados privados de contato | CRUD | CRUD | Sem acesso | Leitura | Sem acesso |
| Imóveis e ofertas | CRUD | CRUD | Leitura sem rascunhos/ofertas ativas | Sem acesso | Ainda não liberado |
| Leads e vínculos | CRUD | CRUD | Lead atribuído: leitura/criação/alteração; vínculo com imóvel: leitura | Sem acesso | Ainda não liberado |
| Contratos | CRUD | CRUD | Leitura pela view sem valores | Sem acesso | Leitura pela view se houver BU |
| Financeiro próprio | Leitura/criação/alteração; sem exclusão | Sem acesso | Sem acesso | CRUD sem exclusão | Leitura por BU |
| Razão de terceiros | Leitura/criação | Leitura | Sem acesso | Leitura/criação | Sem acesso |
| Auditoria | Leitura | Sem acesso | Sem acesso | Leitura | Sem acesso |

A matriz acima é deliberadamente conservadora. As permissões completas de Manager por BU e parte das permissões de Agent/Operations ainda precisam ser finalizadas e testadas antes de atribuir esses papéis em produção. A configuração mínima recomendada continua sendo um owner e um operations.

## Proteções financeiras e trilha

- `financial_entries.competence_month` é obrigatório para novos lançamentos e deve ser o primeiro dia do mês.
- Linhas históricas ficam com competência nula até revisão humana. Não se presume competência a partir de `due_date`.
- Consistência de pagamento: status `paid` exige `paid_at`; status diferente de `paid` exige `paid_at` nulo.
- `third_party_ledger.direction`: `credit` aumenta a obrigação de repasse; `debit` reduz. Linhas antigas de `adjustment` ficam sem direção até revisão; novos lançamentos exigem direção.
- Não há UPDATE/DELETE concedido em `third_party_ledger`; correções devem ser novos lançamentos.
- `financial_entries` não concede DELETE; cancelamento usa status `cancelled`.
- Triggers gravam snapshots `old_data` e `new_data` em `audit_log`. O app não deve inserir auditoria manualmente.
- `contact_private` separa documento e notas da tabela de contatos. Agent não recebe acesso a essa tabela.
- `agent_contracts` é uma view de leitura que omite valores financeiros; `contracts_internal` expõe os valores apenas a Owner/Operations/Finance. A tabela base `contracts` não concede SELECT direto a authenticated. Owner/Operations/Finance consultam `contracts_internal`; Agent/Manager usam `agent_contracts`, sem valores.

## Aplicação e bootstrap

1. Fazer backup do banco antes de aplicar.
2. Aplicar migrations em ambiente Supabase de desenvolvimento, na ordem.
3. Criar o primeiro owner pelo SQL Editor usando uma sessão administrativa segura, substituindo o UUID pelo ID real do usuário:
   ```sql
   insert into public.user_roles(user_id, role)
   values ('UUID-DO-USUARIO', 'owner');
   ```
4. Criar o vínculo de unidade do usuário operations/manager quando aplicável.
5. Nunca inserir dados pessoais reais em repositório público ou em ambientes sem controles de acesso.

## Testes obrigatórios antes de produção

- Testar cada tabela com sessão authenticated para owner, operations, agent, finance e manager.
- Testes negativos: agent lendo `financial_entries`; usuário alterando o próprio papel; agent lendo lead não atribuído; qualquer papel alterando/excluindo `third_party_ledger`; anon consultando qualquer tabela.
- Confirmar que agent recebe valores nulos na view de contratos e não consegue SELECT na tabela base.
- Tentar criar perfil sem papel e confirmar que signup cria perfil, mas não concede autorização.
- Validar soma de `ownership_percent` sob inserções concorrentes.
- Validar triggers de auditoria para INSERT/UPDATE/DELETE e snapshots.
- Validar consistência de status/pagamento e exigência de competência/direção nos novos lançamentos.
- Conciliar a DRE usando somente `financial_entries`; nunca somar `third_party_ledger` como receita própria.

## Limitações conhecidas a resolver antes de produção

- A migration foi revisada estaticamente, mas não foi executada em banco; constraints podem revelar dados legados inconsistentes.
- A atribuição inicial de owner é manual e administrativa.
- O modelo de acesso completo para Manager por BU e permissões de edição de Agent ainda não está concluído; Agent não altera vínculos lead-imóvel nesta versão.
- A view de contratos é de leitura. Fluxos de alteração de contrato devem usar operações internas com RLS, sem expor valores ao Agent.
- O vínculo `contacts.user_id` foi criado, mas nenhuma política de portal o utiliza nesta fase.
- A soma de propriedade é protegida por trigger; ainda precisa de teste concorrente no Postgres real.
- Antes de produção, criar testes automatizados (pgTAP ou SQL de integração) e validar o comportamento com usuários reais de cada papel.

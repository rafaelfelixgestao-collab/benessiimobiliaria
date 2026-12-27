# Regras financeiras essenciais

1. Separar competência e caixa: DRE gerencial por competência não é o mesmo que fluxo de caixa por liquidação.
2. Receita da imobiliária inclui taxas de administração, comissões e serviços próprios efetivamente devidos.
3. Aluguel recebido em nome do locador, caução e outros valores de terceiros são obrigações/passivos de repasse, não faturamento próprio.
4. Demonstrar receitas, custos diretos, despesas operacionais e resultado por BU e consolidado.
5. Cancelamentos, estornos e inadimplência precisam de trilha de auditoria e conciliação.
6. Validar plano de contas e critérios fiscais/contábeis com a contabilidade da empresa antes de usar como DRE oficial.


## Regras de implementação no banco

- `financial_entries.competence_month` registra o primeiro dia do mês de competência; não deve ser inferido de `due_date`.
- O fluxo de caixa considera somente lançamentos liquidados (`paid_at`), enquanto a DRE gerencial usa competência.
- Um lançamento próprio marcado como `paid` exige `paid_at`; qualquer outro status exige `paid_at` nulo.
- `third_party_ledger.direction = 'credit'` aumenta o saldo devido ao terceiro; `debit` reduz. Ajustes exigem direção explícita.
- O razão de terceiros é append-only para usuários da aplicação: não se atualiza nem exclui; correções são novos lançamentos.
- Cancelamentos de lançamentos próprios usam `status = 'cancelled'`, sem exclusão física.
- Triggers registram valores anteriores e posteriores em `audit_log`.
- O razão de terceiros não integra receita, despesa ou resultado da imobiliária.

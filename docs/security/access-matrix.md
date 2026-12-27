# Matriz de acesso — proposta inicial

| Perfil | Workspace interno | Dados operacionais | Financeiro | Portal |
|---|---|---|---|---|
| Owner | Total | Total | Total | Administração |
| Manager | Conforme BU | Gerencia equipes/BU | Indicadores e lançamentos autorizados | Não |
| Agent | CRM e carteira atribuída | Leads, visitas e imóveis autorizados | Sem acesso a dados financeiros sensíveis | Não |
| Operations | Operação | Cadastros, contratos e documentos autorizados | Consulta operacional limitada | Não |
| Finance | Financeiro | Consulta necessária | Lançamentos, conciliação e relatórios | Não |
| Portal client | Não | Apenas registros vinculados ao próprio contato | Extratos próprios quando aplicável | Sim |

Esta tabela é uma proposta funcional, não uma política executável. Traduzir em claims/policies RLS, validar cenários de acesso cruzado e executar testes negativos antes de produção.


## Implementação inicial

A migration `0002_schema_security_hardening.sql` implementa uma versão conservadora da autorização. A documentação operacional em [authorization-implementation.md](./authorization-implementation.md) distingue permissões liberadas, permissões ainda bloqueadas e testes obrigatórios. A matriz acima continua sendo a intenção funcional completa, não uma declaração de que todos os perfis já estão liberados.

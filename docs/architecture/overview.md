# Arquitetura da plataforma

## Camadas
- **Web interna:** workspace da equipe com CRM, pipeline, carteira, contratos, financeiro e relatórios.
- **Portais externos:** áreas autenticadas e segregadas para locadores, locatários, compradores e vendedores.
- **Serviços:** regras de negócio, validação, integrações, notificações e trilha de auditoria.
- **Dados:** PostgreSQL/Supabase como fonte única da verdade; Storage para documentos com políticas privadas.

## Princípio de cadastro único
Pessoa é cadastrada uma vez em `contacts` e pode acumular papéis via `contact_roles`. Imóvel é único em `properties`; anúncios/ofertas e contratos referenciam o mesmo imóvel. O CRM registra interesse e histórico sem replicar o cadastro.

## Unidades de negócio
- `rental_management`: administração de locações.
- `sales_brokerage`: intermediação de compra e venda.
Cada registro operacional possui BU. Dashboards filtram por BU ou consolidam, sem misturar classificação contábil.

## Segurança
Autenticação Supabase; perfis internos e papéis de portal; RLS obrigatória; documentos privados; menor privilégio; auditoria de operações sensíveis. As políticas RLS devem ser testadas com usuários de cada papel antes da entrada em produção.

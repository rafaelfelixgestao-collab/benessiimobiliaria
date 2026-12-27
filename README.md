# Benessi Imobiliária — Plataforma de Gestão

Plataforma integrada para operação imobiliária, com CRM, imóveis, locações, intermediação de compra e venda, financeiro gerencial e portais de relacionamento.

## Unidades de negócio
- `rental_management`: administração de locações.
- `sales_brokerage`: intermediação de compra e venda.

## Stack inicial
Next.js App Router, React, TypeScript, Tailwind CSS, Supabase (PostgreSQL, Auth e Storage), Zod e Recharts.

## Princípios
- Cadastro único de pessoas e imóveis; relações e operações não duplicam registros.
- Segregação por unidade de negócio com consolidação executiva.
- Controle de acesso por perfil e políticas RLS no banco.
- Valores de terceiros sob administração não são receita da imobiliária.
- Dados demonstrativos são fictícios e identificados como demonstração.

## Desenvolvimento
1. Copie `.env.example` para `.env.local` e preencha as credenciais do projeto Supabase.
2. Execute `npm install`.
3. Execute `npm run dev`.

Consulte `docs/` para arquitetura, modelo de dados e regras de negócio. Não use dados reais de clientes em ambientes de demonstração.

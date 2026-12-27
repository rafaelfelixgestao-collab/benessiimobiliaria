-- Benessi Imobiliária: modelo inicial relacional.
-- Aplicar em projeto Supabase novo; revisar com responsável técnico antes de produção.
create extension if not exists pgcrypto;

create type public.business_unit as enum ('rental_management', 'sales_brokerage');
create type public.contact_role as enum ('landlord', 'tenant', 'buyer', 'seller', 'lead', 'supplier', 'team');
create type public.lead_stage as enum ('new', 'qualification', 'visit', 'proposal', 'negotiation', 'won', 'lost');
create type public.property_status as enum ('draft', 'available', 'reserved', 'under_contract', 'inactive');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'staff' check (role in ('owner','manager','agent','operations','finance','portal_client')),
  created_at timestamptz not null default now()
);

create table public.contacts (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  email text,
  phone text,
  document_ref text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index contacts_email_unique on public.contacts (lower(email)) where email is not null;

create table public.contact_roles (
  contact_id uuid not null references public.contacts(id) on delete cascade,
  role public.contact_role not null,
  primary key (contact_id, role)
);

create table public.properties (
  id uuid primary key default gen_random_uuid(),
  internal_code text not null unique,
  title text not null,
  description text,
  property_type text not null,
  status public.property_status not null default 'draft',
  address_line text,
  neighborhood text,
  city text,
  state char(2),
  postal_code text,
  bedrooms smallint,
  bathrooms smallint,
  parking_spaces smallint,
  area_m2 numeric(12,2),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.property_owners (
  property_id uuid not null references public.properties(id) on delete cascade,
  contact_id uuid not null references public.contacts(id),
  ownership_percent numeric(5,2) not null default 100 check (ownership_percent > 0 and ownership_percent <= 100),
  primary key (property_id, contact_id)
);

create table public.property_offers (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id),
  business_unit public.business_unit not null,
  purpose text not null check (purpose in ('rental','sale')),
  asking_amount numeric(14,2) not null check (asking_amount >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  check ((business_unit = 'rental_management' and purpose = 'rental') or (business_unit = 'sales_brokerage' and purpose = 'sale'))
);

create table public.leads (
  id uuid primary key default gen_random_uuid(),
  contact_id uuid not null references public.contacts(id),
  business_unit public.business_unit not null,
  stage public.lead_stage not null default 'new',
  assigned_to uuid references public.profiles(id),
  source text,
  next_action_at timestamptz,
  estimated_value numeric(14,2),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.lead_properties (
  lead_id uuid not null references public.leads(id) on delete cascade,
  property_id uuid not null references public.properties(id),
  primary key (lead_id, property_id)
);

create table public.contracts (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id),
  business_unit public.business_unit not null,
  contract_type text not null check (contract_type in ('rental','sale')),
  status text not null default 'draft',
  start_date date,
  end_date date,
  gross_amount numeric(14,2) not null default 0,
  commission_amount numeric(14,2) not null default 0,
  created_at timestamptz not null default now()
);

create table public.contract_parties (
  contract_id uuid not null references public.contracts(id) on delete cascade,
  contact_id uuid not null references public.contacts(id),
  party_role text not null check (party_role in ('landlord','tenant','buyer','seller','broker')),
  primary key (contract_id, contact_id, party_role)
);

-- Lançamentos próprios da imobiliária. Repasse de aluguel e caução de terceiros
-- devem ser registrados em subledger de terceiros, nunca como receita própria.
create table public.financial_entries (
  id uuid primary key default gen_random_uuid(),
  business_unit public.business_unit not null,
  entry_type text not null check (entry_type in ('income','expense')),
  category text not null,
  description text not null,
  amount numeric(14,2) not null check (amount > 0),
  due_date date not null,
  paid_at date,
  status text not null default 'pending' check (status in ('pending','paid','overdue','cancelled')),
  contract_id uuid references public.contracts(id),
  created_at timestamptz not null default now()
);

create table public.third_party_ledger (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id),
  contract_id uuid references public.contracts(id),
  contact_id uuid not null references public.contacts(id),
  entry_type text not null check (entry_type in ('rent_received','owner_payout','deposit','adjustment')),
  amount numeric(14,2) not null check (amount > 0),
  reference_month date,
  occurred_at timestamptz not null default now(),
  notes text
);

create table public.audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id),
  table_name text not null,
  record_id uuid,
  action text not null,
  created_at timestamptz not null default now()
);

-- RLS habilitada por padrão. Políticas específicas por papel e portal serão adicionadas
-- em migration própria após definição formal da matriz de permissões.
alter table public.profiles enable row level security;
alter table public.contacts enable row level security;
alter table public.contact_roles enable row level security;
alter table public.properties enable row level security;
alter table public.property_owners enable row level security;
alter table public.property_offers enable row level security;
alter table public.leads enable row level security;
alter table public.lead_properties enable row level security;
alter table public.contracts enable row level security;
alter table public.contract_parties enable row level security;
alter table public.financial_entries enable row level security;
alter table public.third_party_ledger enable row level security;
alter table public.audit_log enable row level security;

-- Sem políticas permissivas nesta primeira migration: acesso bloqueado até a
-- implementação e validação da matriz de autorização. Nunca desabilitar RLS em produção.

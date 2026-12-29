-- Benessi Imobiliária — hardening incremental do schema e autorização.
-- Não reescreve 0001: migrations já aplicadas são imutáveis.
-- Portal_client permanece sem políticas nesta fase.
begin;

-- 1) Papéis separados dos dados editáveis do perfil.
alter table public.profiles alter column role drop default;
alter table public.profiles drop column role;
create table public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','manager','agent','operations','finance','portal_client')),
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  primary key (user_id, role)
);
create table public.user_business_units (
  user_id uuid not null references auth.users(id) on delete cascade,
  business_unit public.business_unit not null,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id),
  primary key (user_id, business_unit)
);

-- Criação automática do perfil básico no signup; papel é atribuído separadamente pelo owner.
create or replace function public.handle_new_auth_user()
returns trigger language plpgsql security definer set search_path = ''
as $
begin
  insert into public.profiles(id, full_name)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data ->> 'full_name',''), nullif(new.email,''), 'Novo usuário')
  )
  on conflict (id) do nothing;
  return new;
end;
$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

-- 2) Vínculos de identidade e autoria.
alter table public.contacts add column user_id uuid unique references auth.users(id) on delete set null;
alter table public.contacts add column created_by uuid references auth.users(id);
alter table public.contact_roles add column created_by uuid references auth.users(id);
alter table public.properties add column created_by uuid references auth.users(id);
alter table public.property_owners add column created_by uuid references auth.users(id);
alter table public.property_offers add column created_by uuid references auth.users(id);
alter table public.leads add column created_by uuid references auth.users(id);
alter table public.lead_properties add column created_by uuid references auth.users(id);
alter table public.contracts add column created_by uuid references auth.users(id);
alter table public.contract_parties add column created_by uuid references auth.users(id);
alter table public.financial_entries add column created_by uuid references auth.users(id);
alter table public.third_party_ledger add column created_by uuid references auth.users(id);

-- Dados pessoais e observações internas saem da tabela operacional.
create table public.contact_private (
  contact_id uuid primary key references public.contacts(id) on delete cascade,
  document_ref text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
insert into public.contact_private(contact_id, document_ref, notes)
select id, document_ref, notes from public.contacts
where document_ref is not null or notes is not null;
alter table public.contacts drop column document_ref;
alter table public.contacts drop column notes;

-- Preenche autoria no banco e impede que o cliente falsifique created_by.
create or replace function public.set_created_by()
returns trigger language plpgsql set search_path = ''
as $
begin
  if tg_op = 'INSERT' then
    if auth.uid() is not null then
      new.created_by := auth.uid();
    end if;
  else
    new.created_by := old.created_by;
  end if;
  return new;
end;
$;
create trigger user_roles_set_created_by before insert or update on public.user_roles
for each row execute function public.set_created_by();
create trigger user_business_units_set_created_by before insert or update on public.user_business_units
for each row execute function public.set_created_by();
create trigger contacts_set_created_by before insert or update on public.contacts
for each row execute function public.set_created_by();
create trigger contact_roles_set_created_by before insert or update on public.contact_roles
for each row execute function public.set_created_by();
create trigger properties_set_created_by before insert or update on public.properties
for each row execute function public.set_created_by();
create trigger property_owners_set_created_by before insert or update on public.property_owners
for each row execute function public.set_created_by();
create trigger property_offers_set_created_by before insert or update on public.property_offers
for each row execute function public.set_created_by();
create trigger leads_set_created_by before insert or update on public.leads
for each row execute function public.set_created_by();
create trigger lead_properties_set_created_by before insert or update on public.lead_properties
for each row execute function public.set_created_by();
create trigger contracts_set_created_by before insert or update on public.contracts
for each row execute function public.set_created_by();
create trigger contract_parties_set_created_by before insert or update on public.contract_parties
for each row execute function public.set_created_by();
create trigger financial_entries_set_created_by before insert or update on public.financial_entries
for each row execute function public.set_created_by();
create trigger third_party_ledger_set_created_by before insert or update on public.third_party_ledger
for each row execute function public.set_created_by();

-- 3) Integridade financeira e competência.
alter table public.financial_entries
  add column competence_month date;
-- Não inferir competência histórica a partir do vencimento: são conceitos distintos.
-- Linhas antigas ficam NULL até revisão contábil; novos lançamentos exigem competência.
create or replace function public.require_financial_competence()
returns trigger language plpgsql set search_path = ''
as $
begin
  if new.competence_month is null then
    raise exception 'Informe competence_month (primeiro dia do mês de competência)';
  end if;
  if extract(day from new.competence_month) <> 1 then
    raise exception 'competence_month deve ser o primeiro dia do mês';
  end if;
  return new;
end;
$;
create trigger financial_entries_require_competence
before insert or update on public.financial_entries
for each row execute function public.require_financial_competence();
alter table public.financial_entries
  add constraint financial_entries_payment_consistency
  check (
    (status = 'paid' and paid_at is not null)
    or (status <> 'paid' and paid_at is null)
  );

-- 4) Direção inequívoca no razão de terceiros: crédito aumenta obrigação,
-- débito reduz obrigação. Valores permanecem positivos.
alter table public.third_party_ledger
  add column direction text;
update public.third_party_ledger
set direction = case
  when entry_type in ('rent_received','deposit') then 'credit'
  when entry_type = 'owner_payout' then 'debit'
  else null
end;
alter table public.third_party_ledger
  add constraint third_party_ledger_direction_check
  check (direction in ('credit','debit') or direction is null);
create or replace function public.require_third_party_direction()
returns trigger language plpgsql set search_path = ''
as $
begin
  if new.direction is null then
    raise exception 'Informe direction: credit aumenta o saldo devido; debit reduz o saldo devido';
  end if;
  return new;
end;
$;
create trigger third_party_ledger_require_direction
before insert or update on public.third_party_ledger
for each row execute function public.require_third_party_direction();

-- 5) Status e unidade/tipo de contrato deixam de ser texto livre/combinações inválidas.
alter table public.contracts
  add constraint contracts_unit_type_consistency
  check (
    (business_unit = 'rental_management' and contract_type = 'rental')
    or (business_unit = 'sales_brokerage' and contract_type = 'sale')
  );
alter table public.contracts
  add constraint contracts_status_check
  check (status in ('draft','pending_signature','active','completed','terminated','cancelled'));

-- 6) Atualização automática de updated_at.
create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
create trigger contacts_set_updated_at before update on public.contacts
for each row execute function public.set_updated_at();
create trigger contact_private_set_updated_at before update on public.contact_private
for each row execute function public.set_updated_at();
create trigger properties_set_updated_at before update on public.properties
for each row execute function public.set_updated_at();
create trigger leads_set_updated_at before update on public.leads
for each row execute function public.set_updated_at();

-- 7) Soma de participação societária/propriedade limitada a 100%, serializada por imóvel.
create or replace function public.check_property_ownership_total()
returns trigger language plpgsql set search_path = ''
as $$
declare
  v_property_id uuid;
  v_total numeric(7,2);
begin
  v_property_id := coalesce(new.property_id, old.property_id);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_property_id::text, 0));
  select coalesce(sum(ownership_percent), 0) into v_total
  from public.property_owners
  where property_id = v_property_id
    and not (tg_op = 'UPDATE' and contact_id = old.contact_id);
  if tg_op <> 'DELETE' then
    v_total := v_total + new.ownership_percent;
  end if;
  if v_total > 100 then
    raise exception 'A soma das participações do imóvel % não pode exceder 100%%', v_property_id;
  end if;
  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;
create trigger property_owners_total_guard
before insert or update or delete on public.property_owners
for each row execute function public.check_property_ownership_total();

-- 8) Auditoria automática com snapshot anterior e posterior.
alter table public.audit_log
  add column old_data jsonb,
  add column new_data jsonb,
  add column transaction_id bigint;
create or replace function public.write_audit_log()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_row jsonb;
  v_id uuid;
begin
  if tg_op = 'DELETE' then
    v_row := to_jsonb(old);
  else
    v_row := to_jsonb(new);
  end if;
  v_id := nullif(v_row ->> 'id','')::uuid;
  insert into public.audit_log(actor_id, table_name, record_id, action, old_data, new_data, transaction_id)
  values (
    auth.uid(), tg_table_schema || '.' || tg_table_name, v_id, tg_op,
    case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) else null end,
    case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) else null end,
    txid_current()
  );
  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;
create trigger audit_contacts after insert or update or delete on public.contacts
for each row execute function public.write_audit_log();
create trigger audit_contact_private after insert or update or delete on public.contact_private
for each row execute function public.write_audit_log();
create trigger audit_properties after insert or update or delete on public.properties
for each row execute function public.write_audit_log();
create trigger audit_property_owners after insert or update or delete on public.property_owners
for each row execute function public.write_audit_log();
create trigger audit_property_offers after insert or update or delete on public.property_offers
for each row execute function public.write_audit_log();
create trigger audit_leads after insert or update or delete on public.leads
for each row execute function public.write_audit_log();
create trigger audit_contracts after insert or update or delete on public.contracts
for each row execute function public.write_audit_log();
create trigger audit_financial_entries after insert or update or delete on public.financial_entries
for each row execute function public.write_audit_log();
create trigger audit_third_party_ledger after insert or update or delete on public.third_party_ledger
for each row execute function public.write_audit_log();

-- 9) Funções auxiliares sem recursão RLS.
create or replace function public.has_role(p_user_id uuid, p_role text)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles ur
    where ur.user_id = p_user_id and ur.role = p_role
  );
$$;
create or replace function public.has_bu(p_user_id uuid, p_unit public.business_unit)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.user_business_units ubu
    where ubu.user_id = p_user_id and ubu.business_unit = p_unit
  );
$$;
revoke all on function public.has_role(uuid,text) from public, anon;
revoke all on function public.has_bu(uuid,public.business_unit) from public, anon;
grant execute on function public.has_role(uuid,text) to authenticated;
grant execute on function public.has_bu(uuid,public.business_unit) to authenticated;

-- 10) Índices para FKs e consultas por unidade/relacionamento.
create index if not exists leads_assigned_to_idx on public.leads(assigned_to);
create index if not exists leads_contact_id_idx on public.leads(contact_id);
create index if not exists contracts_property_id_idx on public.contracts(property_id);
create index if not exists contracts_business_unit_idx on public.contracts(business_unit);
create index if not exists contract_parties_contact_id_idx on public.contract_parties(contact_id);
create index if not exists property_owners_contact_id_idx on public.property_owners(contact_id);
create index if not exists property_offers_property_id_idx on public.property_offers(property_id);
create index if not exists lead_properties_property_id_idx on public.lead_properties(property_id);
create index if not exists third_party_ledger_contact_id_idx on public.third_party_ledger(contact_id);
create index if not exists third_party_ledger_property_id_idx on public.third_party_ledger(property_id);
create index if not exists third_party_ledger_contract_id_idx on public.third_party_ledger(contract_id);
create index if not exists financial_entries_contract_id_idx on public.financial_entries(contract_id);
create index if not exists financial_entries_competence_idx on public.financial_entries(competence_month);
create index if not exists audit_log_actor_created_idx on public.audit_log(actor_id, created_at desc);

-- 11) Grants explícitos. Sem grant para anon; RLS continua habilitada.
revoke all on all tables in schema public from anon, authenticated;
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.user_roles, public.user_business_units to authenticated;
grant select, insert, update, delete on public.contacts, public.contact_roles,
  public.properties, public.property_owners, public.property_offers,
  public.leads, public.lead_properties, public.contract_parties to authenticated;
grant insert, update, delete on public.contracts to authenticated;
revoke select on public.contracts from authenticated;
grant select, insert, update on public.financial_entries to authenticated;
grant select, insert on public.third_party_ledger to authenticated;
grant select on public.audit_log to authenticated;
grant select, insert, update, delete on public.contact_private to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- 12) RLS nas novas tabelas e baseline deny-by-default nas tabelas antigas.
alter table public.user_roles enable row level security;
alter table public.user_business_units enable row level security;
alter table public.contact_private enable row level security;

-- O owner administra papéis e unidades; cada usuário consulta apenas seus vínculos.
create policy user_roles_owner_all on public.user_roles
for all to authenticated
using (public.has_role(auth.uid(),'owner'))
with check (public.has_role(auth.uid(),'owner'));
create policy user_roles_self_read on public.user_roles
for select to authenticated using (user_id = auth.uid());
create policy user_business_units_owner_all on public.user_business_units
for all to authenticated
using (public.has_role(auth.uid(),'owner'))
with check (public.has_role(auth.uid(),'owner'));
create policy user_business_units_self_read on public.user_business_units
for select to authenticated using (user_id = auth.uid());

-- Perfil: usuário altera apenas nome; owner pode administrar perfis.
revoke insert, update, delete on public.profiles from authenticated;
grant select on public.profiles to authenticated;
grant update(full_name) on public.profiles to authenticated;
create policy profiles_read_authenticated on public.profiles
for select to authenticated using (true);
create policy profiles_update_self on public.profiles
for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
create policy profiles_owner_all on public.profiles
for all to authenticated using (public.has_role(auth.uid(),'owner'))
with check (public.has_role(auth.uid(),'owner'));

-- Políticas operacionais mínimas para os dois perfis de implantação inicial.
create policy contacts_owner_all on public.contacts for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy contacts_operations_all on public.contacts for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy contacts_agent_read on public.contacts for select to authenticated
using (
  public.has_role(auth.uid(),'agent') and (
    created_by = auth.uid()
    or exists (select 1 from public.leads l where l.contact_id = contacts.id and l.assigned_to = auth.uid())
  )
);
create policy contacts_agent_insert on public.contacts for insert to authenticated
with check (public.has_role(auth.uid(),'agent') and created_by = auth.uid());
create policy contacts_agent_update_own on public.contacts for update to authenticated
using (public.has_role(auth.uid(),'agent') and created_by = auth.uid())
with check (public.has_role(auth.uid(),'agent') and created_by = auth.uid());
create policy contacts_finance_read on public.contacts for select to authenticated
using (public.has_role(auth.uid(),'finance'));

create policy contact_roles_owner_all on public.contact_roles for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy contact_roles_operations_all on public.contact_roles for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy contact_roles_agent_read on public.contact_roles for select to authenticated
using (public.has_role(auth.uid(),'agent') and exists (
  select 1 from public.contacts c where c.id = contact_roles.contact_id
));
create policy contact_roles_finance_read on public.contact_roles for select to authenticated
using (public.has_role(auth.uid(),'finance'));

create policy properties_owner_all on public.properties for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy properties_operations_all on public.properties for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy properties_agent_read on public.properties for select to authenticated
using (public.has_role(auth.uid(),'agent') and status <> 'draft');
create policy properties_finance_read on public.properties for select to authenticated
using (public.has_role(auth.uid(),'finance'));

create policy property_owners_owner_all on public.property_owners for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy property_owners_operations_all on public.property_owners for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));

create policy property_offers_owner_all on public.property_offers for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy property_offers_operations_all on public.property_offers for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy property_offers_agent_read on public.property_offers for select to authenticated
using (public.has_role(auth.uid(),'agent') and active);

create policy leads_owner_all on public.leads for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy leads_operations_all on public.leads for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy leads_agent_read on public.leads for select to authenticated
using (public.has_role(auth.uid(),'agent') and assigned_to = auth.uid());
create policy leads_agent_insert on public.leads for insert to authenticated
with check (public.has_role(auth.uid(),'agent') and assigned_to = auth.uid() and created_by = auth.uid());
create policy leads_agent_update on public.leads for update to authenticated
using (public.has_role(auth.uid(),'agent') and assigned_to = auth.uid())
with check (public.has_role(auth.uid(),'agent') and assigned_to = auth.uid());

create policy lead_properties_owner_all on public.lead_properties for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy lead_properties_operations_all on public.lead_properties for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy lead_properties_agent_read on public.lead_properties for select to authenticated
using (public.has_role(auth.uid(),'agent') and exists (
  select 1 from public.leads l where l.id = lead_properties.lead_id and l.assigned_to = auth.uid()
));

create policy contracts_owner_all on public.contracts for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy contracts_operations_all on public.contracts for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
-- O acesso do agent a contratos ocorre pela view abaixo, que mascara valores.
-- Evita também recursão entre policies de contracts e contract_parties.


create policy contract_parties_owner_all on public.contract_parties for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy contract_parties_operations_all on public.contract_parties for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
-- Agent não consulta contract_parties diretamente; a view controlada expõe somente o necessário.


create policy financial_owner_all on public.financial_entries for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy financial_finance_all on public.financial_entries for all to authenticated
using (public.has_role(auth.uid(),'finance')) with check (public.has_role(auth.uid(),'finance'));
create policy financial_manager_read on public.financial_entries for select to authenticated
using (public.has_role(auth.uid(),'manager') and public.has_bu(auth.uid(),business_unit));

create policy third_party_owner_select_insert on public.third_party_ledger for select to authenticated
using (public.has_role(auth.uid(),'owner'));
create policy third_party_owner_insert on public.third_party_ledger for insert to authenticated
with check (public.has_role(auth.uid(),'owner'));
create policy third_party_finance_select_insert on public.third_party_ledger for select to authenticated
using (public.has_role(auth.uid(),'finance'));
create policy third_party_finance_insert on public.third_party_ledger for insert to authenticated
with check (public.has_role(auth.uid(),'finance'));
create policy third_party_operations_read on public.third_party_ledger for select to authenticated
using (public.has_role(auth.uid(),'operations'));

create policy audit_owner_read on public.audit_log for select to authenticated
using (public.has_role(auth.uid(),'owner'));
create policy audit_finance_read on public.audit_log for select to authenticated
using (public.has_role(auth.uid(),'finance'));

create policy contact_private_owner_all on public.contact_private for all to authenticated
using (public.has_role(auth.uid(),'owner')) with check (public.has_role(auth.uid(),'owner'));
create policy contact_private_operations_all on public.contact_private for all to authenticated
using (public.has_role(auth.uid(),'operations')) with check (public.has_role(auth.uid(),'operations'));
create policy contact_private_finance_read on public.contact_private for select to authenticated
using (public.has_role(auth.uid(),'finance'));

-- View de contratos para agent: valores financeiros sempre ocultos.
create or replace view public.agent_contracts
with (security_barrier = true)
as
select c.id, c.property_id, c.business_unit, c.contract_type, c.status,
       c.start_date, c.end_date, c.created_at,
       null::numeric(14,2) as gross_amount,
       null::numeric(14,2) as commission_amount
from public.contracts c
where (
    public.has_role(auth.uid(),'owner')
    or public.has_role(auth.uid(),'operations')
    or public.has_role(auth.uid(),'finance')
    or (public.has_role(auth.uid(),'manager') and public.has_bu(auth.uid(), c.business_unit))
    or (public.has_role(auth.uid(),'agent') and exists (
    select 1
    from public.leads l
    join public.contract_parties cp on cp.contract_id = c.id
    where l.assigned_to = auth.uid()
      and l.stage = 'won'
      and cp.contact_id = l.contact_id
    ))
  );
revoke all on public.agent_contracts from anon, authenticated;
grant select on public.agent_contracts to authenticated;

-- Visão com valores somente para papéis internos autorizados.
create or replace view public.contracts_internal
with (security_barrier = true)
as
select c.*
from public.contracts c
where public.has_role(auth.uid(),'owner')
   or public.has_role(auth.uid(),'operations')
   or public.has_role(auth.uid(),'finance');
revoke all on public.contracts_internal from anon, authenticated;
grant select on public.contracts_internal to authenticated;

-- Sem política portal_client: permanece sem acesso nesta fase.
commit;

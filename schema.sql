-- Domowe finanse – schemat bazy dla Supabase
-- Uruchom raz: Supabase -> SQL Editor -> New query -> wklej całość -> Run.
-- PRZED uruchomieniem zamień ZMIEN_NA_SWOJ_EMAIL@example.com na adres, którym się logujesz.

create table if not exists expenses (
  id uuid primary key default gen_random_uuid(),
  date date not null,
  amount numeric(12,2) not null,
  category text not null,
  description text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists expenses_date_idx on expenses (date);

create table if not exists month_plans (
  id uuid primary key default gen_random_uuid(),
  month date not null,               -- zawsze 1. dzień miesiąca
  category text not null,
  planned numeric(12,2) not null,
  unique (month, category)
);

create table if not exists electricity_readings (
  id uuid primary key default gen_random_uuid(),
  date date not null unique,
  day_kwh numeric(12,2) not null,    -- stan licznika, taryfa dzienna
  night_kwh numeric(12,2) not null,  -- stan licznika, taryfa nocna
  months int not null default 1,     -- ile miesięcy obejmuje okres (opłaty stałe)
  day_used numeric(12,2),            -- ręczne zużycie (np. po wymianie licznika)
  night_used numeric(12,2),
  created_at timestamptz not null default now()
);

create table if not exists tariffs (
  id uuid primary key default gen_random_uuid(),
  valid_from date not null unique,
  price_day numeric(10,4) not null,
  price_night numeric(10,4) not null,
  fixed_fee numeric(10,4) not null default 0,    -- suma opłat stałych za miesiąc
  per_kwh_fee numeric(10,4) not null default 0,  -- suma opłat doliczanych do każdej kWh
  note text not null default ''
);

create table if not exists construction (
  id uuid primary key default gen_random_uuid(),
  date date not null,
  amount numeric(12,2) not null,
  description text not null,
  stage text not null default '',
  created_at timestamptz not null default now()
);

-- Dostęp tylko dla Twojego konta (nawet gdyby ktoś założył inne konto w Supabase).
do $$
declare t text;
begin
  foreach t in array array['expenses','month_plans','electricity_readings','tariffs','construction'] loop
    execute format('alter table %I enable row level security', t);
    execute format('drop policy if exists "tylko wlasciciel" on %I', t);
    execute format($p$create policy "tylko wlasciciel" on %I for all to authenticated
      using ((auth.jwt() ->> 'email') = 'dachnus@o2.pl')
      with check ((auth.jwt() ->> 'email') = 'dachnus@o2.pl')$p$, t);
  end loop;
end $$;

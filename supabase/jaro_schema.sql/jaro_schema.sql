-- jaro.sim9.kr Supabase 스키마 (프로젝트 vxthhdcyttrzbqwequhn)
-- 이 파일만 jaro_* 테이블을 만든다. 기존 esim_plans / orders / users 테이블은
-- 일절 건드리지 않는다. DROP, ALTER, DELETE 문이 없다. CREATE TABLE IF NOT EXISTS만 사용한다.
-- 실행: Supabase 대시보드 > SQL Editor에 이 파일 내용을 붙여넣어 실행한다.

create table if not exists public.jaro_clinics (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  name_ja text,
  region text not null,
  city text,
  clinic_type text not null default 'offline' check (clinic_type in ('offline','online')),
  created_at timestamptz not null default now()
);

create table if not exists public.jaro_clinic_sources (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.jaro_clinics(id) on delete cascade,
  source_name text not null,
  source_url text,
  source_date date,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.jaro_clinic_prices (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.jaro_clinics(id) on delete cascade,
  source_id uuid references public.jaro_clinic_sources(id) on delete set null,
  dose_mg numeric(4,1) not null,
  pens int not null default 4,
  price_jpy int not null check (price_jpy > 0),
  price_krw int,
  tax_included boolean not null default true,
  verified_at timestamptz not null,
  checked_by text,
  created_at timestamptz not null default now()
);

create table if not exists public.jaro_reviews (
  id uuid primary key default gen_random_uuid(),
  clinic_id uuid not null references public.jaro_clinics(id) on delete cascade,
  receipt_verified boolean not null default false,
  receipt_storage_path text,
  actual_price_jpy int,
  wait_minutes int,
  stock_status text,
  korean_support boolean,
  body text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.jaro_guides (
  id uuid primary key default gen_random_uuid(),
  display_name text not null,
  regions text[] not null default '{}',
  services text[] not null default '{}',
  status text not null default 'recruiting' check (status in ('recruiting','active','paused')),
  created_at timestamptz not null default now()
);

create table if not exists public.jaro_guide_matches (
  id uuid primary key default gen_random_uuid(),
  guide_id uuid not null references public.jaro_guides(id) on delete cascade,
  clinic_id uuid references public.jaro_clinics(id) on delete set null,
  review_id uuid references public.jaro_reviews(id) on delete set null,
  status text not null default 'requested' check (status in ('requested','confirmed','completed','cancelled')),
  patient_pays_clinic_directly boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists jaro_prices_clinic_verified_idx on public.jaro_clinic_prices (clinic_id, verified_at desc);
create index if not exists jaro_prices_dose_idx on public.jaro_clinic_prices (dose_mg, price_jpy);
create index if not exists jaro_reviews_clinic_status_idx on public.jaro_reviews (clinic_id, status);
create index if not exists jaro_matches_guide_idx on public.jaro_guide_matches (guide_id, status);

alter table public.jaro_clinics enable row level security;
alter table public.jaro_clinic_sources enable row level security;
alter table public.jaro_clinic_prices enable row level security;
alter table public.jaro_reviews enable row level security;
alter table public.jaro_guides enable row level security;
alter table public.jaro_guide_matches enable row level security;

drop policy if exists "jaro_public_read_clinics" on public.jaro_clinics;
create policy "jaro_public_read_clinics" on public.jaro_clinics for select to anon, authenticated using (true);
drop policy if exists "jaro_public_read_sources" on public.jaro_clinic_sources;
create policy "jaro_public_read_sources" on public.jaro_clinic_sources for select to anon, authenticated using (true);
drop policy if exists "jaro_public_read_prices" on public.jaro_clinic_prices;
create policy "jaro_public_read_prices" on public.jaro_clinic_prices for select to anon, authenticated using (true);
drop policy if exists "jaro_public_read_approved_reviews" on public.jaro_reviews;
create policy "jaro_public_read_approved_reviews" on public.jaro_reviews for select to anon, authenticated using (status = 'approved');
drop policy if exists "jaro_public_read_guides" on public.jaro_guides;
create policy "jaro_public_read_guides" on public.jaro_guides for select to anon, authenticated using (true);

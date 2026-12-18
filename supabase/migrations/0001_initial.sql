create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 username text, minecraft_username text, avatar_url text, created_at timestamptz not null default now()
);
create table if not exists public.user_roles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 role text not null default 'customer' check (role in ('customer','admin','suspended')),
 created_at timestamptz not null default now()
);
create table if not exists public.site_settings (
 key text primary key, value jsonb not null default '{}'::jsonb, updated_at timestamptz not null default now()
);
create table if not exists public.ranks (
 id uuid primary key default gen_random_uuid(), slug text unique not null, name text not null,
 category text not null default 'rank', price numeric(10,2) not null check(price>=0),
 duration text not null default '30 days', description text not null default '',
 features jsonb not null default '[]'::jsonb, color text not null default '#2583ff',
 image_url text, active boolean not null default true, featured boolean not null default false,
 sort_order integer not null default 0, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.game_modes (
 id uuid primary key default gen_random_uuid(), name text not null, slug text unique not null,
 description text not null default '', image_url text, server_address text, status text not null default 'unknown',
 featured boolean not null default false, active boolean not null default true, sort_order integer not null default 0
);
create table if not exists public.announcements (
 id uuid primary key default gen_random_uuid(), title text not null, body text not null,
 image_url text, published boolean not null default false, published_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists public.payment_methods (
 id text primary key check(id in ('gcash','maya')), display_name text not null,
 account_name text not null default '', account_number text not null default '',
 qr_image_path text, instructions text not null default '', enabled boolean not null default false,
 updated_at timestamptz not null default now()
);
create table if not exists public.payment_transactions (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id),
 rank_id uuid not null references public.ranks(id), minecraft_username text not null,
 amount numeric(10,2) not null check(amount>0), method text not null check(method in ('gcash','maya')),
 reference_number text not null, receipt_path text not null, receipt_sha256 text not null,
 status text not null default 'pending' check(status in ('pending','under_review','approved','rejected')),
 review_note text, reviewed_by uuid references auth.users(id), reviewed_at timestamptz,
 suspicious boolean not null default false, created_at timestamptz not null default now(),
 unique(method,reference_number)
);
create index if not exists payment_transactions_user_idx on public.payment_transactions(user_id,created_at desc);
create index if not exists payment_transactions_status_idx on public.payment_transactions(status,created_at desc);
create table if not exists public.purchases (
 id uuid primary key default gen_random_uuid(), transaction_id uuid unique not null references public.payment_transactions(id),
 user_id uuid not null references auth.users(id), rank_id uuid not null references public.ranks(id),
 minecraft_username text not null, amount numeric(10,2) not null, approved_at timestamptz not null default now()
);
create table if not exists public.rank_deliveries (
 id uuid primary key default gen_random_uuid(), purchase_id uuid unique not null references public.purchases(id),
 status text not null default 'queued' check(status in ('queued','processing','delivered','failed','manual')),
 attempts integer not null default 0, last_error text, delivered_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists public.notifications (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id),
 title text not null, body text not null, read_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists public.admin_activity_logs (
 id uuid primary key default gen_random_uuid(), admin_id uuid references auth.users(id),
 action text not null, target_type text, target_id text, details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now()
);
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.user_roles where user_id=auth.uid() and role='admin');
$$;
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.site_settings enable row level security;
alter table public.ranks enable row level security;
alter table public.game_modes enable row level security;
alter table public.announcements enable row level security;
alter table public.payment_methods enable row level security;
alter table public.payment_transactions enable row level security;
alter table public.purchases enable row level security;
alter table public.rank_deliveries enable row level security;
alter table public.notifications enable row level security;
alter table public.admin_activity_logs enable row level security;
create policy "profiles self read" on public.profiles for select to authenticated using(id=auth.uid() or public.is_admin());
create policy "profiles self update" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());
create policy "roles self read" on public.user_roles for select to authenticated using(user_id=auth.uid() or public.is_admin());
create policy "public active ranks" on public.ranks for select to anon,authenticated using(active=true or public.is_admin());
create policy "admin manage ranks" on public.ranks for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "public active modes" on public.game_modes for select to anon,authenticated using(active=true or public.is_admin());
create policy "admin manage modes" on public.game_modes for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "public announcements" on public.announcements for select to anon,authenticated using(published=true or public.is_admin());
create policy "admin manage announcements" on public.announcements for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "public site settings" on public.site_settings for select to anon,authenticated using(key in ('public','server') or public.is_admin());
create policy "admin manage settings" on public.site_settings for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "admin manage payment methods" on public.payment_methods for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "payment owner read" on public.payment_transactions for select to authenticated using(user_id=auth.uid() or public.is_admin());
create policy "payment owner insert" on public.payment_transactions for insert to authenticated with check(user_id=auth.uid() and status='pending' and reviewed_by is null and reviewed_at is null);
create policy "admin payment review" on public.payment_transactions for update to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "purchase owner read" on public.purchases for select to authenticated using(user_id=auth.uid() or public.is_admin());
create policy "admin purchases" on public.purchases for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "delivery admin only" on public.rank_deliveries for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "notifications owner read" on public.notifications for select to authenticated using(user_id=auth.uid() or public.is_admin());
create policy "notifications owner update" on public.notifications for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy "admin logs read" on public.admin_activity_logs for select to authenticated using(public.is_admin());
create policy "admin logs insert" on public.admin_activity_logs for insert to authenticated with check(public.is_admin());
insert into public.ranks(slug,name,category,price,duration,description,features,color,featured,sort_order) values
('vip','VIP','rank',99,'30 days','Your first step into the VeylSMP elite.','["VIP chat prefix","Extra homes","Priority support"]','#2583ff',true,1),
('mvp','MVP','rank',179,'30 days','More perks for players who want more.','["MVP chat prefix","More homes","Exclusive kits"]','#65b7ff',true,2),
('elite','ELITE','rank',299,'30 days','Stand out and unlock premium perks.','["ELITE chat prefix","Extra auction slots","Premium kits"]','#9b7bff',true,3),
('legend','LEGEND','rank',499,'30 days','The ultimate VeylSMP supporter rank.','["LEGEND chat prefix","Maximum homes","All rank perks"]','#f2b84b',true,4),
('crate-key','Crate Key','key',49,'One-time','Unlock a surprise reward at spawn.','["One crate opening"]','#23b9e8',false,5)
on conflict(slug) do nothing;
insert into public.game_modes(name,slug,description,server_address,status,featured,sort_order) values
('Survival','survival','Build, explore, trade, and make your mark.','veyl.playsmp.lol:34342','unknown',true,1),
('Economy','economy','Earn, exchange, and grow your in-game wealth.','veyl.playsmp.lol:34342','unknown',true,2),
('Lifesteal','lifesteal','High stakes, rivalries, and intense battles.','veyl.playsmp.lol:34342','unknown',true,3)
on conflict(slug) do nothing;
-- After creating your first account, promote it using the Supabase SQL editor:
-- insert into public.user_roles(user_id,role) select id,'admin' from auth.users where email='YOUR_EMAIL' on conflict(user_id) do update set role='admin';

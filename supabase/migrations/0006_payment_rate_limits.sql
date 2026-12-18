create table if not exists public.payment_submission_attempts(
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
create index if not exists payment_attempts_user_time_idx on public.payment_submission_attempts(user_id,created_at desc);
alter table public.payment_submission_attempts enable row level security;

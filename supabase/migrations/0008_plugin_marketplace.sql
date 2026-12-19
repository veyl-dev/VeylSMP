create table if not exists public.plugins (
 id uuid primary key default gen_random_uuid(),
 slug text unique not null,
 name text not null,
 category text not null default 'Minecraft Plugin',
 description text not null default '',
 version text not null default '1.0.0',
 price numeric(10,2) not null check(price>0),
 image_url text,
 file_path text not null,
 file_name text not null,
 active boolean not null default true,
 featured boolean not null default false,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.plugin_orders (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 plugin_id uuid not null references public.plugins(id),
 amount numeric(10,2) not null check(amount>0),
 method text not null check(method in ('gcash','maya')),
 reference_number text not null,
 receipt_path text not null,
 receipt_sha256 text not null,
 status text not null default 'pending' check(status in ('pending','under_review','approved','rejected')),
 review_note text,
 reviewed_by uuid references auth.users(id),
 reviewed_at timestamptz,
 created_at timestamptz not null default now(),
 unique(method,reference_number)
);
create index if not exists plugin_orders_user_idx on public.plugin_orders(user_id,created_at desc);
create unique index if not exists plugin_orders_receipt_hash_unique on public.plugin_orders(receipt_sha256);
alter table public.plugins enable row level security;
alter table public.plugin_orders enable row level security;
create policy "public read active plugins" on public.plugins for select to anon,authenticated using(active=true or private.is_admin());
create policy "admin manage plugins" on public.plugins for all to authenticated using(private.is_admin()) with check(private.is_admin());
create policy "plugin order owner read" on public.plugin_orders for select to authenticated using(user_id=auth.uid() or private.is_admin());
create policy "plugin order owner insert" on public.plugin_orders for insert to authenticated with check(user_id=auth.uid() and status='pending' and reviewed_by is null and reviewed_at is null);
create policy "admin update plugin orders" on public.plugin_orders for update to authenticated using(private.is_admin()) with check(private.is_admin());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('plugin-files','plugin-files',false,52428800,array['application/java-archive','application/zip','application/octet-stream'])
on conflict(id) do update set public=false,file_size_limit=52428800,allowed_mime_types=array['application/java-archive','application/zip','application/octet-stream'];
create policy "admin upload plugin files" on storage.objects for insert to authenticated with check(bucket_id='plugin-files' and private.is_admin());
create policy "admin manage plugin files" on storage.objects for all to authenticated using(bucket_id='plugin-files' and private.is_admin()) with check(bucket_id='plugin-files' and private.is_admin());
create or replace function public.admin_review_plugin_order(p_order_id uuid,p_decision text,p_note text default null)
returns jsonb language plpgsql security definer set search_path='' as $
declare o public.plugin_orders%rowtype;
begin
 if not private.is_admin() then raise exception 'not authorized'; end if;
 if p_decision not in ('approved','rejected','under_review') then raise exception 'invalid decision'; end if;
 select * into o from public.plugin_orders where id=p_order_id for update;
 if not found then raise exception 'order not found'; end if;
 if o.status in ('approved','rejected') then raise exception 'order already finalized'; end if;
 update public.plugin_orders set status=p_decision,review_note=p_note,reviewed_by=auth.uid(),reviewed_at=now() where id=p_order_id returning * into o;
 insert into public.notifications(user_id,title,body) values(o.user_id,case when p_decision='approved' then 'Plugin purchase approved' when p_decision='rejected' then 'Plugin purchase rejected' else 'Plugin purchase under review' end,case when p_decision='approved' then 'Your plugin is now available in My Account → Plugin Downloads.' else coalesce(p_note,'Your plugin purchase status is: '||p_decision||'.') end);
 insert into public.admin_activity_logs(admin_user_id,action,target_type,target_id,details) values(auth.uid(),'plugin_order_'||p_decision,'plugin_order',o.id::text,jsonb_build_object('note',p_note,'amount',o.amount,'method',o.method));
 return jsonb_build_object('id',o.id,'status',o.status);
end; $$;
revoke all on function public.admin_review_plugin_order(uuid,text,text) from public,anon;
grant execute on function public.admin_review_plugin_order(uuid,text,text) to authenticated;

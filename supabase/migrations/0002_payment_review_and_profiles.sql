create unique index if not exists payment_receipt_hash_unique on public.payment_transactions(receipt_sha256);
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,username,avatar_url) values(new.id,coalesce(new.raw_user_meta_data->>'full_name',split_part(new.email,'@',1)),new.raw_user_meta_data->>'avatar_url') on conflict(id) do nothing;
 insert into public.user_roles(user_id,role) values(new.id,'customer') on conflict(user_id) do nothing;
 return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();
create or replace function public.admin_review_payment(p_transaction_id uuid,p_decision text,p_note text default null)
returns jsonb language plpgsql security definer set search_path=public as $$
declare t public.payment_transactions%rowtype; p public.purchases%rowtype;
begin
 if not public.is_admin() then raise exception 'not authorized'; end if;
 if p_decision not in ('approved','rejected','under_review') then raise exception 'invalid decision'; end if;
 select * into t from public.payment_transactions where id=p_transaction_id for update;
 if not found then raise exception 'transaction not found'; end if;
 if t.status in ('approved','rejected') then raise exception 'transaction already finalized'; end if;
 update public.payment_transactions set status=p_decision,review_note=p_note,reviewed_by=auth.uid(),reviewed_at=now() where id=p_transaction_id returning * into t;
 if p_decision='approved' then
   insert into public.purchases(transaction_id,user_id,rank_id,minecraft_username,amount) values(t.id,t.user_id,t.rank_id,t.minecraft_username,t.amount) on conflict(transaction_id) do nothing returning * into p;
   if p.id is not null then insert into public.rank_deliveries(purchase_id,status) values(p.id,'queued') on conflict(purchase_id) do nothing; end if;
   insert into public.notifications(user_id,title,body) values(t.user_id,'Payment approved','Your payment was approved. Your rank is queued for delivery.');
 elsif p_decision='rejected' then
   insert into public.notifications(user_id,title,body) values(t.user_id,'Payment rejected',coalesce(p_note,'Please contact staff if you need help.'));
 else
   insert into public.notifications(user_id,title,body) values(t.user_id,'Payment under review','Your payment is being checked by staff.');
 end if;
 insert into public.admin_activity_logs(admin_id,action,target_type,target_id,details) values(auth.uid(),'payment_'||p_decision,'payment',t.id::text,jsonb_build_object('note',p_note,'amount',t.amount,'method',t.method));
 return jsonb_build_object('id',t.id,'status',t.status);
end; $$;
revoke all on function public.admin_review_payment(uuid,text,text) from public,anon;
grant execute on function public.admin_review_payment(uuid,text,text) to authenticated;

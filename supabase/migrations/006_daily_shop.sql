-- Solomon 5.4.0: deterministic randomized daily quests + collectible shop
alter table public.profiles
  add column if not exists equipped_title text,
  add column if not exists equipped_title_id text,
  add column if not exists equipped_decoration text,
  add column if not exists equipped_decoration_id text;

create table if not exists public.shop_items (
  id text primary key,
  kind text not null check (kind in ('title','decoration')),
  name text not null,
  description text not null default '',
  icon text not null default '✨',
  price integer not null check (price >= 0),
  active boolean not null default true,
  sort_order integer not null default 0
);
create table if not exists public.user_inventory (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null references public.shop_items(id),
  purchased_at timestamptz not null default now(),
  primary key(user_id,item_id)
);
alter table public.shop_items enable row level security;
alter table public.user_inventory enable row level security;
revoke all on public.shop_items,public.user_inventory from anon,authenticated;
grant all on public.shop_items,public.user_inventory to service_role;

insert into public.shop_items(id,kind,name,description,icon,price,sort_order) values
 ('title_focus_master','title','จอมโฟกัส','สำหรับผู้พิชิตภารกิจโฟกัส','🎯',120,1),
 ('title_sunshine','title','พลังแสงตะวัน','สดใสและพร้อมเติบโตทุกวัน','🌞',160,2),
 ('title_star_hunter','title','นักล่าดวงดาว','สำหรับผู้สะสมดาวอย่างตั้งใจ','⭐',200,3),
 ('decor_sky','decoration','ท้องฟ้าสดใส','กรอบและเงาโทนฟ้าอ่อน','☁️',100,4),
 ('decor_sunshine','decoration','แสงตะวัน','แต่งหน้าเว็บด้วยเส้นขอบสีเหลือง','🌻',130,5),
 ('decor_ocean','decoration','มหาสมุทร','พื้นหลังไล่เฉดฟ้าแบบทะเล','🌊',180,6)
on conflict(id) do update set kind=excluded.kind,name=excluded.name,description=excluded.description,icon=excluded.icon,price=excluded.price,sort_order=excluded.sort_order,active=true;

create or replace function public.purchase_solomon_shop_item(p_user_id uuid,p_item_id text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare item public.shop_items%rowtype; balance integer;
begin
 if auth.uid() is not null and auth.uid()<>p_user_id then return jsonb_build_object('ok',false,'error','บัญชีไม่ตรงกัน'); end if;
 select * into item from public.shop_items where id=p_item_id and active=true;
 if not found then return jsonb_build_object('ok',false,'error','ไม่พบสินค้านี้'); end if;
 if exists(select 1 from public.user_inventory where user_id=p_user_id and item_id=p_item_id) then return jsonb_build_object('ok',false,'error','คุณมีของชิ้นนี้แล้ว'); end if;
 select total_coins into balance from public.profiles where id=p_user_id for update;
 if not found then return jsonb_build_object('ok',false,'error','ไม่พบโปรไฟล์'); end if;
 if balance<item.price then return jsonb_build_object('ok',false,'error','เหรียญไม่พอสำหรับซื้อสินค้านี้'); end if;
 update public.profiles set total_coins=total_coins-item.price where id=p_user_id;
 insert into public.user_inventory(user_id,item_id) values(p_user_id,p_item_id);
 if item.kind='title' then update public.profiles set equipped_title=item.name,equipped_title_id=item.id where id=p_user_id; end if;
 if item.kind='decoration' then update public.profiles set equipped_decoration=replace(item.id,'decor_',''),equipped_decoration_id=item.id where id=p_user_id; end if;
 return jsonb_build_object('ok',true,'itemId',item.id,'price',item.price);
end $$;

create or replace function public.equip_solomon_shop_item(p_user_id uuid,p_item_id text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare item public.shop_items%rowtype;
begin
 if auth.uid() is not null and auth.uid()<>p_user_id then return jsonb_build_object('ok',false,'error','บัญชีไม่ตรงกัน'); end if;
 select i.* into item from public.shop_items i join public.user_inventory v on v.item_id=i.id and v.user_id=p_user_id where i.id=p_item_id and i.active=true;
 if not found then return jsonb_build_object('ok',false,'error','คุณยังไม่มีของชิ้นนี้'); end if;
 if item.kind='title' then update public.profiles set equipped_title=item.name,equipped_title_id=item.id where id=p_user_id;
 else update public.profiles set equipped_decoration=replace(item.id,'decor_',''),equipped_decoration_id=item.id where id=p_user_id; end if;
 return jsonb_build_object('ok',true,'itemId',item.id);
end $$;
revoke all on function public.purchase_solomon_shop_item(uuid,text) from public,anon,authenticated;
revoke all on function public.equip_solomon_shop_item(uuid,text) from public,anon,authenticated;
grant execute on function public.purchase_solomon_shop_item(uuid,text) to service_role;
grant execute on function public.equip_solomon_shop_item(uuid,text) to service_role;

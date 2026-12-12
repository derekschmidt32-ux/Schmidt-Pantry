-- Schmidt Pantry — Supabase Schema & Seed Data
-- Run this entire script in your Supabase SQL Editor.

create extension if not exists "pgcrypto";

create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'Schmidt Pantry',
  created_at timestamptz not null default now()
);

create table if not exists public.household_members (
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member',
  created_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

create table if not exists public.staples (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  slug text not null,
  name text not null,
  category text not null,
  store text not null default 'Aldi',
  default_cycle_days integer not null default 14,
  manual_cycle_days integer,
  manual_days_left integer,
  override_status text check (override_status in ('low', 'out')),
  manual_on_list boolean not null default false,
  skipped_this_week boolean not null default false,
  as_needed boolean not null default false,
  weekly boolean not null default false,
  note text not null default '',
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (household_id, slug)
);

create table if not exists public.purchase_history (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  staple_id uuid not null references public.staples(id) on delete cascade,
  purchased_at date not null default current_date,
  price numeric(10,2) not null default 0,
  store text not null default 'Aldi',
  created_at timestamptz not null default now()
);

create table if not exists public.meals (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  name text not null,
  note text not null default '',
  staple_slugs text[] not null default '{}',
  planned_this_week boolean not null default false,
  created_at timestamptz not null default now()
);

-- Enable Row-Level Security
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.staples enable row level security;
alter table public.purchase_history enable row level security;
alter table public.meals enable row level security;

create or replace function public.is_household_member(hid uuid)
returns boolean language sql security definer stable as $$
  select exists (
    select 1 from public.household_members
    where household_id = hid and user_id = auth.uid()
  );
$$;

create policy "Members view household" on public.households
  for select using (public.is_household_member(id));

create policy "Members view memberships" on public.household_members
  for select using (user_id = auth.uid());

create policy "Members manage staples" on public.staples
  for all using (public.is_household_member(household_id))
  with check (public.is_household_member(household_id));

create policy "Members manage purchase_history" on public.purchase_history
  for all using (public.is_household_member(household_id))
  with check (public.is_household_member(household_id));

create policy "Members manage meals" on public.meals
  for all using (public.is_household_member(household_id))
  with check (public.is_household_member(household_id));

-- Auto-join new authenticated users to the Schmidt Pantry household
create or replace function public.join_default_household()
returns uuid language plpgsql security definer as $$
declare
  hid uuid;
begin
  select id into hid from public.households limit 1;
  if hid is not null and auth.uid() is not null then
    insert into public.household_members (household_id, user_id)
    values (hid, auth.uid())
    on conflict do nothing;
  end if;
  return hid;
end;
$$;

-- Seed Schmidt Pantry household, 89 staples, purchase history, and 7 meals
do $$
declare
  hid uuid := '11111111-1111-1111-1111-111111111111';
  sid uuid;
begin
  insert into public.households (id, name)
  values (hid, 'Schmidt Pantry')
  on conflict (id) do nothing;

  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'flaxseed', 'Flaxseed', 'Pantry & Dry', 'Aldi', 30,
    'low', false, false, '', 0
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-12', 4.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'oyster_crackers', 'Oyster Crackers', 'Pantry & Dry', 'Aldi', 30,
    'low', false, false, '', 1
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-12', 1.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'egg_noodles', 'Egg Noodles', 'Pantry & Dry', 'Aldi', 28,
    'low', false, false, '', 2
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-14', 2.19, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'basmati_rice', 'Basmati Rice', 'Pantry & Dry', 'Aldi', 30,
    'low', false, false, '', 3
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-12', 4.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'ketchup', 'Ketchup', 'Pantry & Dry', 'Aldi', 45,
    'out', false, false, '', 4
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-10-28', 2.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'salted_butter', 'Salted Butter', 'Dairy & Eggs', 'Aldi', 14,
    'low', false, false, '', 5
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-29', 3.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'frozen_broccoli', 'Frozen Broccoli', 'Frozen', 'Aldi', 14,
    'low', false, false, '', 6
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-29', 1.89, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'premade_burgers', 'Premade Burgers', 'Frozen', 'Walmart', 21,
    'low', false, false, '', 7
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-22', 8.99, 'Walmart');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'cuties', 'Mandarins', 'Produce', 'Aldi', 14,
    'low', false, false, '', 8
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-03', 3.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'choc_chips', 'Dark Chocolate Chips', 'Pantry & Dry', 'Aldi', 30,
    'low', false, false, '', 9
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-15', 2.79, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'baby_carrots', 'Baby Carrots', 'Produce', 'Aldi', 7,
    NULL, false, true, '', 10
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.70, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'romaine', 'Romaine Lettuce', 'Produce', 'Aldi', 7,
    NULL, false, true, '', 11
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-09', 2.79, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'whole_milk', 'Whole Milk', 'Dairy & Eggs', 'Aldi', 7,
    NULL, false, true, '', 12
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 1.97, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.97, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'one_pct_milk', '1% Milk', 'Dairy & Eggs', 'Aldi', 7,
    NULL, false, true, '', 13
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 6.64, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 6.64, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'lactose_milk', '2% Lactose-Free Milk', 'Dairy & Eggs', 'Aldi', 7,
    NULL, false, true, '', 14
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 3.99, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'eggs', 'Large Eggs', 'Dairy & Eggs', 'Aldi', 7,
    NULL, false, true, '1 or 2 cartons depending on what is left', 15
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 5.88, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 5.88, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'chicken_breast', 'Chicken Breasts', 'Meat & Deli', 'Aldi', 7,
    NULL, false, true, '', 16
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 18.50, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 20.10, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'sweet_potatoes', 'Sweet Potatoes', 'Produce', 'Aldi', 7,
    NULL, false, true, '', 17
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.88, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'bananas', 'Bananas', 'Produce', 'Aldi', 7,
    NULL, false, true, '', 18
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 1.89, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.98, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'frozen_strawberries', 'Frozen Strawberries', 'Frozen', 'Aldi', 7,
    NULL, false, true, 'Grab 1 or 2 bags', 19
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 8.58, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'green_grapes', 'Green Grapes', 'Produce', 'Aldi', 7,
    NULL, false, true, '', 20
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 4.06, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'red_grapes', 'Red / Purple Grapes', 'Produce', 'Aldi', 7,
    NULL, false, true, '', 21
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.58, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'sourdough_small', 'Small / Sliced Sourdough', 'Bakery', 'Aldi', 7,
    NULL, false, true, '', 22
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 6.98, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'water_gal', 'Purified Water', 'Beverages', 'Aldi', 7,
    NULL, false, true, '', 23
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.35, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'chicken_sausage', 'Chicken Sausage', 'Meat & Deli', 'Aldi', 7,
    NULL, false, true, '', 24
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 6.98, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'cosmic_apples', 'Cosmic Crisp Apples', 'Produce', 'Aldi', 7,
    NULL, false, false, '', 25
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.69, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pink_lady_apples', 'Pink Lady Apples', 'Produce', 'Aldi', 7,
    NULL, false, false, '', 26
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-09', 3.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'big_carrots', 'Whole Big Carrots', 'Produce', 'Aldi', 7,
    NULL, false, false, '', 27
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 1.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'breakfast_sausage', 'Breakfast Sausage', 'Meat & Deli', 'Aldi', 7,
    NULL, false, false, '', 28
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 6.58, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'cilantro', 'Cilantro', 'Produce', 'Aldi', 7,
    NULL, false, false, '', 29
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 0.89, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'avocados', 'Avocados', 'Produce', 'Aldi', 7,
    NULL, false, false, '', 30
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.79, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'bell_peppers', 'Bell Peppers', 'Produce', 'Aldi', 7,
    NULL, false, false, '', 31
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.59, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'zero_carb_tortillas', 'Zero Net Carb Tortillas', 'Bakery', 'Aldi', 14,
    NULL, false, false, '', 32
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'corn_tortillas', 'Corn Tortillas', 'Bakery', 'Aldi', 21,
    NULL, false, false, '', 33
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.95, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'english_muffins', 'Plain English Muffins', 'Bakery', 'Aldi', 14,
    NULL, false, false, '', 34
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.59, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'shred_mozz', 'Shredded Mozzarella', 'Dairy & Eggs', 'Aldi', 14,
    NULL, false, false, '', 35
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'shred_cheese', 'Regular Shredded Cheese', 'Dairy & Eggs', 'Aldi', 14,
    NULL, false, false, '', 36
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-07', 3.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'parmesan', 'Shredded Parmesan', 'Dairy & Eggs', 'Aldi', 28,
    NULL, false, false, '', 37
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.79, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'greek_yogurt', 'Nonfat Greek Yogurt', 'Dairy & Eggs', 'Aldi', 14,
    NULL, false, false, '', 38
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-08', 3.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'egg_whites', 'Liquid Egg Whites', 'Dairy & Eggs', 'Aldi', 14,
    NULL, false, false, '', 39
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-07', 4.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'hummus', 'Hummus', 'Dairy & Eggs', 'Aldi', 14,
    NULL, false, false, '', 40
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-08', 2.69, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pepperoni', 'Sliced Pepperoni', 'Meat & Deli', 'Aldi', 28,
    NULL, false, false, '', 41
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.79, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'turkey_pepperoni', 'Turkey Pepperoni', 'Meat & Deli', 'Aldi', 28,
    NULL, false, false, '', 42
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.89, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'bacon', 'Bacon', 'Meat & Deli', 'Aldi', 30,
    NULL, true, false, '', 43
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 4.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'turkey_burgers', 'Turkey Burgers', 'Frozen', 'Walmart', 21,
    NULL, false, false, '', 44
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 9.96, 'Walmart');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pretzel_buns', 'Pretzel Buns', 'Frozen', 'Walmart', 28,
    NULL, false, false, '', 45
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 4.98, 'Walmart');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'big_sourdough', 'Big Sourdough Loaf', 'Frozen', 'Aldi', 21,
    NULL, false, false, '', 46
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 5.49, 'Bakery');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'ground_chicken', 'Ground Chicken', 'Frozen', 'Aldi', 14,
    NULL, false, false, '', 47
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 7.98, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'ground_beef', 'Ground Beef', 'Frozen', 'Aldi', 14,
    NULL, false, false, '', 48
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-04', 9.98, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pork_chops', 'Thinly Sliced Pork Chops', 'Frozen', 'Aldi', 28,
    NULL, false, false, '', 49
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 9.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pork_roast', 'Pork Roast', 'Frozen', 'Aldi', 60,
    NULL, true, false, '', 50
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 11.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'chicken_thighs', 'Chicken Thighs', 'Frozen', 'Aldi', 21,
    NULL, false, false, '', 51
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-02', 9.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'frozen_green_beans', 'Frozen Green Beans', 'Frozen', 'Walmart', 28,
    NULL, false, false, '', 52
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 3.96, 'Walmart');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'frozen_peppers_onions', 'Frozen Peppers & Onions', 'Frozen', 'Aldi', 21,
    NULL, false, false, '', 53
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 2.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'frozen_peas', 'Frozen Peas', 'Frozen', 'Aldi', 28,
    NULL, false, false, '', 54
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 1.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'frozen_peas_carrots', 'Frozen Peas & Carrots', 'Frozen', 'Aldi', 28,
    NULL, false, false, '', 55
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 1.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'cauliflower_rice', 'Cauliflower Rice', 'Frozen', 'Aldi', 28,
    NULL, false, false, '', 56
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 2.19, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'dry_yeast', 'Instant Dry Yeast', 'Frozen', 'Aldi', 90,
    NULL, true, false, '', 57
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-10-15', 4.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'onions', 'Onions', 'Produce', 'Aldi', 14,
    NULL, false, false, '', 58
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 2.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'garlic', 'Garlic', 'Produce', 'Aldi', 21,
    NULL, false, false, '', 59
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 1.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'limes', 'Small Limes', 'Produce', 'Aldi', 14,
    NULL, false, false, '', 60
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 1.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pancake_mix', 'Protein Pancake Mix', 'Pantry & Dry', 'Aldi', 21,
    NULL, false, false, '', 61
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.69, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'breadcrumbs', 'Breadcrumbs', 'Pantry & Dry', 'Aldi', 45,
    NULL, false, false, '', 62
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.25, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pinto_beans', 'Pinto Beans', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 63
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 0.85, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'black_beans', 'Black Beans', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 64
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 0.85, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'salsa', 'Flavored Salsa', 'Pantry & Dry', 'Aldi', 14,
    NULL, false, false, '', 65
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.45, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'creamy_pb', 'Creamy Peanut Butter', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 66
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-21', 1.49, 'Aldi');
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 1.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'crunch_pb', 'Crunchy Peanut Butter', 'Pantry & Dry', 'Walmart', 30,
    NULL, false, false, '', 67
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-25', 3.49, 'Walmart');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'natural_pb', 'Natural Peanut Butter', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 68
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-08', 3.99, 'Target');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'chia_seeds', 'Chia Seeds', 'Pantry & Dry', 'Aldi', 45,
    NULL, false, false, '', 69
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 3.89, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'spaghetti', 'Protein+ Spaghetti', 'Pantry & Dry', 'Walmart', 21,
    NULL, false, false, '', 70
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 2.88, 'Walmart');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'white_rice', 'White Rice', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 71
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 3.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'olive_oil', 'Olive Oil', 'Pantry & Dry', 'Aldi', 45,
    NULL, false, false, '', 72
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-20', 9.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'soy_sauce', 'Soy Sauce', 'Pantry & Dry', 'Aldi', 60,
    NULL, true, false, '', 73
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-15', 2.29, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'teriyaki', 'Teriyaki Sauce', 'Pantry & Dry', 'Aldi', 45,
    NULL, true, false, '', 74
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 2.79, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'pesto', 'Pesto', 'Pantry & Dry', 'Aldi', 60,
    NULL, true, false, '', 75
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-18', 2.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'chicken_broth', 'Chicken Broth', 'Pantry & Dry', 'Aldi', 21,
    NULL, false, false, '', 76
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-05', 1.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'beef_broth', 'Beef Broth', 'Pantry & Dry', 'Aldi', 30,
    NULL, false, false, '', 77
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 1.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'tomato_sauce', 'Tomato Sauce', 'Pantry & Dry', 'Aldi', 14,
    NULL, false, false, '', 78
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-06', 1.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'whole_tomatoes', 'Whole Tomatoes', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 79
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 2.58, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'tomato_paste', 'Tomato Paste', 'Pantry & Dry', 'Aldi', 30,
    NULL, false, false, '', 80
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 1.58, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'diced_tom_chili', 'Diced Tomatoes w/ Chilies', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 81
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 0.99, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'diced_tomatoes', 'Diced Tomatoes', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 82
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 0.89, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'coconut_milk', 'Coconut Milk', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 83
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 5.37, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'corn_cans', 'Corn', 'Pantry & Dry', 'Aldi', 28,
    NULL, false, false, '', 84
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 2.37, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'water_chestnuts', 'Water Chestnuts', 'Pantry & Dry', 'Aldi', 30,
    NULL, false, false, '', 85
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-25', 3.57, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'chickpeas', 'Chickpeas', 'Pantry & Dry', 'Aldi', 30,
    NULL, false, false, '', 86
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-11-28', 0.85, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'sliced_pickles', 'Sliced Pickles / Chips', 'Pantry & Dry', 'Aldi', 30,
    NULL, false, false, '', 87
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-01', 2.49, 'Aldi');
  end if;
  insert into public.staples (
    household_id, slug, name, category, store, default_cycle_days,
    override_status, as_needed, weekly, note, sort_order
  ) values (
    hid, 'coffee', 'Coffee', 'Beverages', 'Walmart', 14,
    NULL, false, false, '', 88
  ) on conflict (household_id, slug) do nothing returning id into sid;
  if sid is not null then
    insert into public.purchase_history (household_id, staple_id, purchased_at, price, store) values (hid, sid, '2026-12-12', 8.97, 'Walmart');
  end if;
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Meatballs & Spaghetti', 'Ground pork (1 lb), ground beef (1 lb), breadcrumbs, onions & frozen veggies', ARRAY['ground_beef', 'breadcrumbs', 'onions', 'spaghetti', 'frozen_peas_carrots']::text[]);
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Homemade Pizza Night', 'Bread flour, yeast, peppers, pepperoni & mozzarella', ARRAY['dry_yeast', 'bell_peppers', 'pepperoni', 'shred_mozz']::text[]);
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Burrito Bowls / Tacos', 'Chicken thighs, steak or pork roast with rice, peppers, onions, tortillas & limes', ARRAY['chicken_thighs', 'white_rice', 'bell_peppers', 'onions', 'corn_tortillas', 'limes']::text[]);
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Burgers', 'Premade patties or turkey burgers with lettuce, pickles, onions, ketchup & pretzel buns', ARRAY['turkey_burgers', 'romaine', 'sliced_pickles', 'onions', 'ketchup', 'pretzel_buns']::text[]);
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Beef & Broccoli', 'Steak + frozen broccoli', ARRAY['frozen_broccoli', 'soy_sauce', 'white_rice']::text[]);
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Mexican Soup', 'Chicken breast, tomatoes with chilies, beans & shredded cheese', ARRAY['chicken_breast', 'diced_tom_chili', 'black_beans', 'shred_cheese']::text[]);
  insert into public.meals (household_id, name, note, staple_slugs) values (hid, 'Coconut Chicken & Rice', 'Chicken thighs or breasts, rice, coconut milk, peppers & lime', ARRAY['chicken_thighs', 'white_rice', 'coconut_milk', 'bell_peppers', 'limes']::text[]);
end $$;

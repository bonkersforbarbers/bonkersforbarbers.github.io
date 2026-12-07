-- Bonkers for Barbers -- database schema

create table if not exists public.profiles (
  id         uuid primary key references auth.users on delete cascade,
  name       text not null default '',
  role       text not null default 'client',
  photo      text,
  updated_at timestamptz not null default now()
);

create table if not exists public.listings (
  id         uuid primary key default gen_random_uuid(),
  owner      uuid not null unique references auth.users on delete cascade,
  n          text not null,
  t          text not null default 'barber',
  a          text not null default '',
  city       text not null default '',
  p          numeric not null default 30,
  lat        double precision not null,
  lng        double precision not null,
  i          text not null default '',
  s          text[] not null default '{}',
  bo         boolean not null default false,
  email      text,
  chairs     jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.reservations (
  id         uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings on delete cascade,
  client     uuid references auth.users on delete set null,
  who        text not null default '',
  email      text not null default '',
  bn         text not null default '',
  ba         text not null default '',
  bt         text not null default '',
  price      numeric,
  chair      text,
  chair_name text not null default '',
  date       date not null,
  time       text not null,
  status     text not null default 'booked',
  repeat     text not null default 'none',
  created_at timestamptz not null default now()
);

create table if not exists public.messages (
  id         uuid primary key default gen_random_uuid(),
  listing_id uuid references public.listings on delete cascade,
  sender     uuid references auth.users on delete set null,
  from_name  text not null default '',
  to_name    text not null default '',
  body       text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.favourites (
  user_id uuid not null references auth.users on delete cascade,
  name    text not null,
  primary key (user_id, name)
);

alter table public.profiles     enable row level security;
alter table public.listings     enable row level security;
alter table public.reservations enable row level security;
alter table public.messages     enable row level security;
alter table public.favourites   enable row level security;
drop policy if exists "profile read"   on public.profiles;
drop policy if exists "profile insert" on public.profiles;
drop policy if exists "profile update" on public.profiles;
create policy "profile read"   on public.profiles for select using (auth.uid() = id);
create policy "profile insert" on public.profiles for insert with check (auth.uid() = id);
create policy "profile update" on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "listings are public" on public.listings;
drop policy if exists "listing insert"      on public.listings;
drop policy if exists "listing update"      on public.listings;
drop policy if exists "listing delete"      on public.listings;
create policy "listings are public" on public.listings for select using (true);
create policy "listing insert" on public.listings for insert with check (auth.uid() = owner);
create policy "listing update" on public.listings for update using (auth.uid() = owner) with check (auth.uid() = owner);
create policy "listing delete" on public.listings for delete using (auth.uid() = owner);

drop policy if exists "booking read"   on public.reservations;
drop policy if exists "booking insert" on public.reservations;
drop policy if exists "booking update" on public.reservations;
drop policy if exists "booking delete" on public.reservations;
create policy "booking read" on public.reservations for select
  using (client = auth.uid() or auth.uid() = (select l.owner from public.listings l where l.id = listing_id));
create policy "booking insert" on public.reservations for insert
  with check (client is null or client = auth.uid());
create policy "booking update" on public.reservations for update
  using (client = auth.uid() or auth.uid() = (select l.owner from public.listings l where l.id = listing_id))
  with check (client = auth.uid() or auth.uid() = (select l.owner from public.listings l where l.id = listing_id));
create policy "booking delete" on public.reservations for delete
  using (client = auth.uid() or auth.uid() = (select l.owner from public.listings l where l.id = listing_id));

drop policy if exists "message insert" on public.messages;
drop policy if exists "message read"   on public.messages;
create policy "message insert" on public.messages for insert
  with check (sender is null or sender = auth.uid());
create policy "message read" on public.messages for select
  using (sender = auth.uid() or auth.uid() = (select l.owner from public.listings l where l.id = listing_id));

drop policy if exists "own favourites" on public.favourites;
create policy "own favourites" on public.favourites for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop view if exists public.busy;
create view public.busy as
  select listing_id, chair, date, time from public.reservations where status = 'booked';
grant select on public.busy to anon, authenticated;

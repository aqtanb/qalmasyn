create table listings (
  id uuid primary key default gen_random_uuid(),
  barcode text,
  title text not null,
  venue_name text not null,
  category text not null,
  image_link text,
  start_price int not null,
  min_price int not null,
  drop_step int not null,
  drop_every_minutes int not null,
  quantity int not null default 1,
  created_at timestamptz not null default now(),
  pickup_until timestamptz not null,
  latitude double precision not null,
  longitude double precision not null
);

create table orders (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references listings(id),
  price int not null,
  quantity int not null,
  pickup_code text not null,
  status text not null default 'reserved',
  created_at timestamptz not null default now()
);

alter table listings enable row level security;
alter table orders enable row level security;

create policy "anyone can read listings" on listings for select using (true);
create policy "anyone can add listings" on listings for insert with check (true);
create policy "anyone can read orders" on orders for select using (true);
create policy "anyone can add orders" on orders for insert with check (true);
create policy "anyone can update orders" on orders for update using (true);

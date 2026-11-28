-- Restaurant POS Supabase Schema (clean SQL for dashboard)
-- Run this in Supabase SQL editor

-- 1. Enable UUID extension
create extension if not exists "uuid-ossp";

-- SETTINGS table
create table if not exists public.settings (
    id text primary key default 'main',
    restaurant_name text not null default 'Sri Tabemashou',
    phone text default '+91 88859 99948',
    address text default 'Opp. Collector Office, Main Road',
    email text default 'contact@sritabemashou.com',
    gstin text default '',
    fssai text default '',
    receipt_footer text default 'Thank You...!!! Visit Again...!!!',
    receipt_width int default 80,
    cgst_rate numeric default 2.5,
    sgst_rate numeric default 2.5,
    default_discount numeric default 10,
    loyalty_threshold int default 10,
    default_order_mode text default 'Dine In',
    accent_color text default '#ff6818',
    table_count int default 8,
    billing_grid_columns int default 5,
    menu_grid_columns int default 5,
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

insert into public.settings (id, restaurant_name, phone, address, email, gstin, fssai, receipt_footer)
values ('main', 'Sri Tabemashou', '+91 88859 99948', 'Opp. Collector Office, Main Road', 'contact@sritabemashou.com', '', '', 'Thank You...!!! Visit Again...!!!')
on conflict (id) do nothing;

-- CATEGORIES table
create table if not exists public.categories (
    id serial primary key,
    name text not null unique,
    icon text default '🍽️',
    display_order int default 0,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- PRODUCTS / MENU table
create table if not exists public.products (
    id serial primary key,
    name text not null,
    category text not null,
    price numeric not null,
    emoji text default '🍽️',
    image text default '',
    quick boolean default false,
    tag text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- RESTAURANT_TABLES table
create table if not exists public.restaurant_tables (
    id serial primary key,
    name text not null unique,
    status text default 'Available',
    seats int default 4,
    notes text default '',
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

-- ORDERS table
create table if not exists public.orders (
    id text primary key,
    order_date date default current_date,
    order_time text,
    mode text default 'Dine In',
    table_number text default '—',
    customer_name text default 'Walk-in Customer',
    customer_mobile text default '',
    subtotal numeric default 0,
    discount numeric default 0,
    cgst numeric default 0,
    sgst numeric default 0,
    total numeric default 0,
    status text default 'Paid',
    items jsonb default '[]'::jsonb,
    loyalty_reward jsonb default null,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- ORDER_ITEMS table (normalized)
create table if not exists public.order_items (
    id serial primary key,
    order_id text references public.orders(id) on delete cascade,
    product_id int,
    name text not null,
    price numeric not null,
    qty int not null default 1,
    total numeric not null,
    is_loyalty_free boolean default false,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- INVENTORY table
create table if not exists public.inventory (
    id serial primary key,
    name text not null unique,
    qty numeric not null default 0,
    unit text not null default 'kg',
    reorder_level numeric default 3,
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

-- PURCHASES table
create table if not exists public.purchases (
    id text primary key,
    item text not null,
    qty numeric not null default 1,
    unit text default 'kg',
    unit_price numeric default 0,
    total numeric not null default 0,
    supplier text default '',
    purchase_date date default current_date,
    expiry_date date,
    payment_status text default 'Paid',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- EXPENSES table
create table if not exists public.expenses (
    id text primary key,
    title text not null,
    category text not null,
    amount numeric not null default 0,
    expense_date date default current_date,
    notes text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- CUSTOMERS table
create table if not exists public.customers (
    id serial primary key,
    name text not null,
    mobile text not null unique,
    orders_count int default 0,
    total_spent numeric default 0,
    last_visit timestamp with time zone default timezone('utc'::text, now())
);

-- STAFF table
create table if not exists public.staff (
    id serial primary key,
    name text not null,
    phone text default '',
    role text default 'Cashier',
    status text default 'Active',
    salary numeric default 0,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- COUPONS table
create table if not exists public.coupons (
    id serial primary key,
    code text not null unique,
    discount numeric not null default 10,
    min_order numeric default 0,
    expiry_date date,
    status text default 'Active',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- LOYALTY_REDEMPTIONS table
create table if not exists public.loyalty_redemptions (
    id serial primary key,
    mobile text not null,
    milestone int not null,
    order_id text,
    item text,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- ROW LEVEL SECURITY (RLS) POLICIES
alter table public.settings enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.restaurant_tables enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.inventory enable row level security;
alter table public.purchases enable row level security;
alter table public.expenses enable row level security;
alter table public.customers enable row level security;
alter table public.staff enable row level security;
alter table public.coupons enable row level security;
alter table public.loyalty_redemptions enable row level security;

create policy "Allow all on settings" on public.settings for all using (true) with check (true);
create policy "Allow all on categories" on public.categories for all using (true) with check (true);
create policy "Allow all on products" on public.products for all using (true) with check (true);
create policy "Allow all on restaurant_tables" on public.restaurant_tables for all using (true) with check (true);
create policy "Allow all on orders" on public.orders for all using (true) with check (true);
create policy "Allow all on order_items" on public.order_items for all using (true) with check (true);
create policy "Allow all on inventory" on public.inventory for all using (true) with check (true);
create policy "Allow all on purchases" on public.purchases for all using (true) with check (true);
create policy "Allow all on expenses" on public.expenses for all using (true) with check (true);
create policy "Allow all on customers" on public.customers for all using (true) with check (true);
create policy "Allow all on staff" on public.staff for all using (true) with check (true);
create policy "Allow all on coupons" on public.coupons for all using (true) with check (true);
create policy "Allow all on loyalty_redemptions" on public.loyalty_redemptions for all using (true) with check (true);

-- STORAGE BUCKET for menu images (create via UI, then set policies)
insert into storage.buckets (id, name, public)
values ('menu-images', 'menu-images', true)
on conflict (id) do update set public = true;

create policy "Public Access to menu-images"
  on storage.objects for select
  using (bucket_id = 'menu-images');

create policy "Public Insert to menu-images"
  on storage.objects for insert
  with check (bucket_id = 'menu-images');

create policy "Public Update to menu-images"
  on storage.objects for update
  using (bucket_id = 'menu-images');

create policy "Public Delete on menu-images"
  on storage.objects for delete
  using (bucket_id = 'menu-images');

/// Complete SQL Schema for Sri Tabemashou POS
/// Run in Supabase Dashboard -> SQL Editor -> New Query -> Run
const String supabaseSchemaSql = '''
-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- 1. SETTINGS TABLE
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

-- 2. CATEGORIES TABLE
create table if not exists public.categories (
    id serial primary key,
    name text not null unique,
    icon text default '🍽️',
    display_order int default 0,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 3. MENU ITEMS TABLE
create table if not exists public.menu_items (
    id serial primary key,
    name text not null,
    category text not null,
    price numeric not null,
    emoji text default '🍽️',
    image text default '',
    quick boolean default false,
    tag text default '',
    description text default '',
    variants jsonb default '[]'::jsonb,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

alter table public.menu_items add column if not exists variants jsonb default '[]'::jsonb;

-- Backward compatibility products table
create table if not exists public.products (
    id serial primary key,
    name text not null,
    category text not null,
    price numeric not null,
    emoji text default '🍽️',
    image text default '',
    quick boolean default false,
    tag text default '',
    description text default '',
    variants jsonb default '[]'::jsonb,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

alter table public.menu_items add column if not exists variants jsonb default '[]'::jsonb;

-- 4. RESTAURANT TABLES TABLE
create table if not exists public.restaurant_tables (
    id serial primary key,
    name text not null unique,
    status text default 'Available',
    seats int default 4,
    notes text default '',
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

-- 5. ORDERS TABLE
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

-- 6. ORDER ITEMS (NORMALIZED TABLE)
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

-- 7. INVENTORY TABLE
create table if not exists public.inventory (
    id serial primary key,
    name text not null unique,
    qty numeric not null default 0,
    unit text not null default 'kg',
    reorder_level numeric default 3,
    image_url text default '',
    updated_at timestamp with time zone default timezone('utc'::text, now())
);

alter table public.inventory add column if not exists image_url text default '';

-- 7B. INVENTORY USAGE LOGS TABLE
create table if not exists public.inventory_usage_logs (
    id text primary key,
    item_name text not null,
    used_qty numeric not null default 0,
    previous_qty numeric not null default 0,
    balance_qty numeric not null default 0,
    unit text default 'kg',
    used_at timestamp with time zone default timezone('utc'::text, now())
);

-- 8. PURCHASES TABLE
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
    image_url text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

alter table public.purchases add column if not exists image_url text default '';

-- 9. EXPENSES TABLE
create table if not exists public.expenses (
    id text primary key,
    title text not null,
    category text not null,
    amount numeric not null default 0,
    expense_date date default current_date,
    notes text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 10. CUSTOMERS TABLE
create table if not exists public.customers (
    id serial primary key,
    name text not null,
    mobile text not null unique,
    orders_count int default 0,
    total_spent numeric default 0,
    last_visit timestamp with time zone default timezone('utc'::text, now())
);

-- 11. STAFF TABLE
create table if not exists public.staff (
    id serial primary key,
    name text not null unique,
    email text default '',
    phone text default '',
    role text default 'Cashier',
    status text default 'Active',
    shift text default '10 AM – 6 PM',
    salary numeric default 0,
    login_id text default '',
    password text default '1234',
    permissions jsonb default '[]'::jsonb,
    created_at timestamp with time zone default timezone('utc'::text, now())
);

alter table public.staff add column if not exists email text default '';
alter table public.staff add column if not exists shift text default '10 AM – 6 PM';
alter table public.staff add column if not exists login_id text default '';
alter table public.staff add column if not exists password text default '1234';
alter table public.staff add column if not exists permissions jsonb default '[]'::jsonb;

-- 11B. STAFF LOGIN ALERTS TABLE
create table if not exists public.staff_login_alerts (
    id text primary key,
    staff_name text not null,
    staff_email text default '',
    staff_role text default '',
    login_at timestamp with time zone default timezone('utc'::text, now()),
    is_read boolean default false
);

-- 11C. STAFF SHIFTS (ALTERNATE / REPLACEMENT / OVERTIME)
create table if not exists public.staff_shifts (
    id text primary key,
    staff_key text not null,
    staff_name text not null,
    shift_date date default current_date,
    shift_type text default 'Regular',
    shift_time text not null,
    replaced_staff_name text default '',
    overtime_hours numeric default 0,
    notes text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 11D. STAFF ATTENDANCE LOGS
create table if not exists public.staff_attendance (
    id text primary key,
    staff_key text not null,
    staff_name text not null,
    attendance_date date default current_date,
    status text default 'Present',
    check_in_time text default '',
    check_out_time text default '',
    notes text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 11E. STAFF PAYOUTS
create table if not exists public.staff_payouts (
    id text primary key,
    staff_key text not null,
    staff_name text not null,
    payout_date date default current_date,
    amount numeric not null default 0,
    payout_type text default 'Monthly Salary',
    payment_mode text default 'UPI',
    notes text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 11F. STAFF LEAVES
create table if not exists public.staff_leaves (
    id text primary key,
    staff_key text not null,
    staff_name text not null,
    from_date date default current_date,
    to_date date default current_date,
    leave_type text default 'Casual Leave',
    status text default 'Approved',
    reason text default '',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 12. COUPONS TABLE
create table if not exists public.coupons (
    id serial primary key,
    code text not null unique,
    discount numeric not null default 10,
    min_order numeric default 0,
    expiry_date date,
    status text default 'Active',
    created_at timestamp with time zone default timezone('utc'::text, now())
);

-- 13. LOYALTY REDEMPTIONS TABLE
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
alter table public.menu_items enable row level security;
alter table public.products enable row level security;
alter table public.restaurant_tables enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.inventory enable row level security;
alter table public.purchases enable row level security;
alter table public.expenses enable row level security;
alter table public.customers enable row level security;
alter table public.staff enable row level security;
alter table public.staff_login_alerts enable row level security;
alter table public.coupons enable row level security;
alter table public.loyalty_redemptions enable row level security;

create policy "Allow all on settings" on public.settings for all using (true) with check (true);
create policy "Allow all on categories" on public.categories for all using (true) with check (true);
create policy "Allow all on menu_items" on public.menu_items for all using (true) with check (true);
create policy "Allow all on products" on public.products for all using (true) with check (true);
create policy "Allow all on restaurant_tables" on public.restaurant_tables for all using (true) with check (true);
create policy "Allow all on orders" on public.orders for all using (true) with check (true);
create policy "Allow all on order_items" on public.order_items for all using (true) with check (true);
create policy "Allow all on inventory" on public.inventory for all using (true) with check (true);
create policy "Allow all on purchases" on public.purchases for all using (true) with check (true);
create policy "Allow all on expenses" on public.expenses for all using (true) with check (true);
create policy "Allow all on customers" on public.customers for all using (true) with check (true);
create policy "Allow all on staff" on public.staff for all using (true) with check (true);
create policy "Allow all on staff_login_alerts" on public.staff_login_alerts for all using (true) with check (true);
create policy "Allow all on coupons" on public.coupons for all using (true) with check (true);
create policy "Allow all on loyalty_redemptions" on public.loyalty_redemptions for all using (true) with check (true);

-- STORAGE BUCKET FOR MENU DISH IMAGES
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
''';

-- ============================================================================
-- SakuKita — Skema PostgreSQL & Row Level Security (Supabase)
-- Prinsip:
-- 1. Setiap anggota grup pasangan/keluarga dapat MELIHAT (SELECT) data seluruh
--    anggota satu grup sehingga mode Gabungan otomatis menjumlahkan 100%.
-- 2. HANYA pemilik asli (user_id = auth.uid()) yang diizinkan menambah,
--    mengubah, atau menghapus (INSERT / UPDATE / DELETE) datanya sendiri.
-- ============================================================================

create extension if not exists "pgcrypto";

-- 1. PROFILES
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  email text not null,
  avatar_pastel_hex text not null default '#FFDCC8',
  monthly_personal_budget bigint not null default 3500000,
  updated_at timestamptz not null default now()
);

-- 2. FAMILY GROUPS (Grup Pasangan / Keluarga)
create table if not exists public.family_groups (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code_6 text not null unique,
  created_by uuid not null references public.profiles(id) on delete cascade,
  monthly_group_budget bigint not null default 7500000,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. FAMILY MEMBERS
create table if not exists public.family_members (
  group_id uuid not null references public.family_groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  badge_color text not null default '#FFDCC8',
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

-- 4. WALLETS (Multi-Dompet Simpel: Tunai Default, Bank, E-Wallet)
create table if not exists public.wallets (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  wallet_type text not null default 'Tunai', -- Tunai | Bank | E-Wallet
  initial_balance bigint not null default 0,
  color_hex text not null default '#A8E6CF',
  icon_key text not null default 'wallet',
  is_default boolean not null default false,
  is_deleted boolean not null default false,
  updated_at timestamptz not null default now()
);

-- 5. CATEGORIES (Kategori Bawaan + Kategori Kustom Ikon Vektor)
create table if not exists public.categories (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  kind text not null check (kind in ('expense', 'income')),
  icon_key text not null default 'utensils',
  color_hex text not null default '#FFE8EA',
  is_deleted boolean not null default false,
  updated_at timestamptz not null default now()
);

-- 6. DEBTS (Catatan Utang & Piutang)
create table if not exists public.debts (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in ('debt', 'receivable')), -- debt = Utang, receivable = Piutang
  person_name text not null,
  note text not null default '',
  total_amount bigint not null check (total_amount >= 0),
  paid_amount bigint not null default 0 check (paid_amount >= 0),
  adjust_wallet boolean not null default true,
  wallet_id uuid references public.wallets(id) on delete set null,
  due_date date,
  status text not null default 'open' check (status in ('open', 'paid')),
  is_deleted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 7. TRANSACTIONS (Pemasukan, Pengeluaran, & Transfer Antar Dompet)
create table if not exists public.transactions (
  id uuid primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  wallet_id uuid not null references public.wallets(id) on delete cascade,
  to_wallet_id uuid references public.wallets(id) on delete set null,
  category_id uuid references public.categories(id) on delete set null,
  tx_type text not null check (tx_type in ('expense', 'income', 'transfer', 'debt_adjustment')),
  amount bigint not null check (amount > 0),
  note text not null default '',
  tx_date timestamptz not null default now(),
  related_debt_id uuid references public.debts(id) on delete set null,
  is_deleted boolean not null default false,
  updated_at timestamptz not null default now()
);

create index if not exists idx_transactions_user_date on public.transactions(user_id, tx_date desc);
create index if not exists idx_wallets_user on public.wallets(user_id);
create index if not exists idx_family_members_user on public.family_members(user_id);

-- ============================================================================
-- HELPER FUNCTION: Cek apakah target_user berada di grup keluarga yang sama
-- ============================================================================
create or replace function public.shares_family_group_with(target_user uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.family_members me
    join public.family_members peer on me.group_id = peer.group_id
    where me.user_id = auth.uid()
      and peer.user_id = target_user
  );
$$;

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.family_groups enable row level security;
alter table public.family_members enable row level security;
alter table public.wallets enable row level security;
alter table public.categories enable row level security;
alter table public.debts enable row level security;
alter table public.transactions enable row level security;

-- PROFILES: Bisa lihat diri sendiri + anggota satu grup; hanya bisa ubah milik sendiri
create policy "profiles_select_self_or_family" on public.profiles
  for select using (auth.uid() = id or public.shares_family_group_with(id));
create policy "profiles_insert_self" on public.profiles
  for insert with check (auth.uid() = id);
create policy "profiles_update_self" on public.profiles
  for update using (auth.uid() = id) with check (auth.uid() = id);

-- FAMILY GROUPS: Bisa dilihat untuk cek kode undangan & anggota grup
create policy "family_groups_select_authenticated" on public.family_groups
  for select to authenticated using (true);
create policy "family_groups_insert_creator" on public.family_groups
  for insert to authenticated with check (auth.uid() = created_by);
create policy "family_groups_update_member" on public.family_groups
  for update to authenticated using (
    exists (
      select 1 from public.family_members fm
      where fm.group_id = id and fm.user_id = auth.uid()
    )
  );

-- FAMILY MEMBERS: Lihat sesama grup, tambah/hapus keanggotaan diri sendiri
create policy "family_members_select_group" on public.family_members
  for select to authenticated using (
    user_id = auth.uid() or exists (
      select 1 from public.family_members me
      where me.group_id = family_members.group_id and me.user_id = auth.uid()
    )
  );
create policy "family_members_insert_self" on public.family_members
  for insert to authenticated with check (auth.uid() = user_id);
create policy "family_members_delete_self" on public.family_members
  for delete to authenticated using (auth.uid() = user_id);

-- WALLETS: SELECT oleh pemilik & anggota grup; INSERT/UPDATE/DELETE HANYA pemilik asli
create policy "wallets_select_family" on public.wallets
  for select using (user_id = auth.uid() or public.shares_family_group_with(user_id));
create policy "wallets_owner_insert" on public.wallets
  for insert with check (user_id = auth.uid());
create policy "wallets_owner_update" on public.wallets
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "wallets_owner_delete" on public.wallets
  for delete using (user_id = auth.uid());

-- CATEGORIES: SELECT oleh pemilik & anggota grup; mutasi HANYA pemilik asli
create policy "categories_select_family" on public.categories
  for select using (user_id = auth.uid() or public.shares_family_group_with(user_id));
create policy "categories_owner_insert" on public.categories
  for insert with check (user_id = auth.uid());
create policy "categories_owner_update" on public.categories
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "categories_owner_delete" on public.categories
  for delete using (user_id = auth.uid());

-- DEBTS: SELECT oleh pemilik & anggota grup; mutasi HANYA pemilik asli
create policy "debts_select_family" on public.debts
  for select using (user_id = auth.uid() or public.shares_family_group_with(user_id));
create policy "debts_owner_insert" on public.debts
  for insert with check (user_id = auth.uid());
create policy "debts_owner_update" on public.debts
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "debts_owner_delete" on public.debts
  for delete using (user_id = auth.uid());

-- TRANSACTIONS: SELECT oleh pemilik & anggota grup; mutasi HANYA pemilik asli
create policy "transactions_select_family" on public.transactions
  for select using (user_id = auth.uid() or public.shares_family_group_with(user_id));
create policy "transactions_owner_insert" on public.transactions
  for insert with check (user_id = auth.uid());
create policy "transactions_owner_update" on public.transactions
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "transactions_owner_delete" on public.transactions
  for delete using (user_id = auth.uid());

-- Enable Realtime untuk sinkronisasi instan antar pasangan/keluarga
alter publication supabase_realtime add table public.wallets;
alter publication supabase_realtime add table public.categories;
alter publication supabase_realtime add table public.debts;
alter publication supabase_realtime add table public.transactions;
alter publication supabase_realtime add table public.family_members;

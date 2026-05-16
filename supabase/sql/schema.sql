create extension if not exists "uuid-ossp";

create type payout_mode as enum ('UPI', 'IMPS', 'RTGS');
create type bank_account_type as enum ('SAVINGS', 'CURRENT');
create type sell_status as enum ('pending_txn', 'verified', 'queued', 'paid', 'failed');

create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  telegram_id text,
  role text not null default 'customer',
  created_at timestamptz default now()
);

create table if not exists sell_requests (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users(id) on delete cascade,
  usdt_amount numeric(18, 6) not null,
  wallet_tx_hash text,
  payout_mode payout_mode not null,
  upi_id text,
  account_number text,
  bank_name text not null,
  account_type bank_account_type not null,
  ifsc_code text not null,
  branch_name text not null,
  full_name text not null,
  phone text not null,
  telegram_id text not null,
  status sell_status not null default 'pending_txn',
  queue_release_at timestamptz not null,
  admin_note text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create index if not exists idx_sell_requests_status on sell_requests(status);
create index if not exists idx_sell_requests_created_at on sell_requests(created_at);

alter table sell_requests enable row level security;

create policy "customers read own" on sell_requests
for select using (auth.uid() = user_id);

create policy "customers insert own" on sell_requests
for insert with check (auth.uid() = user_id);

create or replace function touch_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_updated_at
before update on sell_requests
for each row execute function touch_updated_at();

alter table profiles
  add column if not exists referral_code text unique;

alter table sell_requests
  add column if not exists receipt_url text,
  add column if not exists txn_verified_at timestamptz,
  add column if not exists tx_verification_source text,
  add column if not exists referral_code_used text,
  add column if not exists referral_owner_id uuid references profiles(id);

create table if not exists device_tokens (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null,
  platform text not null,
  created_at timestamptz default now(),
  unique (user_id, token)
);

create table if not exists referral_events (
  id uuid primary key default uuid_generate_v4(),
  referrer_id uuid not null references profiles(id) on delete cascade,
  referred_user_id uuid not null references profiles(id) on delete cascade,
  sell_request_id uuid not null references sell_requests(id) on delete cascade,
  reward_status text not null default 'pending',
  created_at timestamptz default now()
);

create index if not exists idx_referral_events_referrer on referral_events(referrer_id);

create table if not exists admin_wallet_config (
  id bigint primary key,
  wallet_address text,
  wallet_send_link text,
  qr_image_url text,
  updated_at timestamptz default now()
);

create table if not exists verification_events (
  id uuid primary key default uuid_generate_v4(),
  sell_request_id uuid not null references sell_requests(id) on delete cascade,
  event_type text not null,
  message text not null,
  created_at timestamptz default now()
);

create index if not exists idx_verification_events_request on verification_events(sell_request_id, created_at desc);

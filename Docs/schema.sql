-- ============================================
-- LOVENOTE SUPABASE SCHEMA
-- Run this entire script in Supabase SQL Editor
-- ============================================

-- ============================================
-- SUPABASE PROJECT CREDENTIALS
-- ============================================
-- URL: https://cxzmirqnogklqzeufjvl.supabase.co
--
-- Anon (Public) Key (safe for client apps):
-- eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN4em1pcnFub2drbHF6ZXVmanZsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ2OTE1OTQsImV4cCI6MjA4MDI2NzU5NH0.i3-a2Czqh9aqrzsb4BD8g9H37JBL6k7s8lSimK-myhg
--
-- Service Role Key (SERVER-SIDE ONLY - never in client code):
-- eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImN4em1pcnFub2drbHF6ZXVmanZsIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2NDY5MTU5NCwiZXhwIjoyMDgwMjY3NTk0fQ.V7eJP6KsYChyDlSfgos3kFw7p19VhFkxNQ6ImQZV7Mw
-- ============================================

-- ============================================
-- 1. PROFILES TABLE
-- Extends auth.users with app-specific data
-- ============================================

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'You',
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Auto-create profile when user signs up
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'You')
  );
  return new;
end;
$$ language plpgsql security definer;

create or replace trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Update updated_at on change
create or replace function public.update_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger profiles_updated_at
  before update on public.profiles
  for each row execute function public.update_updated_at();

-- ============================================
-- 2. INVITE CODES TABLE
-- For pairing partners together
-- ============================================

create table if not exists public.invite_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  creator_id uuid not null references public.profiles(id) on delete cascade,
  redeemed_by_id uuid references public.profiles(id) on delete set null,
  redeemed_at timestamptz,
  created_at timestamptz not null default now(),
  
  constraint code_format check (char_length(code) = 6)
);

create index idx_invite_codes_code on public.invite_codes(code);
create index idx_invite_codes_creator on public.invite_codes(creator_id);

-- Function to generate a unique 6-character code
create or replace function public.generate_invite_code()
returns text as $$
declare
  new_code text;
  code_exists boolean;
begin
  loop
    -- Generate random 6-char alphanumeric (uppercase)
    new_code := upper(substring(md5(random()::text) from 1 for 6));
    
    -- Check if it exists
    select exists(select 1 from public.invite_codes where code = new_code) into code_exists;
    
    exit when not code_exists;
  end loop;
  
  return new_code;
end;
$$ language plpgsql;

-- ============================================
-- 3. PARTNERSHIPS TABLE
-- Links two users together
-- ============================================

create table if not exists public.partnerships (
  id uuid primary key default gen_random_uuid(),
  user1_id uuid not null references public.profiles(id) on delete cascade,
  user2_id uuid not null references public.profiles(id) on delete cascade,
  anniversary_date date,
  created_at timestamptz not null default now(),
  
  -- Ensure user1_id < user2_id to prevent duplicate pairs
  constraint users_ordered check (user1_id < user2_id),
  -- Each pair can only exist once
  constraint unique_partnership unique (user1_id, user2_id)
);

create index idx_partnerships_user1 on public.partnerships(user1_id);
create index idx_partnerships_user2 on public.partnerships(user2_id);

-- Helper function to get a user's partnership
create or replace function public.get_user_partnership(user_id uuid)
returns uuid as $$
  select id from public.partnerships
  where user1_id = user_id or user2_id = user_id
  limit 1;
$$ language sql stable;

-- Helper function to get a user's partner
create or replace function public.get_partner_id(user_id uuid)
returns uuid as $$
  select case
    when user1_id = user_id then user2_id
    else user1_id
  end
  from public.partnerships
  where user1_id = user_id or user2_id = user_id
  limit 1;
$$ language sql stable;

-- ============================================
-- 4. CONVERSATIONS TABLE
-- Each partnership has one conversation
-- ============================================

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  partnership_id uuid not null references public.partnerships(id) on delete cascade,
  title text,
  created_at timestamptz not null default now(),
  
  constraint one_conversation_per_partnership unique (partnership_id)
);

create index idx_conversations_partnership on public.conversations(partnership_id);

-- ============================================
-- 5. DOODLES TABLE
-- Individual drawings sent between partners
-- ============================================

create table if not exists public.doodles (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  image_url text not null,
  created_at timestamptz not null default now()
);

create index idx_doodles_conversation_created 
  on public.doodles(conversation_id, created_at desc);
create index idx_doodles_sender on public.doodles(sender_id);

-- ============================================
-- 6. SUBSCRIPTIONS TABLE
-- Managed by RevenueCat webhooks
-- One subscription covers both partners
-- ============================================

create type subscription_status as enum (
  'active',
  'expired', 
  'cancelled',
  'trial',
  'grace_period',
  'paused'
);

create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  partnership_id uuid references public.partnerships(id) on delete set null,
  purchaser_id uuid not null references public.profiles(id) on delete cascade,
  revenuecat_customer_id text not null,
  product_id text not null,
  status subscription_status not null default 'trial',
  current_period_end timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  
  constraint one_subscription_per_partnership unique (partnership_id)
);

create index idx_subscriptions_partnership on public.subscriptions(partnership_id);
create index idx_subscriptions_revenuecat on public.subscriptions(revenuecat_customer_id);

create trigger subscriptions_updated_at
  before update on public.subscriptions
  for each row execute function public.update_updated_at();

-- Helper to check if a user has active subscription
-- Checks both partnership subscriptions and individual subscriptions (after disconnect)
create or replace function public.user_has_active_subscription(user_id uuid)
returns boolean as $$
  select exists(
    select 1 from public.subscriptions s
    left join public.partnerships p on s.partnership_id = p.id
    where (
      -- User is purchaser directly (covers disconnected subscriptions)
      s.purchaser_id = user_id
      -- Or user is in the partnership
      or p.user1_id = user_id 
      or p.user2_id = user_id
    )
      and s.status in ('active', 'trial', 'grace_period')
      and (s.current_period_end is null or s.current_period_end > now())
  );
$$ language sql stable;

-- ============================================
-- 7. DEVICE TOKENS TABLE
-- For push notifications
-- ============================================

create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  apns_token text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  
  constraint unique_user_token unique (user_id, apns_token)
);

create index idx_device_tokens_user on public.device_tokens(user_id);

create trigger device_tokens_updated_at
  before update on public.device_tokens
  for each row execute function public.update_updated_at();

-- ============================================
-- 8. REDEEM INVITE CODE FUNCTION
-- Call this when a user enters a partner's code
-- ============================================

create or replace function public.redeem_invite_code(
  invite_code text,
  redeemer_id uuid
)
returns json as $$
declare
  v_invite_record record;
  v_partnership_id uuid;
  v_conversation_id uuid;
  v_user1 uuid;
  v_user2 uuid;
begin
  -- Find the invite code
  select * into v_invite_record
  from public.invite_codes
  where code = upper(invite_code)
    and redeemed_by_id is null;
  
  if not found then
    return json_build_object('success', false, 'error', 'Invalid or already used code');
  end if;
  
  -- Can't redeem your own code
  if v_invite_record.creator_id = redeemer_id then
    return json_build_object('success', false, 'error', 'Cannot redeem your own code');
  end if;
  
  -- Check if either user already has a partner
  if exists(
    select 1 from public.partnerships 
    where user1_id = redeemer_id or user2_id = redeemer_id
       or user1_id = v_invite_record.creator_id or user2_id = v_invite_record.creator_id
  ) then
    return json_build_object('success', false, 'error', 'One of the users already has a partner');
  end if;
  
  -- Order the UUIDs for the constraint
  if redeemer_id < v_invite_record.creator_id then
    v_user1 := redeemer_id;
    v_user2 := v_invite_record.creator_id;
  else
    v_user1 := v_invite_record.creator_id;
    v_user2 := redeemer_id;
  end if;
  
  -- Create partnership
  insert into public.partnerships (user1_id, user2_id)
  values (v_user1, v_user2)
  returning id into v_partnership_id;
  
  -- Create conversation
  insert into public.conversations (partnership_id, title)
  values (v_partnership_id, 'Love Notes')
  returning id into v_conversation_id;
  
  -- Mark code as redeemed
  update public.invite_codes
  set redeemed_by_id = redeemer_id,
      redeemed_at = now()
  where id = v_invite_record.id;
  
  return json_build_object(
    'success', true,
    'partnership_id', v_partnership_id,
    'conversation_id', v_conversation_id
  );
end;
$$ language plpgsql security definer;

-- ============================================
-- 9. DISCONNECT PARTNERSHIP FUNCTION
-- Call this when a user wants to disconnect from their partner
-- Subscription transfers to purchaser (partnership_id becomes null)
-- ============================================

create or replace function public.disconnect_partnership(
  requesting_user_id uuid
)
returns json as $$
declare
  v_partnership_id uuid;
  v_partner_id uuid;
begin
  -- Find the user's partnership
  select id into v_partnership_id
  from public.partnerships
  where user1_id = requesting_user_id or user2_id = requesting_user_id;
  
  if v_partnership_id is null then
    return json_build_object('success', false, 'error', 'No partnership found');
  end if;
  
  -- Get partner ID for the response
  select public.get_partner_id(requesting_user_id) into v_partner_id;
  
  -- Subscription will automatically have partnership_id set to null
  -- due to ON DELETE SET NULL, keeping the purchaser's subscription active
  
  -- Delete the partnership (cascades to conversations and doodles)
  delete from public.partnerships where id = v_partnership_id;
  
  return json_build_object(
    'success', true,
    'disconnected_from', v_partner_id
  );
end;
$$ language plpgsql security definer;

-- ============================================
-- 10. ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS on all tables
alter table public.profiles enable row level security;
alter table public.invite_codes enable row level security;
alter table public.partnerships enable row level security;
alter table public.conversations enable row level security;
alter table public.doodles enable row level security;
alter table public.subscriptions enable row level security;
alter table public.device_tokens enable row level security;

-- PROFILES POLICIES
create policy "Users can view own profile"
  on public.profiles for select
  using (auth.uid() = id);

create policy "Users can view partner profile"
  on public.profiles for select
  using (id = public.get_partner_id(auth.uid()));

create policy "Users can update own profile"
  on public.profiles for update
  using (auth.uid() = id);

-- INVITE CODES POLICIES
create policy "Users can view own invite codes"
  on public.invite_codes for select
  using (auth.uid() = creator_id);

create policy "Users can create invite codes"
  on public.invite_codes for insert
  with check (auth.uid() = creator_id);

create policy "Anyone can view codes for redemption"
  on public.invite_codes for select
  using (redeemed_by_id is null);

-- PARTNERSHIPS POLICIES
create policy "Users can view own partnership"
  on public.partnerships for select
  using (auth.uid() = user1_id or auth.uid() = user2_id);

create policy "Users can update own partnership"
  on public.partnerships for update
  using (auth.uid() = user1_id or auth.uid() = user2_id);

-- CONVERSATIONS POLICIES
create policy "Users can view own conversations"
  on public.conversations for select
  using (
    partnership_id in (
      select id from public.partnerships
      where user1_id = auth.uid() or user2_id = auth.uid()
    )
  );

-- DOODLES POLICIES
create policy "Users can view doodles in their conversations"
  on public.doodles for select
  using (
    conversation_id in (
      select c.id from public.conversations c
      join public.partnerships p on c.partnership_id = p.id
      where p.user1_id = auth.uid() or p.user2_id = auth.uid()
    )
  );

create policy "Users can insert doodles in their conversations"
  on public.doodles for insert
  with check (
    auth.uid() = sender_id
    and conversation_id in (
      select c.id from public.conversations c
      join public.partnerships p on c.partnership_id = p.id
      where p.user1_id = auth.uid() or p.user2_id = auth.uid()
    )
  );

-- SUBSCRIPTIONS POLICIES
-- Users can view subscription if they're the purchaser OR in the partnership
create policy "Users can view own subscription"
  on public.subscriptions for select
  using (
    purchaser_id = auth.uid()
    or partnership_id in (
      select id from public.partnerships
      where user1_id = auth.uid() or user2_id = auth.uid()
    )
  );

-- DEVICE TOKENS POLICIES
create policy "Users can manage own device tokens"
  on public.device_tokens for all
  using (auth.uid() = user_id);


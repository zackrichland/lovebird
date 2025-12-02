# Supabase Schema

This document describes the Supabase schema needed for the app.

We use:
- `conversations` table
- `doodles` table
- Storage bucket: `doodles`

## Tables

### conversations

```sql
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  title text,
  created_at timestamptz not null default now()
);
```

### doodles

```sql
create table if not exists public.doodles (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id text not null,
  image_url text not null,
  created_at timestamptz not null default now()
);
```

Index for faster queries:

```sql
create index if not exists idx_doodles_conversation_created
on public.doodles (conversation_id, created_at desc);
```

## Storage

Create a storage bucket:
- Name: `doodles`
- Public: `true` (for now; we can lock this down later)

Images are stored as PNGs with paths like:
`{conversation_id}/{doodle_id}.png`

## Realtime

Enable Realtime on the `doodles` table.
The client will subscribe to `INSERT` events filtered on `conversation_id`.


-- Vitrine Nexo: estrutura inicial do Supabase
-- Execute este arquivo no SQL Editor do seu projeto Supabase.
-- IMPORTANTE: nunca coloque a chave service_role no HTML ou em mensagens.

create extension if not exists pgcrypto;

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  nome text not null,
  preco text not null default '',
  descricao text not null default '',
  foto_url text not null,
  link text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint products_link_http check (link ~* '^https?://'),
  constraint products_photo_http check (foto_url ~* '^https?://')
);

create index if not exists products_created_at_idx
  on public.products (created_at desc);

alter table public.products enable row level security;

drop policy if exists "Visitors can read products" on public.products;
create policy "Visitors can read products"
  on public.products for select
  to anon, authenticated
  using (true);

drop policy if exists "Owners can insert own products" on public.products;
create policy "Owners can insert own products"
  on public.products for insert
  to authenticated
  with check (auth.uid() = owner_id);

drop policy if exists "Owners can update own products" on public.products;
create policy "Owners can update own products"
  on public.products for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

drop policy if exists "Owners can delete own products" on public.products;
create policy "Owners can delete own products"
  on public.products for delete
  to authenticated
  using (auth.uid() = owner_id);

-- Bucket público apenas para leitura das imagens dos produtos.
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do update set public = true;

drop policy if exists "Public can view product images" on storage.objects;
create policy "Public can view product images"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'product-images');

drop policy if exists "Owners can upload product images to own folder" on storage.objects;
create policy "Owners can upload product images to own folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'product-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Owners can update product images in own folder" on storage.objects;
create policy "Owners can update product images in own folder"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'product-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'product-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Owners can delete product images in own folder" on storage.objects;
create policy "Owners can delete product images in own folder"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'product-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

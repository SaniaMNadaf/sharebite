-- Supabase SQL migration for forum_posts table

create table if not exists public.forum_posts (
  id bigserial primary key,
  user_id uuid references auth.users(id) on delete cascade,
  username text not null,
  category text not null default 'General',
  content_text text not null,
  image_url text,
  comment_count integer not null default 0,
  likes_count integer not null default 0,
  created_at timestamp with time zone default timezone('utc', now()) not null
);

alter table public.forum_posts enable row level security;

create policy "Allow authenticated users to select forum posts"
  on public.forum_posts
  for select
  using (auth.role() = 'authenticated');

create policy "Allow authenticated users to insert forum posts"
  on public.forum_posts
  for insert
  with check (auth.role() = 'authenticated' and user_id = auth.uid());

create policy "Allow authenticated users to update likes_count"
  on public.forum_posts
  for update
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

create policy "Allow authenticated users to update comment_count"
  on public.forum_posts
  for update
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

create policy "Allow authenticated users to delete own posts"
  on public.forum_posts
  for delete
  using (auth.role() = 'authenticated' and user_id = auth.uid());

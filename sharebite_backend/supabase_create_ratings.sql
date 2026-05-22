-- Supabase SQL: Create `ratings` table and basic RLS policies

CREATE TABLE IF NOT EXISTS public.ratings (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  restaurant_id TEXT NOT NULL,
  user_id TEXT NOT NULL,
  rating SMALLINT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ratings_restaurant_idx ON public.ratings (restaurant_id);
CREATE INDEX IF NOT EXISTS ratings_user_idx ON public.ratings (user_id);

-- OPTIONAL: Uncomment to enforce one rating per user per restaurant
-- ALTER TABLE public.ratings ADD CONSTRAINT one_rating_per_user_per_restaurant UNIQUE (restaurant_id, user_id);

-- Enable Row Level Security
ALTER TABLE public.ratings ENABLE ROW LEVEL SECURITY;

-- Public read access (so your app can read ratings without extra auth)
CREATE POLICY public_select ON public.ratings
  FOR SELECT
  USING (true);

-- Allow authenticated users to INSERT ratings where auth.uid() == user_id
CREATE POLICY insert_own ON public.ratings
  FOR INSERT
  WITH CHECK (auth.uid()::text = user_id);

-- Allow authenticated users to UPDATE/DELETE their own ratings
CREATE POLICY update_own ON public.ratings
  FOR UPDATE
  USING (auth.uid()::text = user_id)
  WITH CHECK (auth.uid()::text = user_id);

CREATE POLICY delete_own ON public.ratings
  FOR DELETE
  USING (auth.uid()::text = user_id);

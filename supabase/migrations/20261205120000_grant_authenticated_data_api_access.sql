grant select, insert, delete on table public.saved_movies to authenticated;
grant select, insert on table public.ai_requests to authenticated;
notify pgrst, 'reload schema';

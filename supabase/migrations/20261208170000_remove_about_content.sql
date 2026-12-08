-- The About page was removed from the app, along with its route, menu entry,
-- localization keys and content-studio block. Drop the stored copy too so no
-- environment keeps a reference to a screen that no longer exists.
delete from public.content_blocks where key = 'about_body';

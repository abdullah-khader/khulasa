begin;

grant select (file_path)
on table public.notes
to service_role;

commit;
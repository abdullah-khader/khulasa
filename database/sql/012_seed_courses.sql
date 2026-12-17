insert into public.courses (college_id, name, code)
values (
    'b9606741-a019-435b-96f3-7c9358a25888',
    'هندسة تطبيقات الجوال والويب',
    'SE3104'
)
on conflict (college_id, code) do nothing
returning *;
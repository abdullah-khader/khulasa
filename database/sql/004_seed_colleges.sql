-- Insert initial college data
INSERT INTO public.colleges (university_id, name)
SELECT id, 'كلية الحاسبات'
FROM public.universities
WHERE name = 'جامعة أم القرى';
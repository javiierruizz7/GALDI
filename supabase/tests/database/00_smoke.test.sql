begin;
select plan(2);

select has_schema('public', 'existe el esquema public');
select has_schema('auth', 'existe el esquema auth de Supabase');

select * from finish();
rollback;

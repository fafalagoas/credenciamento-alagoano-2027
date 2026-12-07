-- Credenciamento Alagoano 2027 — rodar uma vez no SQL Editor do Supabase.
-- Público (anon) só ENVIA. Equipe FAF (usuários em Authentication) lê, aprova e libera vagas.

-- Clubes do campeonato e quantas credenciais cada um pode enviar (10 livres).
create table if not exists public.clubes (
  slug     text primary key,
  nome     text not null,
  limite   int  not null default 10 check (limite >= 0)
);
insert into public.clubes (slug, nome) values
  ('asa','ASA'),('coruripe','Coruripe'),('crb','CRB'),('csa','CSA'),
  ('cruzeiro','Cruzeiro'),('murici','Murici'),('penedense','Penedense'),('sporting','Sporting')
on conflict (slug) do nothing;

create table if not exists public.credenciados (
  id         uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  clube      text not null references public.clubes(slug),
  responsavel text check (char_length(responsavel) <= 80),
  contato    text check (char_length(contato) <= 120),
  nome       text not null check (char_length(nome) between 2 and 80),
  funcao     text not null check (char_length(funcao) between 2 and 80),
  foto_path  text not null,
  status     text not null default 'pendente' check (status in ('pendente','aprovado','recusado'))
);

-- Pedidos de vagas extras (botão "Solicitar mais").
create table if not exists public.pedidos_extra (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  clube       text not null references public.clubes(slug),
  quantidade  int  not null check (quantidade between 1 and 50),
  motivo      text check (char_length(motivo) <= 500),
  responsavel text check (char_length(responsavel) <= 80),
  contato     text check (char_length(contato) <= 120),
  status      text not null default 'pendente' check (status in ('pendente','aprovado','recusado'))
);

-- Limite aplicado no banco: recusados não contam.
create or replace function public.checa_limite() returns trigger language plpgsql security definer set search_path = public as $$
declare usados int; lim int;
begin
  select limite into lim from clubes where slug = new.clube;
  select count(*) into usados from credenciados where clube = new.clube and status <> 'recusado';
  if usados >= lim then
    raise exception 'LIMITE: o clube já usou % de % credenciais. Solicite mais vagas.', usados, lim;
  end if;
  return new;
end $$;
drop trigger if exists limite_clube on public.credenciados;
create trigger limite_clube before insert on public.credenciados for each row execute function public.checa_limite();

-- Ao aprovar um pedido extra, o limite do clube sobe automaticamente.
create or replace function public.aplica_extra() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'aprovado' and old.status <> 'aprovado' then
    update clubes set limite = limite + new.quantidade where slug = new.clube;
  elsif old.status = 'aprovado' and new.status <> 'aprovado' then
    update clubes set limite = greatest(10, limite - old.quantidade) where slug = new.clube;
  end if;
  return new;
end $$;
drop trigger if exists extra_aprovado on public.pedidos_extra;
create trigger extra_aprovado after update on public.pedidos_extra for each row execute function public.aplica_extra();

-- Uso por clube, sem expor dados pessoais ao público.
create or replace function public.uso_clube(p_clube text) returns table(usados int, limite int)
language sql security definer set search_path = public stable as $$
  select (select count(*)::int from credenciados where clube = p_clube and status <> 'recusado'),
         (select c.limite from clubes c where c.slug = p_clube);
$$;
grant execute on function public.uso_clube(text) to anon, authenticated;

alter table public.clubes        enable row level security;
alter table public.credenciados  enable row level security;
alter table public.pedidos_extra enable row level security;

create policy "todos veem clubes"   on public.clubes for select using (true);
create policy "faf edita clubes"    on public.clubes for all to authenticated using (true) with check (true);

create policy "publico envia"       on public.credenciados for insert to anon with check (status = 'pendente');
create policy "faf modera"          on public.credenciados for all to authenticated using (true) with check (true);

create policy "publico pede extra"  on public.pedidos_extra for insert to anon with check (status = 'pendente');
create policy "faf modera pedidos"  on public.pedidos_extra for all to authenticated using (true) with check (true);

-- Fotos: bucket privado, só imagens até 5 MB.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('credenciamento', 'credenciamento', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;
create policy "publico sobe fotos" on storage.objects for insert to anon with check (bucket_id = 'credenciamento');
create policy "faf ve fotos"       on storage.objects for select to authenticated using (bucket_id = 'credenciamento');
create policy "faf apaga fotos"    on storage.objects for delete to authenticated using (bucket_id = 'credenciamento');

-- Permissões de API (as regras acima continuam valendo) e tempo real para o painel.
grant select on public.clubes to anon, authenticated;
grant insert on public.credenciados, public.pedidos_extra to anon;
grant all on public.clubes, public.credenciados, public.pedidos_extra to authenticated;
alter publication supabase_realtime add table public.credenciados, public.pedidos_extra;

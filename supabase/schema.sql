-- Baby Shower de Franco Salvador
-- Ejecuta TODO este archivo en Supabase > SQL Editor > New query.
-- Publicación preparada para invitados anónimos con permisos mínimos.

create extension if not exists pgcrypto;

create table if not exists public.guest_confirmations (
  id uuid primary key default gen_random_uuid(),
  guest_name text not null check (char_length(btrim(guest_name)) between 2 and 70),
  attending boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.gift_catalog (
  id text primary key,
  name text not null,
  sort_order integer not null unique
);

-- Solo contiene el identificador del regalo reservado; no expone el nombre del invitado.
create table if not exists public.gift_reservations (
  gift_id text primary key references public.gift_catalog(id),
  reserved_at timestamptz not null default now()
);

-- Detalle privado: los invitados anónimos no pueden consultar esta tabla.
create table if not exists public.gift_reservation_details (
  gift_id text primary key references public.gift_reservations(gift_id) on delete cascade,
  guest_id uuid not null references public.guest_confirmations(id),
  guest_name text not null,
  reserved_at timestamptz not null default now()
);

insert into public.gift_catalog (id, name, sort_order) values
  ('almohada-antireflujo','Almohada antirreflujo',1),
  ('coche','Coche',2),
  ('colecho','Colecho',3),
  ('banera','Bañera',4),
  ('fular','Fular',5),
  ('toallas-bano','Toallas de baño',6),
  ('corral-juego','Corral de juego',7),
  ('termometro-digital','Termómetro digital',8),
  ('mantas','Mantas',9),
  ('champu-talco','Champú y talco para bebés',10),
  ('set-limpieza','Set de limpieza',11),
  ('toallas-humedas','Toallas húmedas sin alcohol (Water Wipes)',12),
  ('calentador-toallas','Calentador de toallas',13),
  ('biberones-anticolicos','Biberones anticólicos',14),
  ('cremas-aceite','Cremas y aceite para bebé',15),
  ('gorro-medias-baberos','Gorro, medias y baberos',16),
  ('mochila-panalera','Mochila pañalera',17),
  ('conjunto-primer-dia','Conjunto primer día',18),
  ('manta-gruesa-algodon','Manta gruesa de algodón',19),
  ('manta-delgada-algodon','Manta delgada de algodón',20),
  ('panales-rn','Pañales RN',21),
  ('panales-3-6m','Pañales 3 a 6 meses',22),
  ('panales-6-9m','Pañales 6 a 9 meses',23),
  ('juguetes-estimulacion','Juguetes variados de estimulación',24)
on conflict (id) do update set name = excluded.name, sort_order = excluded.sort_order;

alter table public.guest_confirmations enable row level security;
alter table public.gift_catalog enable row level security;
alter table public.gift_reservations enable row level security;
alter table public.gift_reservation_details enable row level security;

-- Reinicia grants para que los invitados solo tengan lectura pública del catálogo
-- y del estado de reserva. No pueden leer nombres de invitados.
revoke all on table public.guest_confirmations from public, anon, authenticated;
revoke all on table public.gift_catalog from public, anon, authenticated;
revoke all on table public.gift_reservations from public, anon, authenticated;
revoke all on table public.gift_reservation_details from public, anon, authenticated;
grant select on table public.gift_catalog to anon, authenticated;
grant select (gift_id) on table public.gift_reservations to anon, authenticated;

drop policy if exists "Anyone can view gift catalog" on public.gift_catalog;
create policy "Anyone can view gift catalog"
  on public.gift_catalog for select to anon, authenticated using (true);

drop policy if exists "Anyone can view reserved gift ids" on public.gift_reservations;
create policy "Anyone can view reserved gift ids"
  on public.gift_reservations for select to anon, authenticated using (true);

-- Habilita las notificaciones en tiempo real para que la lista se actualice
-- cuando otro invitado reserve un regalo. En proyectos Supabase estándar
-- la publicación supabase_realtime ya existe.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'gift_reservations'
     ) then
    execute 'alter publication supabase_realtime add table public.gift_reservations';
  end if;
end;
$$;

-- Los invitados registran su asistencia mediante esta función, no por acceso directo a la tabla.
create or replace function public.register_attendance(p_guest_name text, p_attending boolean)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  new_guest_id uuid;
  cleaned_name text;
begin
  cleaned_name := regexp_replace(btrim(coalesce(p_guest_name, '')), '\s+', ' ', 'g');
  if char_length(cleaned_name) < 2 or char_length(cleaned_name) > 70 then
    raise exception 'El nombre debe tener entre 2 y 70 caracteres';
  end if;
  if p_attending is distinct from true then
    raise exception 'Esta función registra confirmaciones de asistencia';
  end if;
  insert into public.guest_confirmations (guest_name, attending)
  values (cleaned_name, true)
  returning id into new_guest_id;
  return new_guest_id;
end;
$$;

-- Reserva varios regalos dentro de una transacción. La clave primaria gift_id
-- impide que dos invitados reserven el mismo artículo simultáneamente.
create or replace function public.reserve_gifts(p_guest_id uuid, p_gift_ids text[])
returns table(gift_id text, reserved boolean)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  gift_to_reserve text;
  inserted_gift_id text;
  guest_record public.guest_confirmations%rowtype;
begin
  select * into guest_record
  from public.guest_confirmations
  where id = p_guest_id and attending = true;

  if not found then
    raise exception 'Primero registra tu asistencia';
  end if;

  if p_gift_ids is null or coalesce(array_length(p_gift_ids, 1), 0) = 0 then
    raise exception 'Selecciona al menos un regalo';
  end if;

  if array_length(p_gift_ids, 1) > 24 then
    raise exception 'La selección supera el número de artículos de la lista';
  end if;

  for gift_to_reserve in
    select distinct unnest(p_gift_ids)
  loop
    inserted_gift_id := null;
    insert into public.gift_reservations as gr (gift_id)
    select gc.id from public.gift_catalog gc where gc.id = gift_to_reserve
    on conflict (gift_id) do nothing
    returning gr.gift_id into inserted_gift_id;

    if inserted_gift_id is not null then
      insert into public.gift_reservation_details (gift_id, guest_id, guest_name)
      values (inserted_gift_id, guest_record.id, guest_record.guest_name);
      return query select inserted_gift_id, true;
    else
      return query select gift_to_reserve, false;
    end if;
  end loop;
end;
$$;

revoke all on function public.register_attendance(text, boolean) from public;
revoke all on function public.reserve_gifts(uuid, text[]) from public;
grant execute on function public.register_attendance(text, boolean) to anon, authenticated;
grant execute on function public.reserve_gifts(uuid, text[]) to anon, authenticated;

-- Importante: no conceder SELECT a anon/authenticated sobre guest_confirmations
-- ni gift_reservation_details. Solo el propietario del proyecto podrá revisarlas
-- desde el Dashboard de Supabase hasta que configuremos un panel de administración seguro.

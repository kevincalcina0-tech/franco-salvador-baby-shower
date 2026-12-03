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
  guest_name text,
  reserved_at timestamptz not null default now()
);

-- Detalle privado: los invitados anónimos no pueden consultar esta tabla.
create table if not exists public.gift_reservation_details (
  gift_id text primary key references public.gift_reservations(gift_id) on delete cascade,
  guest_id uuid not null references public.guest_confirmations(id),
  guest_name text not null,
  reserved_at timestamptz not null default now()
);

-- Agrega el nombre al registro visible en el Table Editor, también en proyectos existentes.
alter table public.gift_reservations add column if not exists guest_name text;
update public.gift_reservations as reservations
set guest_name = details.guest_name
from public.gift_reservation_details as details
where details.gift_id = reservations.gift_id
  and reservations.guest_name is distinct from details.guest_name;

insert into public.gift_catalog (id, name, sort_order) values
  ('eucerin-shampoo','Shampoo Eucerin',1),
  ('panal-huggies-dermacare-p-01','Pañal Huggies Dermacare – talla P (1 de 2)',2),
  ('ropita-algodon-pima-tallas-2-4-6','Ropita de algodón Pima – tallas 2, 4 y 6 a más',3),
  ('termometro','Termómetro',4),
  ('banera-con-termometro','Bañera con termómetro',5),
  ('coche','Coche',6),
  ('corralito-de-juego','Corralito de juego',7),
  ('cojin-de-lactancia','Cojín de lactancia',8),
  ('mecedora','Mecedora',9),
  ('biberon-de-vidrio','Biberón de vidrio',10),
  ('cuna','Cuna',11),
  ('comoda','Cómoda',12),
  ('set-de-limpieza','Set de limpieza',13),
  ('set-toalla-bano-celeste','Set de toalla de baño celeste',14),
  ('mesa-de-comer','Mesa de comer',15),
  ('mantita-algodon-pima','Mantita de algodón Pima',16),
  ('mantita-gruesa','Mantita gruesa',17),
  ('set-toalla-bano-blanco','Set de toalla de baño blanco',18),
  ('set-toalla-bano-amarillo','Set de toalla de baño amarillo',19),
  ('fular','Fular',20),
  ('ropita-pima-talla-2-celeste','Ropita de algodón Pima – talla 2, celeste',21),
  ('ropita-pima-talla-2-beige','Ropita de algodón Pima – talla 2, beige',22),
  ('ropita-pima-talla-2-blanco','Ropita de algodón Pima – talla 2, blanco',23),
  ('ropita-pima-talla-4-celeste','Ropita de algodón Pima – talla 4, celeste',24),
  ('ropita-pima-talla-4-amarillo','Ropita de algodón Pima – talla 4, amarillo',25),
  ('ropita-pima-talla-4-verde','Ropita de algodón Pima – talla 4, verde',26),
  ('ropita-pima-talla-4-azul','Ropita de algodón Pima – talla 4, azul',27),
  ('ropita-pima-talla-4-beige','Ropita de algodón Pima – talla 4, beige',28),
  ('ropita-pima-talla-6-celeste','Ropita de algodón Pima – talla 6, celeste',29),
  ('ropita-pima-talla-6-amarillo','Ropita de algodón Pima – talla 6, amarillo',30),
  ('ropita-pima-talla-6-verde','Ropita de algodón Pima – talla 6, verde',31),
  ('ropita-pima-talla-6-azul','Ropita de algodón Pima – talla 6, azul',32),
  ('ropita-pima-talla-6-beige','Ropita de algodón Pima – talla 6, beige',33),
  ('ropita-pima-talla-8-celeste','Ropita de algodón Pima – talla 8, celeste',34),
  ('mantita-pima-beige','Mantita de algodón Pima – beige',35),
  ('mantita-pima-celeste','Mantita de algodón Pima – celeste',36),
  ('panal-huggies-dermacare-p-02','Pañal Huggies Dermacare – talla P (2 de 2)',37),
  ('panal-huggies-dermacare-m-01','Pañal Huggies Dermacare – talla M (1 de 4)',38),
  ('panal-huggies-dermacare-m-02','Pañal Huggies Dermacare – talla M (2 de 4)',39),
  ('panal-huggies-dermacare-m-03','Pañal Huggies Dermacare – talla M (3 de 4)',40),
  ('panal-huggies-dermacare-m-04','Pañal Huggies Dermacare – talla M (4 de 4)',41),
  ('aspirador-nasal','Aspirador nasal',42),
  ('termo-bebe','Termo para bebé',43),
  ('set-limpieza-biberones','Set de limpieza de biberones',44),
  ('set-alimentacion','Set de alimentación',45),
  ('bolso-panalera','Bolso pañalera',46),
  ('gimnasio-bebe','Gimnasio para bebé',47),
  ('eucerin-baby-crema-corporal','Eucerin Baby – crema corporal',48),
  ('juguetes-estimulacion','Juguetes para la estimulación',49),
  ('silla-auto-bebe','Silla de auto para bebé',50),
  ('biberon-vidrio-mediano','Biberón de vidrio mediano',51),
  ('saquito-para-dormir','Saquito (bolsita) para dormir',52),
  ('set-gorra-medias-baberos','Set de gorra, medias y baberos',53),
  ('canguro-para-bebe','Canguro para bebé',54)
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

-- Reemplazo de reserve_gifts: evita la ambigüedad entre el parámetro de salida gift_id
-- y la columna gift_id de gift_reservations.
create or replace function public.reserve_gifts(p_guest_id uuid, p_gift_ids text[])
returns table(gift_id text, reserved boolean)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_gift_to_reserve text;
  v_inserted_gift_id text;
  v_guest_record public.guest_confirmations%rowtype;
begin
  select gc.* into v_guest_record
  from public.guest_confirmations as gc
  where gc.id = p_guest_id and gc.attending = true;

  if not found then
    raise exception 'Primero registra tu asistencia';
  end if;
  if p_gift_ids is null or coalesce(array_length(p_gift_ids, 1), 0) = 0 then
    raise exception 'Selecciona al menos un regalo';
  end if;
  if array_length(p_gift_ids, 1) > 54 then
    raise exception 'La selección supera el número de artículos de la lista';
  end if;

  for v_gift_to_reserve in
    select distinct gift_input.gift_id
    from unnest(p_gift_ids) as gift_input(gift_id)
  loop
    v_inserted_gift_id := null;
    insert into public.gift_reservations as reservation (gift_id, guest_name)
    select catalog.id, v_guest_record.guest_name
    from public.gift_catalog as catalog
    where catalog.id = v_gift_to_reserve
    on conflict on constraint gift_reservations_pkey do nothing
    returning reservation.gift_id into v_inserted_gift_id;

    if v_inserted_gift_id is not null then
      insert into public.gift_reservation_details (gift_id, guest_id, guest_name)
      values (v_inserted_gift_id, v_guest_record.id, v_guest_record.guest_name);
      return query select v_inserted_gift_id, true;
    else
      return query select v_gift_to_reserve, false;
    end if;
  end loop;
end;
$$;

revoke all on function public.reserve_gifts(uuid, text[]) from public;
grant execute on function public.reserve_gifts(uuid, text[]) to anon, authenticated;
revoke all on function public.reserve_gifts(uuid, text[]) from public;
grant execute on function public.reserve_gifts(uuid, text[]) to anon, authenticated;

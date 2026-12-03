-- Migración ADITIVA: incorpora 12 regalos nuevos sin borrar reservas ni invitados.
-- Ejecutar una sola vez en Supabase > SQL Editor. Se puede volver a ejecutar sin duplicar estos IDs.
begin;

-- Garantiza la columna de nombre para reservas existentes y futuras.
alter table public.gift_reservations add column if not exists guest_name text;
update public.gift_reservations as reservations
set guest_name = details.guest_name
from public.gift_reservation_details as details
where details.gift_id = reservations.gift_id
  and reservations.guest_name is distinct from details.guest_name;

-- Inserta únicamente los artículos nuevos. No elimina ni modifica reservas existentes.
insert into public.gift_catalog (id, name, sort_order) values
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
  ('set-gorra-medias-baberos','Set de gorra, medias y baberos',53)
on conflict do nothing;

-- Actualiza el límite técnico para permitir el catálogo ampliado.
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
  if array_length(p_gift_ids, 1) > 53 then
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

commit;

-- Ejecutar una sola vez en Supabase > SQL Editor para actualizar una base existente.
-- Agrega el nombre del invitado a gift_reservations sin exponerlo a visitantes.
begin;

alter table public.gift_reservations
  add column if not exists guest_name text;

-- Completa el nombre de las reservas que ya existen.
update public.gift_reservations as reservations
set guest_name = details.guest_name
from public.gift_reservation_details as details
where details.gift_id = reservations.gift_id
  and reservations.guest_name is distinct from details.guest_name;

-- Las nuevas reservas también guardarán el nombre en gift_reservations.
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
  if array_length(p_gift_ids, 1) > 41 then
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

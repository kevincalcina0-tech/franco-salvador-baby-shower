-- ACTUALIZACIÓN DEL CATÁLOGO DEL BABY SHOWER DE FRANCO SALVADOR
-- Esta migración sustituye los 24 regalos anteriores por los 41 de la hoja "Detalles".
--
-- IMPORTANTE:
-- 1) La operación LIBERA TODAS las reservas actuales de regalos.
-- 2) Por ON DELETE CASCADE también elimina sus filas de gift_reservation_details.
-- 3) NO elimina los nombres ni las confirmaciones de asistencia en guest_confirmations.
-- 4) Ejecutar una sola vez desde Supabase > SQL Editor con una cuenta administradora.
--
-- Revisa primero los datos actuales en Table Editor. Si necesitas conservar reservas reales,
-- no ejecutes esta migración hasta decidir cómo trasladarlas al nuevo catálogo.

begin;

delete from public.gift_reservations;
delete from public.gift_catalog;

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
  ('panal-huggies-dermacare-m-04','Pañal Huggies Dermacare – talla M (4 de 4)',41);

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
    insert into public.gift_reservations as reservation (gift_id)
    select catalog.id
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

-- Verificación posterior (ejecutar como consulta aparte):
-- select count(*) as total_regalos from public.gift_catalog; -- debe devolver 41
-- select count(*) as regalos_reservados from public.gift_reservations; -- debe devolver 0

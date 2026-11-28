-- ADMINISTRACIÓN DEL BABY SHOWER DE FRANCO SALVADOR
-- Ejecutar únicamente desde Supabase > SQL Editor con una cuenta administradora.
-- Las consultas de lectura no modifican datos. Las operaciones DELETE están comentadas
-- para evitar borrados accidentales: revisar UUID e identificadores antes de habilitarlas.

-- 1) Revisar todos los invitados que confirmaron.
select id, guest_name, attending, created_at
from public.guest_confirmations
order by created_at desc;

-- 2) Revisar qué regalo reservó cada invitado (información privada de administración).
select
  d.guest_id,
  d.guest_name,
  c.id as gift_id,
  c.name as regalo,
  d.reserved_at as fecha_reserva
from public.gift_reservation_details as d
join public.gift_catalog as c on c.id = d.gift_id
order by d.guest_name, c.sort_order;

-- 3) Resumen por persona: cantidad de regalos y lista de artículos.
-- Ordena primero a quienes reservaron más regalos.
select
  d.guest_id,
  d.guest_name,
  count(distinct d.gift_id) as regalos_reservados,
  string_agg(c.name, ', ' order by c.sort_order) as lista_de_regalos
from public.gift_reservation_details as d
join public.gift_catalog as c on c.id = d.gift_id
group by d.guest_id, d.guest_name
order by regalos_reservados desc, d.guest_name;

-- 4) Detectar si alguien reservó toda la lista (actualmente hay 24 artículos).
select
  d.guest_id,
  d.guest_name,
  count(distinct d.gift_id) as regalos_reservados
from public.gift_reservation_details as d
group by d.guest_id, d.guest_name
having count(distinct d.gift_id) >= (select count(*) from public.gift_catalog)
order by regalos_reservados desc;

-- 5) Ver qué regalos siguen disponibles.
select c.id, c.name
from public.gift_catalog as c
left join public.gift_reservations as r on r.gift_id = c.id
where r.gift_id is null
order by c.sort_order;

-- 6) Resumen general.
select
  (select count(*) from public.guest_confirmations where attending = true) as invitados_confirmados,
  (select count(*) from public.gift_reservations) as regalos_reservados,
  (select count(*) from public.gift_catalog) as regalos_en_lista,
  (select count(*) from public.gift_catalog) -
  (select count(*) from public.gift_reservations) as regalos_disponibles;

-- ---------------------------------------------------------------------------
-- CORRECCIONES / BORRADOS MANUALES
-- Ejecutar solo después de reemplazar el identificador por el correcto.
-- Un DELETE de gift_reservations elimina automáticamente el detalle asociado
-- gracias a ON DELETE CASCADE.

-- A) Liberar UN regalo reservado por error:
-- delete from public.gift_reservations
-- where gift_id = 'panales-rn';

-- B) Eliminar a UN invitado y liberar todos los regalos que reservó:
-- BEGIN;
-- delete from public.gift_reservations as r
-- using public.gift_reservation_details as d
-- where r.gift_id = d.gift_id
--   and d.guest_id = 'REEMPLAZAR-POR-UUID-DEL-INVITADO'::uuid;
--
-- delete from public.guest_confirmations
-- where id = 'REEMPLAZAR-POR-UUID-DEL-INVITADO'::uuid;
-- COMMIT;

-- C) Eliminar SOLAMENTE un registro de asistencia que no tenga reservas:
-- delete from public.guest_confirmations
-- where id = 'REEMPLAZAR-POR-UUID-DEL-INVITADO'::uuid;

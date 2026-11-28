-- Ejecuta estas consultas en Supabase > SQL Editor cuando quieras revisar registros.

-- 1) Lista de invitados que confirmaron asistencia.
select guest_name, attending, created_at
from public.guest_confirmations
order by created_at desc;

-- 2) Regalos reservados y nombre del invitado que los llevará.
select c.name as regalo, d.guest_name as invitado, d.reserved_at as fecha_reserva
from public.gift_reservation_details d
join public.gift_catalog c on c.id = d.gift_id
order by c.sort_order;

-- 3) Regalos que todavía están disponibles.
select c.id, c.name
from public.gift_catalog c
left join public.gift_reservations r on r.gift_id = c.id
where r.gift_id is null
order by c.sort_order;

-- 4) Conteo rápido de confirmaciones y regalos reservados.
select
  (select count(*) from public.guest_confirmations where attending = true) as invitados_confirmados,
  (select count(*) from public.gift_reservations) as regalos_reservados,
  (select count(*) from public.gift_catalog) as regalos_en_lista;

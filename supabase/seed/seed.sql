-- Datos semilla CampoServ — Chihuahua, Chih.
-- IMPORTANTE: primero crea los usuarios en Authentication > Users
-- y luego reemplaza los UUIDs abajo, o usa el script seed_after_users.sql
--
-- Plantas reales / zonales de Chihuahua (coordenadas aproximadas OSM)

-- Este archivo asume que ya existen perfiles con estos emails:
-- coordinador@sinsa.mx, tecnico1@sinsa.mx, tecnico2@sinsa.mx
-- Ejecutar DESPUÉS de crear usuarios y asignar roles.

-- Asegurar roles (ajusta si el trigger ya los creó como Tecnico)
update public.profiles set rol = 'Coordinador', nombre = 'Laura Méndez'
where email = 'coordinador@sinsa.mx';

update public.profiles set rol = 'Tecnico', nombre = 'Miguel Torres'
where email = 'tecnico1@sinsa.mx';

update public.profiles set rol = 'Tecnico', nombre = 'Carlos Ruiz'
where email = 'tecnico2@sinsa.mx';

-- Limpiar semilla previa (opcional en demos)
delete from public.evidencias;
delete from public.ordenes;
delete from public.plantas;

insert into public.plantas (nombre, cliente, correo_contacto, direccion, latitud, longitud, geocerca_metros)
values
  (
    'Planta Complejo Industrial Chihuahua',
    'Complejo Industrial Chihuahua',
    'mantenimiento.cic@ejemplo.com',
    'Av. Tecnológico 2909, Complejo Industrial Chihuahua, Chihuahua, Chih.',
    28.6619,
    -106.0850,
    150
  ),
  (
    'Parque Industrial Las Américas',
    'Las Américas Industrial Park',
    'facilities.americas@ejemplo.com',
    'Blvd. José Fuentes Mares, Parque Industrial Las Américas, Chihuahua, Chih.',
    28.6910,
    -106.1350,
    150
  ),
  (
    'Parque Industrial El Saucito',
    'Maquiladora El Saucito SA de CV',
    'mantenimiento.saucito@ejemplo.com',
    'Carretera a El Sauz, Parque Industrial El Saucito, Chihuahua, Chih.',
    28.7205,
    -106.0180,
    150
  ),
  (
    'Planta Aeropuerto Chihuahua',
    'Aerospace Chihuahua',
    'plant.aero@ejemplo.com',
    'Blvd. Juan Pablo II, Zona Aeropuerto, Chihuahua, Chih.',
    28.7041,
    -105.9646,
    150
  ),
  (
    'Centro Histórico — Oficina demo',
    'SINSA Demo',
    'demo.cliente@ejemplo.com',
    'Av. Independencia 1200, Centro, Chihuahua, Chih.',
    28.6329,
    -106.0691,
    150
  );

-- Órdenes en distintos estados (usa técnicos por email)
with
  t1 as (select id from public.profiles where email = 'tecnico1@sinsa.mx'),
  t2 as (select id from public.profiles where email = 'tecnico2@sinsa.mx'),
  p as (select id, nombre, row_number() over (order by nombre) as n from public.plantas)
insert into public.ordenes (
  folio, planta_id, tecnico_id, descripcion, fecha_programada, estado,
  temp_max, temp_min, probabilidad_lluvia, clima_disponible,
  hora_llegada, lat_llegada, lng_llegada, hora_cierre, notas, reporte_enviado_at
)
select * from (
  values
  (
    'CS-2026-0001',
    (select id from p where n = 1),
    (select id from t1),
    'Mantenimiento preventivo de unidad de aire acondicionado industrial 20 TR.',
    current_date,
    'ASIGNADA',
    28.0::float8, 8.0::float8, 10.0::float8, true,
    null::timestamptz, null::float8, null::float8, null::timestamptz, null::text, null::timestamptz
  ),
  (
    'CS-2026-0002',
    (select id from p where n = 2),
    (select id from t1),
    'Revisión de compresor de aire y cambio de filtros.',
    current_date + 1,
    'ASIGNADA',
    30.0, 9.0, 5.0, true,
    null, null, null, null, null, null
  ),
  (
    'CS-2026-0003',
    (select id from p where n = 3),
    (select id from t2),
    'Inspección de subestación eléctrica y termografía.',
    current_date,
    'EN_SITIO',
    27.0, 7.0, 15.0, true,
    now() - interval '45 minutes', 28.7205, -106.0180, null, null, null
  ),
  (
    'CS-2026-0004',
    (select id from p where n = 4),
    (select id from t2),
    'Ajuste de chiller y verificación de fugas de refrigerante.',
    current_date - 1,
    'COMPLETADA',
    26.0, 6.0, 0.0, true,
    now() - interval '1 day', 28.7041, -105.9646, now() - interval '1 day' + interval '2 hours',
    'Se recargó refrigerante R-410A y se verificó presión estable.',
    now() - interval '20 hours'
  ),
  (
    'CS-2026-0005',
    (select id from p where n = 5),
    (select id from t1),
    'Servicio de emergencia: falla en tablero de control HVAC.',
    current_date - 2,
    'COMPLETADA',
    25.0, 5.0, 20.0, true,
    now() - interval '2 days', 28.6329, -106.0691, now() - interval '2 days' + interval '3 hours',
    'Se reemplazó contactor principal y se probaron ciclos.',
    null
  ),
  (
    'CS-2026-0006',
    (select id from p where n = 1),
    (select id from t2),
    'Limpieza de ductos y balometría en área de producción.',
    current_date + 2,
    'ASIGNADA',
    null, null, null, false,
    null, null, null, null, null, null
  ),
  (
    'CS-2026-0007',
    (select id from p where n = 2),
    (select id from t1),
    'Calibración de sensores de temperatura en cuarto limpio.',
    current_date - 3,
    'COMPLETADA',
    24.0, 4.0, 0.0, true,
    now() - interval '3 days', 28.6910, -106.1350, now() - interval '3 days' + interval '90 minutes',
    'Sensores calibrados dentro de tolerancia ±0.5 °C.',
    now() - interval '2 days'
  ),
  (
    'CS-2026-0008',
    (select id from p where n = 3),
    (select id from t2),
    'Revisión trimestral de UPS y banco de baterías.',
    current_date + 3,
    'ASIGNADA',
    29.0, 10.0, 40.0, true,
    null, null, null, null, null, null
  )
) as v(
  folio, planta_id, tecnico_id, descripcion, fecha_programada, estado,
  temp_max, temp_min, probabilidad_lluvia, clima_disponible,
  hora_llegada, lat_llegada, lng_llegada, hora_cierre, notas, reporte_enviado_at
);

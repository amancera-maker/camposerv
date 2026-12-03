-- CampoServ v1.0 — esquema, RLS y storage
-- Zona horaria de negocio: America/Chihuahua

create extension if not exists "pgcrypto";

-- Perfiles (1:1 con auth.users)
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  nombre text not null,
  email text not null unique,
  rol text not null check (rol in ('Coordinador', 'Tecnico')),
  created_at timestamptz not null default now()
);

-- Plantas
create table public.plantas (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  cliente text not null,
  correo_contacto text not null,
  direccion text not null,
  latitud double precision not null,
  longitud double precision not null,
  geocerca_metros integer not null default 150,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

-- Órdenes de servicio
create table public.ordenes (
  id uuid primary key default gen_random_uuid(),
  folio text not null unique default 'PENDIENTE',
  planta_id uuid not null references public.plantas (id),
  tecnico_id uuid not null references public.profiles (id),
  descripcion text not null,
  fecha_programada date not null,
  estado text not null default 'ASIGNADA'
    check (estado in ('ASIGNADA', 'EN_SITIO', 'COMPLETADA', 'CANCELADA')),
  temp_max double precision,
  temp_min double precision,
  probabilidad_lluvia double precision,
  clima_disponible boolean not null default false,
  hora_llegada timestamptz,
  lat_llegada double precision,
  lng_llegada double precision,
  hora_cierre timestamptz,
  notas text,
  reporte_enviado_at timestamptz,
  motivo_cancelacion text,
  created_at timestamptz not null default now(),
  created_by uuid references public.profiles (id)
);

create index ordenes_tecnico_estado_idx on public.ordenes (tecnico_id, estado);
create index ordenes_estado_idx on public.ordenes (estado);
create index ordenes_fecha_idx on public.ordenes (fecha_programada);

-- Evidencias fotográficas
create table public.evidencias (
  id uuid primary key default gen_random_uuid(),
  orden_id uuid not null references public.ordenes (id) on delete cascade,
  etiqueta text not null check (etiqueta in ('Antes', 'Despues')),
  storage_path text not null,
  created_at timestamptz not null default now()
);

create index evidencias_orden_idx on public.evidencias (orden_id);

-- Folio automático CS-YYYY-####
create or replace function public.generar_folio()
returns trigger
language plpgsql
as $$
declare
  anio text := to_char(now() at time zone 'America/Chihuahua', 'YYYY');
  seq int;
begin
  select coalesce(max(substring(folio from 9)::int), 0) + 1
    into seq
  from public.ordenes
  where folio like 'CS-' || anio || '-%';

  new.folio := 'CS-' || anio || '-' || lpad(seq::text, 4, '0');
  return new;
end;
$$;

create trigger ordenes_folio_trg
before insert on public.ordenes
for each row
when (new.folio is null or new.folio = '' or new.folio = 'PENDIENTE')
execute function public.generar_folio();

-- Perfil al crear usuario (rol se asigna después en SQL)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, nombre, email, rol)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'nombre', split_part(new.email, '@', 1)),
    new.email,
    coalesce(new.raw_user_meta_data->>'rol', 'Tecnico')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Helpers de rol
create or replace function public.mi_rol()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select rol from public.profiles where id = auth.uid();
$$;

create or replace function public.es_coordinador()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and rol = 'Coordinador'
  );
$$;

-- Permisos para la API de Supabase (PostgREST)
grant usage on schema public to anon, authenticated, service_role;
grant select, insert, update, delete on all tables in schema public to anon, authenticated, service_role;
grant usage, select on all sequences in schema public to anon, authenticated, service_role;
grant execute on all functions in schema public to anon, authenticated, service_role;

-- RLS
alter table public.profiles enable row level security;
alter table public.plantas enable row level security;
alter table public.ordenes enable row level security;
alter table public.evidencias enable row level security;

-- Profiles
create policy "Ver perfiles autorizados"
  on public.profiles for select
  using (id = auth.uid() or public.es_coordinador());

-- Plantas
create policy "Coordinador CRUD plantas"
  on public.plantas for all
  using (public.es_coordinador())
  with check (public.es_coordinador());

create policy "Técnico lee plantas de sus órdenes"
  on public.plantas for select
  using (
    public.es_coordinador()
    or exists (
      select 1 from public.ordenes o
      where o.planta_id = plantas.id and o.tecnico_id = auth.uid()
    )
  );

-- Órdenes
create policy "Coordinador CRUD órdenes"
  on public.ordenes for all
  using (public.es_coordinador())
  with check (public.es_coordinador());

create policy "Técnico lee sus órdenes"
  on public.ordenes for select
  using (tecnico_id = auth.uid());

create policy "Técnico actualiza sus órdenes abiertas"
  on public.ordenes for update
  using (
    tecnico_id = auth.uid()
    and estado in ('ASIGNADA', 'EN_SITIO')
  )
  with check (
    tecnico_id = auth.uid()
    and estado in ('ASIGNADA', 'EN_SITIO', 'COMPLETADA')
  );

-- Evidencias
create policy "Coordinador lee evidencias"
  on public.evidencias for select
  using (public.es_coordinador());

create policy "Técnico lee evidencias de sus órdenes"
  on public.evidencias for select
  using (
    exists (
      select 1 from public.ordenes o
      where o.id = evidencias.orden_id and o.tecnico_id = auth.uid()
    )
  );

create policy "Técnico inserta evidencias de sus órdenes"
  on public.evidencias for insert
  with check (
    exists (
      select 1 from public.ordenes o
      where o.id = evidencias.orden_id
        and o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
    )
  );

create policy "Técnico borra evidencias de sus órdenes abiertas"
  on public.evidencias for delete
  using (
    exists (
      select 1 from public.ordenes o
      where o.id = evidencias.orden_id
        and o.tecnico_id = auth.uid()
        and o.estado = 'EN_SITIO'
    )
  );

-- Realtime
alter publication supabase_realtime add table public.ordenes;

-- Storage bucket evidencias
insert into storage.buckets (id, name, public)
values ('evidencias', 'evidencias', true)
on conflict (id) do nothing;

create policy "Lectura pública evidencias"
  on storage.objects for select
  using (bucket_id = 'evidencias');

create policy "Técnico sube evidencias"
  on storage.objects for insert
  with check (
    bucket_id = 'evidencias'
    and auth.role() = 'authenticated'
    and public.mi_rol() = 'Tecnico'
  );

create policy "Técnico elimina sus evidencias"
  on storage.objects for delete
  using (
    bucket_id = 'evidencias'
    and auth.role() = 'authenticated'
    and public.mi_rol() = 'Tecnico'
  );

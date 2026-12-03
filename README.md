# CampoServ v1.0

Sistema de gestión de servicio técnico en campo para **SINSA** (Servicios Industriales del Norte, Chihuahua).

- **Panel web** (coordinación): plantas con geocerca, órdenes con clima, tablero en tiempo real y reporte por correo.
- **App Android** (técnicos): órdenes asignadas, check-in por geocerca, fotos Antes/Después y cierre.

Entrega académica — *Programación Asistida con IA*, FCA UACH. Fecha límite: **viernes 4 de diciembre de 2026**.

---

## Arquitectura

```text
┌─────────────────┐     ┌──────────────────┐
│  Panel web      │     │  App Android     │
│  SvelteKit      │     │  Flutter         │
│  (Vercel)       │     │  (APK Release)   │
└────────┬────────┘     └────────┬─────────┘
         │  Auth + REST/Realtime │
         └──────────┬────────────┘
                    ▼
         ┌──────────────────────┐
         │      Supabase        │
         │ PostgreSQL + RLS     │
         │ Auth · Storage       │
         │ Realtime             │
         └──────────────────────┘
                    │
    Nominatim · Open-Meteo · OSM · Brevo/Resend
```

## Stack (referencia del SRS, sin cambios de costo)

| Capa | Tecnología |
|------|------------|
| Web | SvelteKit 3 + Tailwind CSS 4 |
| Móvil | Flutter (Android) |
| Backend | Supabase (PostgreSQL, Auth, Storage, Realtime) |
| Mapas | Leaflet + mosaicos OpenStreetMap |
| APIs | Nominatim (E1), Open-Meteo (E2), OSM tiles (E3), Nager.Date (E4 opcional) |
| Correo | Brevo o Resend (capa gratuita) |
| Hosting web | Vercel (deploy automático desde `main`) |

No se usan servicios que exijan tarjeta de crédito (p. ej. Google Maps Platform).

## Estructura del monorepo

```text
/
├── web/                 # Panel SvelteKit
├── mobile/              # App Flutter
├── supabase/
│   ├── migrations/      # Esquema + RLS + storage
│   └── seed/            # Plantas Chihuahua + órdenes
├── README.md
├── BITACORA_IA.md
└── INSTRUCCIONES_MANUALES.md
```

## Historias implementadas

### Obligatorias (MVP)

| ID | Historia |
|----|----------|
| HU-01 | Despliegue web automático (Vercel ← `main`) |
| HU-02 | APK instalable (GitHub Releases) |
| HU-03 | Inicio de sesión y roles (Coordinador / Técnico) |
| HU-04 | Plantas con geocodificación y geocerca 150 m |
| HU-05 | Crear orden con pronóstico Open-Meteo |
| HU-06 | Tablero de órdenes y detalle |
| HU-07 | Mis órdenes en la app |
| HU-08 | Check-in por geocerca |
| HU-09 | Fotos de evidencia y cierre |
| HU-10 | Enviar reporte por correo (servidor) |
| HU-11 | Tablero en tiempo real (Supabase Realtime) |

### Extra

| ID | Historia |
|----|----------|
| HU-17 | Aviso de día feriado (Nager.Date) |
| HU-18 | Cancelar órdenes (ASIGNADA → CANCELADA) |
| HU-19 | Cómo llegar (abre navegación del teléfono) |

## Variables de entorno

Copia `web/.env.example` → `web/.env` (local) y configura las mismas en Vercel.

| Variable | Dónde | Secreta |
|----------|-------|---------|
| `PUBLIC_SUPABASE_URL` | Web + APK (`SUPABASE_URL`) | No |
| `PUBLIC_SUPABASE_ANON_KEY` | Web + APK (`SUPABASE_ANON_KEY`) | No (pública, protegida por RLS) |
| `SUPABASE_SERVICE_ROLE_KEY` | Solo servidor (Vercel) | **Sí** |
| `BREVO_API_KEY` o `RESEND_API_KEY` | Solo servidor | **Sí** |
| `EMAIL_FROM` | Solo servidor | No |

**Ninguna llave privada va al repositorio, al APK ni al bundle del navegador.**

## Cómo correr en local

### 1. Supabase

1. Crea un proyecto gratuito en [supabase.com](https://supabase.com) (sin tarjeta).
2. SQL Editor → pega y ejecuta `supabase/migrations/001_schema.sql`.
3. Authentication → Users → crea:
   - `coordinador@sinsa.mx`
   - `tecnico1@sinsa.mx`
   - `tecnico2@sinsa.mx`
4. En SQL Editor asigna roles y carga semilla (`supabase/seed/seed.sql`).
5. Database → Replication → habilita `ordenes` para Realtime (si no quedó con la migración).

### 2. Web

```bash
cd web
cp .env.example .env
# edita .env con tus valores reales
npm install
npm run dev
```

Abre `http://localhost:5173`.

### 3. App Android

Activa **Modo de desarrollador** en Windows (symlinks). Luego:

```bash
cd mobile
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
```

APK de release (apunta a producción):

```bash
flutter build apk --release --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
```

El APK queda en `mobile/build/app/outputs/flutter-apk/app-release.apk`.

## Datos semilla

- 5 plantas en / cerca de Chihuahua.
- 8 órdenes en estados ASIGNADA, EN_SITIO y COMPLETADA.
- Para la demo del check-in: crea o edita una planta con coordenadas del lugar de la revisión (permitido por el SRS §10.2).

## Usuarios de prueba

Entregar **por separado** (no en el repo): 1 Coordinador + 2 Técnicos. Ver `INSTRUCCIONES_MANUALES.md`.

## Criterios de rúbrica cubiertos en código

1. Plataforma y acceso (HU-01–03) — código listo; deploy/APK son pasos manuales.
2. Plantas y geocerca (HU-04).
3. Órdenes web + realtime (HU-05, 06, 11).
4. App técnico (HU-07–09).
5. Reporte correo (HU-10).
6. Integraciones E1–E3 (+ E4 extra).
7. Seguridad RLS + sin secretos en cliente.
8. Entregables: README, seed, bitácora; video e historial de commits los completa el estudiante.
9. Bitácora de IA incluida.

Pasos que **tú** debes completar (cuentas, deploy, APK, video): ver **`INSTRUCCIONES_MANUALES.md`**.

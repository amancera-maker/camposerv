# Instrucciones manuales — CampoServ

El código del MVP ya está en el monorepo. Estos pasos **no se pueden completar sin tus cuentas** y deben quedar listos **antes del viernes 4 de diciembre de 2026**. En producción se califica todo (web desplegada + APK en celular físico).

---

## 0. Preparar Windows (5 min)

1. Abre `start ms-settings:developers` y activa **Modo de desarrollador** (permite symlinks; hace falta para Flutter plugins y el adapter de Vercel en local).
2. Reinicia la terminal de Cursor/PowerShell.

---

## 1. Supabase (backend) — ~20 min

1. Entra a [https://supabase.com](https://supabase.com) y crea un proyecto gratis (región cercana, p. ej. US East). **No registres tarjeta.**
2. Project Settings → API: copia
   - Project URL → `PUBLIC_SUPABASE_URL` / `SUPABASE_URL`
   - `anon` `public` → `PUBLIC_SUPABASE_ANON_KEY` / `SUPABASE_ANON_KEY`
   - `service_role` → `SUPABASE_SERVICE_ROLE_KEY` (**solo servidor**, nunca en la app)
3. SQL Editor → New query → pega todo el contenido de `supabase/migrations/001_schema.sql` → Run.
4. Authentication → Users → Add user (email + password) crea:
   - `coordinador@sinsa.mx` (guarda la contraseña)
   - `tecnico1@sinsa.mx`
   - `tecnico2@sinsa.mx`
5. SQL Editor → ejecuta `supabase/seed/seed.sql` (asigna roles Laura/Miguel/Carlos y carga 5 plantas + 8 órdenes).
6. Database → Publications → `supabase_realtime` → confirma que la tabla `ordenes` está incluida.
7. Storage → bucket `evidencias` debe existir y ser público (la migración lo crea).

**Prueba rápida de seguridad:** inicia sesión como `tecnico1` desde el SQL o con un cliente; solo debe ver sus órdenes (RLS).

---

## 2. Correo transaccional (Brevo recomendado) — ~10 min

Brevo (ex Sendinblue) ofrece capa gratuita sin tarjeta en la mayoría de casos.

1. Crea cuenta en [https://www.brevo.com](https://www.brevo.com).
2. SMTP & API → API Keys → crea una clave.
3. Verifica un remitente (Settings → Senders).
4. Guarda:
   - `BREVO_API_KEY=...`
   - `EMAIL_FROM=CampoServ <tu-correo-verificado@...>`

> Sin dominio propio, el correo de demo puede llegar solo a la cuenta registrada: el SRS lo acepta si muestras un correo real recibido (§4.2).

---

## 3. Variables locales web

```powershell
cd web
copy .env.example .env
notepad .env
```

Llena URL, anon key, service role, Brevo y EMAIL_FROM.  
Luego: `npm install` y `npm run dev`.

---

## 4. Despliegue web automático (HU-01) — Vercel

1. Crea cuenta en [https://vercel.com](https://vercel.com) (GitHub login).
2. Sube el monorepo a GitHub (ver §7).
3. Vercel → Add New Project → importa el repo.
4. **Root Directory:** `web`
5. Framework: SvelteKit (detectado).
6. Environment Variables (Production + Preview):
   - `PUBLIC_SUPABASE_URL`
   - `PUBLIC_SUPABASE_ANON_KEY`
   - `SUPABASE_SERVICE_ROLE_KEY`
   - `BREVO_API_KEY`
   - `EMAIL_FROM`
7. Deploy. Cada push a `main` redespliega (HU-01).
8. Anota la URL HTTPS pública para el README / entrega.

---

## 5. APK de producción (HU-02)

Con las **mismas** URL y anon key de producción:

```powershell
cd mobile
flutter pub get
flutter build apk --release `
  --dart-define=SUPABASE_URL=https://TU_PROYECTO.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=eyJ...
```

Archivo: `mobile/build/app/outputs/flutter-apk/app-release.apk`

1. En GitHub → Releases → Draft a new release → sube el APK.
2. Instálalo en un **celular físico** Android 10+ (habilita “orígenes desconocidos”).
3. Verifica que abre y apunta a producción (no a localhost).

---

## 6. Planta de demo para check-in

En el lugar de la revisión, crea/edita una planta con lat/lng de ese sitio (SRS §10.2). Así el técnico puede registrar llegada dentro de 150 m.

---

## 7. GitHub + historial de commits (rúbrica §8 y RNF-11)

1. Crea un repo vacío en GitHub.
2. **Haz varios commits reales** (no uno solo al final), por ejemplo:
   - `chore: scaffold monorepo web + mobile + supabase`
   - `feat: schema RLS y seed Chihuahua`
   - `feat(web): plantas, órdenes, realtime y correo`
   - `feat(mobile): check-in, evidencias y cierre`
   - `docs: README, bitácora e instrucciones`
3. **Nunca** subas `.env`, service role ni contraseñas (ya están en `.gitignore`).
4. Revisa el historial: `git log --oneline` no debe mostrar secretos.

```powershell
cd "C:\Users\amanc\Desktop\Maestría\Programación con IA\Proyecto final"
git init
git add .
git status   # verifica que NO aparezca .env
git commit -m "chore: scaffold inicial CampoServ"
# ... más commits por feature ...
git remote add origin https://github.com/TU_USUARIO/camposerv.git
git branch -M main
git push -u origin main
```

---

## 8. Usuarios de prueba (entregable 5)

Entrega al profesor **por canal privado** (mensaje/correo), no en el README:

| Rol | Correo | Contraseña |
|-----|--------|------------|
| Coordinador | coordinador@sinsa.mx | (la que definiste) |
| Técnico 1 | tecnico1@sinsa.mx | … |
| Técnico 2 | tecnico2@sinsa.mx | … |

---

## 9. Video demo ≤ 5 min (entregable 7)

Graba el escenario §10.2 con **web y celular a la vista**:

1. Login coordinador (web) + técnico (app).
2. Alta de planta + Ubicar + geocerca en mapa.
3. Crear orden + clima.
4. Orden aparece en la app.
5. Fuera de geocerca: botón deshabilitado + distancia; dentro: check-in → tablero pasa a EN_SITIO sin recargar.
6. Fotos Antes/Después + notas + cierre → COMPLETADA.
7. Detalle web con fotos/horas.
8. Enviar reporte → muestra el correo recibido.

Súbelo a Drive/YouTube no listado y pon el enlace en la entrega (o en un archivo `DEMO.md` sin secretos).

---

## 10. Checklist final contra la rúbrica

| # | Criterio | Qué verificar |
|---|----------|----------------|
| 1 | Plataforma | URL HTTPS + APK Release instalado |
| 2 | Plantas | Nominatim + mapa + círculo 150 m |
| 3 | Órdenes web | Clima + tablero realtime + detalle |
| 4 | App | Lista, geocerca, fotos, cierre |
| 5 | Correo | Envío desde servidor, contenido completo |
| 6 | APIs | E1–E3; orden no se bloquea si falla clima |
| 7 | Seguridad | Técnico A no ve órdenes de B; sin secretos en repo/APK |
| 8 | Entregables | README, commits, seed, usuarios, video |
| 9 | Defensa + bitácora | Puedes explicar RLS, folio, realtime; `BITACORA_IA.md` |

**Reglas que limitan nota:** sin producción/APK → máx. 60; sin E2E 10.2 → máx. 80; secreto en repo → −10 + pierdes criterio 7; servicio con tarjeta → −5.

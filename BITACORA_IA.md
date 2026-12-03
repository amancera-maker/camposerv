# Bitácora de desarrollo con IA — CampoServ

**Estudiante:** (completa tu nombre)  
**Materia:** Programación Asistida con IA — FCA UACH  
**Herramienta principal:** Cursor (agente Composer / Auto)  
**Fecha:** 1–4 diciembre 2026

---

## 1. Herramientas de IA usadas

| Herramienta | Uso |
|-------------|-----|
| Cursor Agent | Scaffold del monorepo, schema SQL, panel SvelteKit, app Flutter, docs |
| Extracción local del PDF SRS | Script Python para leer el DRS (fuentes CID) y no omitir requisitos |

---

## 2. Decisiones clave (prompts / criterios)

1. **Pegarse al stack de referencia del SRS** (SvelteKit + Supabase + Flutter + Leaflet + Brevo) para no gastar tiempo justificando cambios ni arriesgar puntos por costo.
2. **Seguridad en la base de datos (RLS)**, no solo en la UI: políticas distintas para Coordinador y Técnico; el técnico solo lee/actualiza sus órdenes.
3. **APIs externas vía rutas de servidor** (`/api/geocode`, `/api/clima`, `/api/feriados`, `/api/enviar-reporte`) para: User-Agent de Nominatim, timeout 5 s, no filtrar service role al navegador, y no bloquear el alta de órdenes si Open-Meteo falla.
4. **Realtime con Supabase** (suscripción `postgres_changes` en `ordenes`) en lugar de polling, para cumplir HU-11 / RNF-02.
5. **Extras de bajo esfuerzo** con buen retorno de puntos: HU-17 feriados, HU-18 cancelar, HU-19 cómo llegar.

---

## 3. Errores difíciles y cómo se resolvieron

| Problema | Causa | Solución |
|----------|-------|----------|
| PDF del SRS ilegible con el lector normal | Texto en fuentes CID hex + FlateDecode | Script Python con ToUnicode CMap |
| `svelte-check` no resolvía `$lib` / `$env` | SvelteKit 3 cambió a `#lib` y `$app/env/*` + `src/env.ts` | Migración de imports y `defineEnvVars` |
| Build Vercel / Flutter fallan con `EPERM symlink` en Windows | Symlinks deshabilitados | Activar Modo desarrollador de Windows |
| Folio único al insertar desde la web | Hacía falta secuencia CS-YYYY-#### | Trigger `generar_folio()` en PostgreSQL |
| Correo desde el navegador estaría prohibido | SRS exige envío en servidor | Endpoint SvelteKit + Brevo/Resend + service role solo en Vercel |

---

## 4. Qué hizo la IA vs. qué validó el estudiante

- **IA:** generación de estructura, pantallas, políticas RLS, cliente Supabase, mapa Leaflet, flujos de check-in/fotos.
- **Estudiante (obligatorio para la defensa):** crear proyecto Supabase, usuarios, variables, deploy Vercel, APK firmado, video E2E, y poder explicar cualquier archivo al azar (p. ej. RLS de `ordenes`, trigger de folio, canal Realtime, compresión de fotos).

---

## 5. Lecciones

- Leer el SRS completo (rúbrica + límites de calificación) antes de codear evita features que no suman.
- En vibecoding académico, el cuello de botella no es el código: son cuentas gratuitas, secretos bien puestos y la demo en dispositivo real.
- Un monorepo con `/web` y `/mobile` compartiendo el mismo backend simplifica HU-03 y la defensa.

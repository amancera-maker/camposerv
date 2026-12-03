<script lang="ts">
	import { onMount } from 'svelte';
	import { page } from '$app/state';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';
	import { PUBLIC_SUPABASE_URL } from '$app/env/public';
	import {
		badgeClass,
		etiquetaEstado,
		formatFecha,
		formatFechaHora
	} from '#lib/format.ts';
	import type { Orden } from '#lib/types.ts';

	let orden = $state<Orden | null>(null);
	let loading = $state(true);
	let error = $state('');
	let enviando = $state(false);
	let msgCorreo = $state('');
	let cancelando = $state(false);
	let motivo = $state('');

	async function cargar() {
		const id = page.params.id;
		const supabase = getSupabaseBrowser();
		const { data, error: err } = await supabase
			.from('ordenes')
			.select(
				`
				*,
				plantas (*),
				tecnico:profiles!ordenes_tecnico_id_fkey (id, nombre, email),
				evidencias (*)
			`
			)
			.eq('id', id)
			.single();

		if (err) {
			error = 'No se encontró la orden.';
			orden = null;
		} else {
			orden = data as Orden;
			error = '';
		}
		loading = false;
	}

	onMount(cargar);

	function urlFoto(path: string) {
		return `${PUBLIC_SUPABASE_URL}/storage/v1/object/public/evidencias/${path}`;
	}

	async function enviarReporte() {
		if (!orden) return;
		enviando = true;
		msgCorreo = '';
		try {
			const res = await fetch('/api/enviar-reporte', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({ ordenId: orden.id })
			});
			const data = await res.json();
			if (!res.ok) {
				msgCorreo = data.error || 'Error al enviar';
			} else {
				msgCorreo = `Reporte enviado el ${formatFechaHora(data.enviado_at)}`;
				await cargar();
			}
		} catch {
			msgCorreo = 'No se pudo contactar al servidor de correo. Reintenta.';
		}
		enviando = false;
	}

	async function cancelarOrden() {
		if (!orden || !motivo.trim()) return;
		cancelando = true;
		const supabase = getSupabaseBrowser();
		const { error: err } = await supabase
			.from('ordenes')
			.update({ estado: 'CANCELADA', motivo_cancelacion: motivo.trim() })
			.eq('id', orden.id)
			.eq('estado', 'ASIGNADA');
		cancelando = false;
		if (err) {
			error = err.message;
			return;
		}
		await cargar();
	}
</script>

{#if loading}
	<p>Cargando…</p>
{:else if error || !orden}
	<p class="text-red-700">{error || 'Sin datos'}</p>
{:else}
	<div class="mb-4 flex flex-wrap items-center justify-between gap-3">
		<div>
			<p class="text-sm text-slate-500">Detalle de orden</p>
			<h1 class="text-2xl font-black">{orden.folio}</h1>
		</div>
		<span class={badgeClass(orden.estado)}>{etiquetaEstado(orden.estado)}</span>
	</div>

	<div class="grid gap-4 lg:grid-cols-2">
		<section class="rounded-xl border border-slate-300 bg-white/90 p-4 shadow-sm">
			<h2 class="mb-3 font-bold">Datos</h2>
			<dl class="space-y-2 text-sm">
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Planta</dt><dd class="font-medium">{orden.plantas?.nombre}</dd></div>
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Cliente</dt><dd>{orden.plantas?.cliente}</dd></div>
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Dirección</dt><dd class="text-right">{orden.plantas?.direccion}</dd></div>
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Técnico</dt><dd>{orden.tecnico?.nombre}</dd></div>
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Fecha</dt><dd>{formatFecha(orden.fecha_programada)}</dd></div>
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Llegada</dt><dd>{formatFechaHora(orden.hora_llegada)}</dd></div>
				<div class="flex justify-between gap-3"><dt class="text-slate-500">Cierre</dt><dd>{formatFechaHora(orden.hora_cierre)}</dd></div>
			</dl>
			<p class="mt-4 text-sm"><span class="text-slate-500">Descripción:</span> {orden.descripcion}</p>
			{#if orden.notas}
				<p class="mt-2 rounded-lg bg-slate-50 p-3 text-sm"><strong>Notas:</strong> {orden.notas}</p>
			{/if}
			{#if orden.motivo_cancelacion}
				<p class="mt-2 rounded-lg bg-slate-100 p-3 text-sm"><strong>Motivo cancelación:</strong> {orden.motivo_cancelacion}</p>
			{/if}
		</section>

		<section class="rounded-xl border border-slate-300 bg-white/90 p-4 shadow-sm">
			<h2 class="mb-3 font-bold">Clima guardado</h2>
			{#if orden.clima_disponible}
				<ul class="space-y-1 text-sm">
					<li>Máxima: <strong>{orden.temp_max} °C</strong></li>
					<li>Mínima: <strong>{orden.temp_min} °C</strong></li>
					<li>Prob. lluvia: <strong>{orden.probabilidad_lluvia}%</strong></li>
				</ul>
				{#if (orden.temp_max ?? 0) > 38 || (orden.temp_min ?? 0) < 0}
					<p class="mt-3 rounded-lg bg-amber-50 px-3 py-2 text-sm text-amber-900">
						Alerta climática registrada al crear la orden.
					</p>
				{/if}
			{:else}
				<p class="text-sm text-slate-600">Pronóstico no disponible</p>
			{/if}

			{#if orden.estado === 'COMPLETADA'}
				<div class="mt-6 border-t border-slate-200 pt-4">
					<h3 class="mb-2 font-bold">Reporte al cliente</h3>
					{#if orden.reporte_enviado_at}
						<p class="mb-2 text-sm text-green-700">
							Enviado el {formatFechaHora(orden.reporte_enviado_at)}
						</p>
					{/if}
					<button
						type="button"
						class="rounded-lg bg-[#1e3a5f] px-4 py-2 text-sm font-semibold text-white hover:bg-[#0f1c2e] disabled:opacity-60"
						disabled={enviando}
						onclick={enviarReporte}
					>
						{enviando ? 'Enviando…' : 'Enviar reporte al cliente'}
					</button>
					{#if msgCorreo}
						<p class="mt-2 text-sm {msgCorreo.startsWith('Reporte') ? 'text-green-700' : 'text-red-700'}">
							{msgCorreo}
						</p>
					{/if}
				</div>
			{/if}

			{#if orden.estado === 'ASIGNADA'}
				<div class="mt-6 border-t border-slate-200 pt-4">
					<h3 class="mb-2 font-bold">Cancelar orden</h3>
					<textarea
						class="mb-2 w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
						rows="2"
						placeholder="Motivo de cancelación"
						bind:value={motivo}
					></textarea>
					<button
						type="button"
						class="rounded-lg border border-red-300 px-4 py-2 text-sm font-semibold text-red-700 hover:bg-red-50 disabled:opacity-60"
						disabled={cancelando || !motivo.trim()}
						onclick={cancelarOrden}
					>
						{cancelando ? 'Cancelando…' : 'Cancelar orden'}
					</button>
				</div>
			{/if}
		</section>
	</div>

	<section class="mt-4 rounded-xl border border-slate-300 bg-white/90 p-4 shadow-sm">
		<h2 class="mb-3 font-bold">Evidencias</h2>
		{#if orden.evidencias?.length}
			<div class="grid gap-4 sm:grid-cols-2">
				{#each orden.evidencias as ev}
					<figure class="overflow-hidden rounded-lg border border-slate-200">
						<img
							src={urlFoto(ev.storage_path)}
							alt={`Evidencia ${ev.etiqueta}`}
							class="h-56 w-full object-cover"
						/>
						<figcaption class="bg-slate-50 px-3 py-2 text-sm font-semibold">{ev.etiqueta}</figcaption>
					</figure>
				{/each}
			</div>
		{:else}
			<p class="text-sm text-slate-500">Aún no hay fotos.</p>
		{/if}
	</section>

	<p class="mt-4"><a class="text-sm font-semibold text-[#1e3a5f] underline" href="/ordenes">← Volver al tablero</a></p>
{/if}

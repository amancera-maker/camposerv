<script lang="ts">
	import { onDestroy, onMount } from 'svelte';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';
	import { badgeClass, etiquetaEstado, formatFecha } from '#lib/format.ts';
	import type { Orden } from '#lib/types.ts';
	import type { RealtimeChannel } from '@supabase/supabase-js';

	let ordenes = $state<Orden[]>([]);
	let loading = $state(true);
	let error = $state('');
	let filtro = $state<'TODAS' | 'ASIGNADA' | 'EN_SITIO' | 'COMPLETADA' | 'CANCELADA'>('TODAS');
	let channel: RealtimeChannel | undefined;
	let lastUpdate = $state('');

	const visibles = $derived(
		filtro === 'TODAS' ? ordenes : ordenes.filter((o) => o.estado === filtro)
	);

	async function cargar() {
		const supabase = getSupabaseBrowser();
		const { data, error: err } = await supabase
			.from('ordenes')
			.select(
				`
				*,
				plantas (id, nombre, cliente),
				tecnico:profiles!ordenes_tecnico_id_fkey (id, nombre, email)
			`
			)
			.order('fecha_programada', { ascending: true });

		if (err) {
			error = 'No se pudieron cargar las órdenes.';
		} else {
			ordenes = (data ?? []) as Orden[];
			error = '';
			lastUpdate = new Date().toLocaleTimeString('es-MX', { hour12: false });
		}
		loading = false;
	}

	onMount(() => {
		cargar();
		const supabase = getSupabaseBrowser();
		channel = supabase
			.channel('ordenes-tablero')
			.on(
				'postgres_changes',
				{ event: '*', schema: 'public', table: 'ordenes' },
				() => {
					cargar();
				}
			)
			.subscribe();
	});

	onDestroy(() => {
		if (channel) getSupabaseBrowser().removeChannel(channel);
	});
</script>

<div class="mb-5 flex flex-wrap items-end justify-between gap-3">
	<div>
		<h1 class="text-2xl font-black text-[#0f1c2e]">Tablero de órdenes</h1>
		<p class="text-sm text-slate-600">
			Actualización en tiempo real
			{#if lastUpdate}<span>· última {lastUpdate}</span>{/if}
		</p>
	</div>
	<a
		href="/ordenes/nueva"
		class="rounded-lg bg-[#e85d04] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[#d45203]"
		>Crear orden</a
	>
</div>

<div class="mb-4 flex flex-wrap gap-2">
	{#each ['TODAS', 'ASIGNADA', 'EN_SITIO', 'COMPLETADA', 'CANCELADA'] as f}
		<button
			type="button"
			class="rounded-full border px-3 py-1 text-xs font-bold {filtro === f
				? 'border-[#0f1c2e] bg-[#0f1c2e] text-white'
				: 'border-slate-300 bg-white text-slate-700'}"
			onclick={() => (filtro = f as typeof filtro)}
		>
			{f === 'TODAS' ? 'Todas' : etiquetaEstado(f)}
		</button>
	{/each}
</div>

{#if loading}
	<p class="text-slate-600">Cargando órdenes…</p>
{:else if error}
	<p class="rounded-lg bg-red-50 px-3 py-2 text-red-700">{error}</p>
{:else}
	<div class="overflow-x-auto rounded-xl border border-slate-300 bg-white/90 shadow-sm">
		<table class="min-w-full text-left text-sm">
			<thead class="bg-[#0f1c2e] text-white">
				<tr>
					<th class="px-3 py-3 font-semibold">Folio</th>
					<th class="px-3 py-3 font-semibold">Planta</th>
					<th class="px-3 py-3 font-semibold">Técnico</th>
					<th class="px-3 py-3 font-semibold">Fecha</th>
					<th class="px-3 py-3 font-semibold">Estado</th>
				</tr>
			</thead>
			<tbody>
				{#each visibles as o}
					<tr class="border-t border-slate-200 hover:bg-amber-50/50">
						<td class="px-3 py-3">
							<a class="font-semibold text-[#1e3a5f] underline" href={`/ordenes/${o.id}`}
								>{o.folio}</a
							>
						</td>
						<td class="px-3 py-3">{o.plantas?.nombre ?? '—'}</td>
						<td class="px-3 py-3">{o.tecnico?.nombre ?? '—'}</td>
						<td class="px-3 py-3">{formatFecha(o.fecha_programada)}</td>
						<td class="px-3 py-3">
							<span class={badgeClass(o.estado)}>{etiquetaEstado(o.estado)}</span>
						</td>
					</tr>
				{:else}
					<tr>
						<td colspan="5" class="px-3 py-8 text-center text-slate-500"
							>No hay órdenes en este filtro.</td
						>
					</tr>
				{/each}
			</tbody>
		</table>
	</div>
{/if}

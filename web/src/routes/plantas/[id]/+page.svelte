<script lang="ts">
	import { onMount } from 'svelte';
	import { page } from '$app/state';
	import MapaPlanta from '#lib/components/MapaPlanta.svelte';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';
	import type { Planta } from '#lib/types.ts';

	let planta = $state<Planta | null>(null);
	let loading = $state(true);
	let saving = $state(false);
	let ubicando = $state(false);
	let geoMsg = $state('');
	let msg = $state('');
	let error = $state('');

	onMount(async () => {
		const { data, error: err } = await getSupabaseBrowser()
			.from('plantas')
			.select('*')
			.eq('id', page.params.id)
			.single();
		if (err) error = 'Planta no encontrada';
		else planta = data as Planta;
		loading = false;
	});

	async function ubicar() {
		if (!planta) return;
		ubicando = true;
		geoMsg = '';
		try {
			const res = await fetch(`/api/geocode?q=${encodeURIComponent(planta.direccion)}`);
			const data = await res.json();
			if (data.results?.length) {
				planta.latitud = data.results[0].lat;
				planta.longitud = data.results[0].lng;
				geoMsg = data.results[0].display_name;
			} else {
				geoMsg = 'No se encontró. Ajusta coordenadas a mano.';
			}
		} catch {
			geoMsg = 'Error de geocodificación.';
		}
		ubicando = false;
	}

	async function guardar(e: Event) {
		e.preventDefault();
		if (!planta) return;
		saving = true;
		msg = '';
		const { error: err } = await getSupabaseBrowser()
			.from('plantas')
			.update({
				nombre: planta.nombre,
				cliente: planta.cliente,
				correo_contacto: planta.correo_contacto,
				direccion: planta.direccion,
				latitud: planta.latitud,
				longitud: planta.longitud
			})
			.eq('id', planta.id);
		saving = false;
		msg = err ? err.message : 'Planta actualizada';
	}
</script>

{#if loading}
	<p>Cargando…</p>
{:else if !planta}
	<p class="text-red-700">{error}</p>
{:else}
	<h1 class="mb-4 text-2xl font-black">Editar planta</h1>
	<form class="grid gap-4 lg:grid-cols-2" onsubmit={guardar}>
		<div class="space-y-3 rounded-xl border border-slate-300 bg-white/90 p-4 shadow-sm">
			<label class="block text-sm font-medium"
				>Nombre
				<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={planta.nombre} required />
			</label>
			<label class="block text-sm font-medium"
				>Cliente
				<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={planta.cliente} required />
			</label>
			<label class="block text-sm font-medium"
				>Correo del contacto
				<input
					type="email"
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
					bind:value={planta.correo_contacto}
					required
				/>
			</label>
			<label class="block text-sm font-medium"
				>Dirección
				<textarea
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
					rows="3"
					bind:value={planta.direccion}
					required
				></textarea>
			</label>
			<button
				type="button"
				class="rounded-lg border border-[#1e3a5f] px-4 py-2 text-sm font-semibold text-[#1e3a5f]"
				disabled={ubicando}
				onclick={ubicar}>{ubicando ? 'Ubicando…' : 'Ubicar'}</button
			>
			{#if geoMsg}<p class="text-xs text-slate-600">{geoMsg}</p>{/if}
			<div class="grid grid-cols-2 gap-2">
				<label class="block text-sm font-medium"
					>Latitud
					<input
						type="number"
						step="any"
						class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
						bind:value={planta.latitud}
						required
					/>
				</label>
				<label class="block text-sm font-medium"
					>Longitud
					<input
						type="number"
						step="any"
						class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
						bind:value={planta.longitud}
						required
					/>
				</label>
			</div>
			{#if msg}<p class="text-sm text-green-700">{msg}</p>{/if}
			<button type="submit" disabled={saving} class="rounded-lg bg-[#0f1c2e] px-4 py-2.5 font-semibold text-white"
				>{saving ? 'Guardando…' : 'Guardar cambios'}</button
			>
			<p><a class="text-sm underline" href="/plantas">← Volver</a></p>
		</div>
		<MapaPlanta
			lat={planta.latitud}
			lng={planta.longitud}
			radioMetros={planta.geocerca_metros}
			height="420px"
			draggable={true}
			onMove={(la, ln) => {
				if (planta) {
					planta.latitud = la;
					planta.longitud = ln;
				}
			}}
		/>
	</form>
{/if}

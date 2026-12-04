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
	let buscandoDomicilio = $state(false);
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
				longitud: planta.longitud,
				geocerca_metros: planta.geocerca_metros
			})
			.eq('id', planta.id);
		saving = false;
		msg = err ? err.message : 'Planta actualizada';
	}

	async function autocompletarDomicilioDesdePin(nuevaLat: number, nuevaLng: number) {
		buscandoDomicilio = true;
		geoMsg = '';
		try {
			const res = await fetch(`/api/reverse-geocode?lat=${nuevaLat}&lng=${nuevaLng}`);
			const data = await res.json();
			if (data.display_name && planta) {
				planta.direccion = data.display_name;
				geoMsg = 'Domicilio actualizado desde el pin del mapa.';
			} else {
				geoMsg = 'No se pudo obtener un domicilio para ese punto.';
			}
		} catch {
			geoMsg = 'No se pudo completar el domicilio desde el pin.';
		} finally {
			buscandoDomicilio = false;
		}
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
			<label class="block text-sm font-medium"
				>Geocerca (metros)
				<input
					type="number"
					min="30"
					max="5000"
					step="10"
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
					bind:value={planta.geocerca_metros}
					required
				/>
			</label>
			<p class="text-xs text-slate-500">
				Mueve el pin en el mapa para actualizar coordenadas y llenar el domicilio automáticamente.
			</p>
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
			onMove={async (la, ln) => {
				if (planta) {
					planta.latitud = la;
					planta.longitud = ln;
				}
				await autocompletarDomicilioDesdePin(la, ln);
			}}
		/>
		{#if buscandoDomicilio}
			<p class="mt-2 text-xs text-slate-500">Buscando domicilio del pin…</p>
		{/if}
	</form>
{/if}

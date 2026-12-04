<script lang="ts">
	import { goto } from '$app/navigation';
	import MapaPlanta from '#lib/components/MapaPlanta.svelte';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';

	let nombre = $state('');
	let cliente = $state('');
	let correo = $state('');
	let direccion = $state('');
	let lat = $state(28.6353);
	let lng = $state(-106.0889);
	let geocerca = $state(150);
	let ubicando = $state(false);
	let buscandoDomicilio = $state(false);
	let geoMsg = $state('');
	let error = $state('');
	let saving = $state(false);

	async function ubicar() {
		geoMsg = '';
		ubicando = true;
		try {
			const res = await fetch(`/api/geocode?q=${encodeURIComponent(direccion)}`);
			const data = await res.json();
			if (data.results?.length) {
				lat = data.results[0].lat;
				lng = data.results[0].lng;
				geoMsg = data.results[0].display_name;
			} else {
				geoMsg =
					'Nominatim no encontró la dirección. Captura latitud y longitud a mano o mueve el marcador.';
			}
		} catch {
			geoMsg = 'Error al consultar Nominatim. Puedes capturar coordenadas manualmente.';
		}
		ubicando = false;
	}

	async function guardar(e: Event) {
		e.preventDefault();
		saving = true;
		error = '';
		const supabase = getSupabaseBrowser();
		const {
			data: { user }
		} = await supabase.auth.getUser();

		const { data, error: err } = await supabase
			.from('plantas')
			.insert({
				nombre,
				cliente,
				correo_contacto: correo,
				direccion,
				latitud: lat,
				longitud: lng,
				geocerca_metros: geocerca,
				created_by: user?.id ?? null
			})
			.select('id')
			.single();

		saving = false;
		if (err) {
			error = err.message;
			return;
		}
		goto(`/plantas/${data.id}`);
	}

	async function autocompletarDomicilioDesdePin(nuevaLat: number, nuevaLng: number) {
		buscandoDomicilio = true;
		geoMsg = '';
		try {
			const res = await fetch(`/api/reverse-geocode?lat=${nuevaLat}&lng=${nuevaLng}`);
			const data = await res.json();
			if (data.display_name) {
				direccion = data.display_name;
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

<h1 class="mb-4 text-2xl font-black">Registrar planta</h1>

<form class="grid gap-4 lg:grid-cols-2" onsubmit={guardar}>
	<div class="space-y-3 rounded-xl border border-slate-300 bg-white/90 p-4 shadow-sm">
		<label class="block text-sm font-medium"
			>Nombre
			<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={nombre} required />
		</label>
		<label class="block text-sm font-medium"
			>Cliente
			<input class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={cliente} required />
		</label>
		<label class="block text-sm font-medium"
			>Correo del contacto
			<input
				type="email"
				class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
				bind:value={correo}
				required
			/>
		</label>
		<label class="block text-sm font-medium"
			>Dirección
			<textarea class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" rows="3" bind:value={direccion} required
			></textarea>
		</label>
		<button
			type="button"
			class="rounded-lg border border-[#1e3a5f] px-4 py-2 text-sm font-semibold text-[#1e3a5f] hover:bg-slate-50 disabled:opacity-60"
			disabled={ubicando || !direccion.trim()}
			onclick={ubicar}
		>
			{ubicando ? 'Ubicando…' : 'Ubicar'}
		</button>
		{#if geoMsg}
			<p class="text-xs text-slate-600">{geoMsg}</p>
		{/if}
		<div class="grid grid-cols-2 gap-2">
			<label class="block text-sm font-medium"
				>Latitud
				<input type="number" step="any" class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={lat} required />
			</label>
			<label class="block text-sm font-medium"
				>Longitud
				<input type="number" step="any" class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={lng} required />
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
				bind:value={geocerca}
				required
			/>
		</label>
		<p class="text-xs text-slate-500">
			Mueve el pin en el mapa para actualizar coordenadas y llenar el domicilio automáticamente.
		</p>
		{#if error}
			<p class="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>
		{/if}
		<button
			type="submit"
			disabled={saving}
			class="rounded-lg bg-[#0f1c2e] px-4 py-2.5 font-semibold text-white disabled:opacity-60"
		>
			{saving ? 'Guardando…' : 'Guardar planta'}
		</button>
	</div>

	<div>
		<MapaPlanta
			{lat}
			{lng}
			radioMetros={geocerca}
			height="420px"
			draggable={true}
			onMove={async (la, ln) => {
				lat = la;
				lng = ln;
				await autocompletarDomicilioDesdePin(la, ln);
			}}
		/>
		{#if buscandoDomicilio}
			<p class="mt-2 text-xs text-slate-500">Buscando domicilio del pin…</p>
		{/if}
	</div>
</form>

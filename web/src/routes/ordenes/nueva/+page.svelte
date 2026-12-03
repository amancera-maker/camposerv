<script lang="ts">
	import { onMount } from 'svelte';
	import { goto } from '$app/navigation';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';
	import type { Planta, Profile } from '#lib/types.ts';

	let plantas = $state<Planta[]>([]);
	let tecnicos = $state<Profile[]>([]);
	let plantaId = $state('');
	let tecnicoId = $state('');
	let fecha = $state('');
	let descripcion = $state('');
	let loading = $state(false);
	let error = $state('');
	let climaMsg = $state('');
	let feriadoMsg = $state('');
	let alertaClima = $state('');

	onMount(async () => {
		const supabase = getSupabaseBrowser();
		const [{ data: p }, { data: t }] = await Promise.all([
			supabase.from('plantas').select('*').order('nombre'),
			supabase.from('profiles').select('*').eq('rol', 'Tecnico').order('nombre')
		]);
		plantas = (p ?? []) as Planta[];
		tecnicos = (t ?? []) as Profile[];
		const today = new Date();
		fecha = today.toISOString().slice(0, 10);
	});

	async function checarFeriado() {
		feriadoMsg = '';
		if (!fecha) return;
		const res = await fetch(`/api/feriados?fecha=${fecha}`);
		const data = await res.json();
		if (data.feriado) {
			feriadoMsg = `Atención: ${fecha} es feriado en México (${data.nombre}).`;
		}
	}

	async function guardar(e: Event) {
		e.preventDefault();
		error = '';
		alertaClima = '';
		climaMsg = '';
		loading = true;

		const supabase = getSupabaseBrowser();
		const {
			data: { user }
		} = await supabase.auth.getUser();
		if (!user) {
			error = 'Sesión expirada.';
			loading = false;
			return;
		}

		const planta = plantas.find((p) => p.id === plantaId);
		let clima = {
			temp_max: null as number | null,
			temp_min: null as number | null,
			probabilidad_lluvia: null as number | null,
			clima_disponible: false
		};

		if (planta) {
			try {
				const res = await fetch(
					`/api/clima?lat=${planta.latitud}&lng=${planta.longitud}&fecha=${fecha}`
				);
				const data = await res.json();
				if (data.disponible) {
					clima = {
						temp_max: data.temp_max,
						temp_min: data.temp_min,
						probabilidad_lluvia: data.probabilidad_lluvia,
						clima_disponible: true
					};
					climaMsg = `Clima: máx ${data.temp_max} °C · mín ${data.temp_min} °C · lluvia ${data.probabilidad_lluvia}%`;
					if (data.alerta_calor) {
						alertaClima = `Alerta: temperatura máxima mayor a 38 °C (${data.temp_max} °C).`;
					}
					if (data.alerta_frio) {
						alertaClima = `Alerta: temperatura mínima menor a 0 °C (${data.temp_min} °C).`;
					}
				} else {
					climaMsg = 'Pronóstico no disponible';
				}
			} catch {
				climaMsg = 'Pronóstico no disponible';
			}
		}

		const { data, error: err } = await supabase
			.from('ordenes')
			.insert({
				planta_id: plantaId,
				tecnico_id: tecnicoId,
				descripcion,
				fecha_programada: fecha,
				estado: 'ASIGNADA',
				...clima,
				created_by: user.id
			})
			.select('id')
			.single();

		loading = false;
		if (err) {
			error = err.message || 'No se pudo guardar la orden.';
			return;
		}

		goto(`/ordenes/${data.id}`);
	}
</script>

<h1 class="mb-1 text-2xl font-black">Nueva orden de servicio</h1>
<p class="mb-5 text-sm text-slate-600">Se consulta el clima al guardar. Si la API falla, la orden se crea igual.</p>

<form class="max-w-2xl space-y-4 rounded-xl border border-slate-300 bg-white/90 p-5 shadow-sm" onsubmit={guardar}>
	<label class="block text-sm font-medium">
		Planta
		<select class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={plantaId} required>
			<option value="" disabled>Selecciona una planta</option>
			{#each plantas as p}
				<option value={p.id}>{p.nombre} — {p.cliente}</option>
			{/each}
		</select>
	</label>

	<label class="block text-sm font-medium">
		Fecha programada
		<input
			type="date"
			class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
			bind:value={fecha}
			required
			onchange={checarFeriado}
		/>
	</label>

	{#if feriadoMsg}
		<p class="rounded-lg bg-amber-50 px-3 py-2 text-sm text-amber-800">{feriadoMsg}</p>
	{/if}

	<label class="block text-sm font-medium">
		Técnico asignado
		<select class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2" bind:value={tecnicoId} required>
			<option value="" disabled>Selecciona un técnico</option>
			{#each tecnicos as t}
				<option value={t.id}>{t.nombre} ({t.email})</option>
			{/each}
		</select>
	</label>

	<label class="block text-sm font-medium">
		Descripción del trabajo
		<textarea
			class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2"
			rows="4"
			bind:value={descripcion}
			required
		></textarea>
	</label>

	{#if climaMsg}
		<p class="text-sm text-slate-700">{climaMsg}</p>
	{/if}
	{#if alertaClima}
		<p class="rounded-lg bg-red-50 px-3 py-2 text-sm font-semibold text-red-700">{alertaClima}</p>
	{/if}
	{#if error}
		<p class="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>
	{/if}

	<div class="flex gap-2">
		<button
			type="submit"
			disabled={loading}
			class="rounded-lg bg-[#0f1c2e] px-4 py-2.5 font-semibold text-white hover:bg-[#1e3a5f] disabled:opacity-60"
		>
			{loading ? 'Guardando…' : 'Crear orden'}
		</button>
		<a href="/ordenes" class="rounded-lg border border-slate-300 px-4 py-2.5">Cancelar</a>
	</div>
</form>

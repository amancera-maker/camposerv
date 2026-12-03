<script lang="ts">
	import { onMount } from 'svelte';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';
	import type { Planta } from '#lib/types.ts';

	let plantas = $state<Planta[]>([]);
	let loading = $state(true);

	onMount(async () => {
		const { data } = await getSupabaseBrowser().from('plantas').select('*').order('nombre');
		plantas = (data ?? []) as Planta[];
		loading = false;
	});
</script>

<div class="mb-5 flex flex-wrap items-end justify-between gap-3">
	<div>
		<h1 class="text-2xl font-black">Plantas</h1>
		<p class="text-sm text-slate-600">Geocerca fija de 150 m alrededor del punto.</p>
	</div>
	<a
		href="/plantas/nueva"
		class="rounded-lg bg-[#e85d04] px-4 py-2.5 text-sm font-semibold text-white hover:bg-[#d45203]"
		>Registrar planta</a
	>
</div>

{#if loading}
	<p>Cargando…</p>
{:else}
	<div class="overflow-x-auto rounded-xl border border-slate-300 bg-white/90 shadow-sm">
		<table class="min-w-full text-left text-sm">
			<thead class="bg-[#0f1c2e] text-white">
				<tr>
					<th class="px-3 py-3">Nombre</th>
					<th class="px-3 py-3">Cliente</th>
					<th class="px-3 py-3">Correo</th>
					<th class="px-3 py-3">Dirección</th>
					<th class="px-3 py-3"></th>
				</tr>
			</thead>
			<tbody>
				{#each plantas as p}
					<tr class="border-t border-slate-200">
						<td class="px-3 py-3 font-semibold">{p.nombre}</td>
						<td class="px-3 py-3">{p.cliente}</td>
						<td class="px-3 py-3">{p.correo_contacto}</td>
						<td class="px-3 py-3 max-w-xs truncate">{p.direccion}</td>
						<td class="px-3 py-3">
							<a class="font-semibold text-[#1e3a5f] underline" href={`/plantas/${p.id}`}>Editar</a>
						</td>
					</tr>
				{:else}
					<tr>
						<td colspan="5" class="px-3 py-8 text-center text-slate-500">No hay plantas registradas.</td>
					</tr>
				{/each}
			</tbody>
		</table>
	</div>
{/if}

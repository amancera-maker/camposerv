<script lang="ts">
	import '../app.css';
	import favicon from '#lib/assets/favicon.svg';
	import { onMount } from 'svelte';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';
	import type { Profile } from '#lib/types.ts';
	import type { LayoutProps } from './$types';

	let { children }: LayoutProps = $props();

	let profile = $state<Profile | null>(null);
	let loading = $state(true);
	let authReady = $state(false);

	const publicPaths = ['/login'];

	onMount(() => {
		const supabase = getSupabaseBrowser();

		async function loadProfile(userId: string) {
			const { data } = await supabase.from('profiles').select('*').eq('id', userId).single();
			profile = data as Profile | null;
		}

		supabase.auth.getSession().then(async ({ data }) => {
			if (data.session?.user) {
				await loadProfile(data.session.user.id);
			}
			authReady = true;
			loading = false;
		});

		const { data: sub } = supabase.auth.onAuthStateChange(async (_event, session) => {
			if (session?.user) {
				await loadProfile(session.user.id);
			} else {
				profile = null;
			}
			authReady = true;
			loading = false;
		});

		return () => sub.subscription.unsubscribe();
	});

	$effect(() => {
		if (!authReady) return;
		const path = page.url.pathname;
		const isPublic = publicPaths.includes(path);

		if (!profile && !isPublic) {
			goto('/login');
			return;
		}

		if (profile && profile.rol !== 'Coordinador' && !isPublic) {
			// Técnicos solo usan la app móvil
			profile = null;
			getSupabaseBrowser().auth.signOut();
			goto('/login');
		}

		if (profile && path === '/login') {
			goto('/ordenes');
		}
	});

	async function cerrarSesion() {
		await getSupabaseBrowser().auth.signOut();
		profile = null;
		goto('/login');
	}
</script>

<svelte:head>
	<link rel="icon" href={favicon} />
	<title>CampoServ</title>
</svelte:head>

{#if loading}
	<div class="flex min-h-screen items-center justify-center text-slate-600">Cargando…</div>
{:else if page.url.pathname === '/login'}
	{@render children()}
{:else}
	<div class="min-h-screen">
		<header class="border-b border-slate-300/70 bg-[#0f1c2e] text-white shadow">
			<div class="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-3">
				<a href="/ordenes" class="flex items-baseline gap-2">
					<span class="text-xl font-black tracking-tight">CampoServ</span>
					<span class="hidden text-xs text-slate-300 sm:inline">SINSA · Chihuahua</span>
				</a>
				<nav class="flex flex-wrap items-center gap-2 text-sm font-semibold">
					<a
						href="/ordenes"
						class="rounded-lg px-3 py-2 hover:bg-white/10 {page.url.pathname.startsWith('/ordenes')
							? 'bg-white/15'
							: ''}">Órdenes</a
					>
					<a
						href="/plantas"
						class="rounded-lg px-3 py-2 hover:bg-white/10 {page.url.pathname.startsWith('/plantas')
							? 'bg-white/15'
							: ''}">Plantas</a
					>
					<a
						href="/ordenes/nueva"
						class="rounded-lg bg-[#e85d04] px-3 py-2 text-white hover:bg-[#d45203]">Nueva orden</a
					>
					{#if profile}
						<span class="hidden text-slate-300 md:inline">{profile.nombre}</span>
					{/if}
					<button
						type="button"
						class="rounded-lg border border-white/30 px-3 py-2 hover:bg-white/10"
						onclick={cerrarSesion}>Salir</button
					>
				</nav>
			</div>
		</header>
		<main class="mx-auto max-w-6xl px-4 py-6">
			{@render children()}
		</main>
	</div>
{/if}

<script lang="ts">
	import { getSupabaseBrowser } from '#lib/supabaseClient.ts';

	let email = $state('');
	let password = $state('');
	let error = $state('');
	let loading = $state(false);

	async function entrar(e: Event) {
		e.preventDefault();
		error = '';
		loading = true;
		const supabase = getSupabaseBrowser();
		const { data, error: err } = await supabase.auth.signInWithPassword({ email, password });
		if (err) {
			error = 'No se pudo iniciar sesión. Revisa correo y contraseña.';
			loading = false;
			return;
		}

		const { data: profile, error: profileErr } = await supabase
			.from('profiles')
			.select('rol')
			.eq('id', data.user.id)
			.maybeSingle();

		if (profileErr) {
			await supabase.auth.signOut();
			error = `No se pudo leer el perfil: ${profileErr.message}`;
			loading = false;
			return;
		}

		if (!profile) {
			await supabase.auth.signOut();
			error =
				'No se encontró tu perfil en la base de datos. Revisa la tabla profiles en Supabase.';
			loading = false;
			return;
		}

		if (profile.rol !== 'Coordinador') {
			await supabase.auth.signOut();
			error = `Tu rol actual es "${profile.rol}". Debe ser Coordinador para el panel web.`;
			loading = false;
			return;
		}

		loading = false;
		window.location.href = '/ordenes';
	}
</script>

<div class="flex min-h-screen items-center justify-center px-4">
	<div class="w-full max-w-md rounded-2xl border border-slate-300 bg-white/90 p-8 shadow-xl backdrop-blur">
		<p class="text-sm font-semibold uppercase tracking-[0.2em] text-[#e85d04]">SINSA</p>
		<h1 class="mt-1 text-3xl font-black text-[#0f1c2e]">CampoServ</h1>
		<p class="mt-2 text-sm text-slate-600">
			Panel de coordinación. Inicia sesión con tu cuenta de coordinador.
		</p>

		<form class="mt-6 space-y-4" onsubmit={entrar}>
			<label class="block text-sm font-medium">
				Correo
				<input
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 outline-none focus:border-[#1e3a5f]"
					type="email"
					bind:value={email}
					required
					autocomplete="username"
				/>
			</label>
			<label class="block text-sm font-medium">
				Contraseña
				<input
					class="mt-1 w-full rounded-lg border border-slate-300 px-3 py-2 outline-none focus:border-[#1e3a5f]"
					type="password"
					bind:value={password}
					required
					autocomplete="current-password"
				/>
			</label>

			{#if error}
				<p class="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>
			{/if}

			<button
				type="submit"
				disabled={loading}
				class="w-full rounded-lg bg-[#0f1c2e] px-4 py-3 font-semibold text-white hover:bg-[#1e3a5f] disabled:opacity-60"
			>
				{loading ? 'Entrando…' : 'Entrar'}
			</button>
		</form>
	</div>
</div>

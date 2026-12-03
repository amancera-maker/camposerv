<script lang="ts">
	import { onMount } from 'svelte';
	import { goto } from '$app/navigation';

	onMount(() => {
		goto('/ordenes');
	});
</script>

<p class="text-slate-600">Redirigiendo al tablero…</p>

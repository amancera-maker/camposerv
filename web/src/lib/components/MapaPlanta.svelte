<script lang="ts">
	import { onDestroy, onMount } from 'svelte';
	import type { Map as LeafletMap, Circle, Marker } from 'leaflet';

	interface Props {
		lat: number;
		lng: number;
		radioMetros?: number;
		height?: string;
		draggable?: boolean;
		onMove?: (lat: number, lng: number) => void;
	}

	let {
		lat,
		lng,
		radioMetros = 150,
		height = '280px',
		draggable = false,
		onMove
	}: Props = $props();

	let container: HTMLDivElement | undefined = $state();
	let map: LeafletMap | undefined;
	let marker: Marker | undefined;
	let circle: Circle | undefined;

	onMount(async () => {
		const L = await import('leaflet');

		// Fix default marker icons in bundlers
		const iconRetina = new URL('leaflet/dist/images/marker-icon-2x.png', import.meta.url).href;
		const iconUrl = new URL('leaflet/dist/images/marker-icon.png', import.meta.url).href;
		const shadowUrl = new URL('leaflet/dist/images/marker-shadow.png', import.meta.url).href;
		L.Icon.Default.mergeOptions({ iconRetinaUrl: iconRetina, iconUrl, shadowUrl });

		if (!container) return;

		map = L.map(container).setView([lat, lng], 16);
		L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
			attribution: '© OpenStreetMap',
			maxZoom: 19
		}).addTo(map);

		marker = L.marker([lat, lng], { draggable }).addTo(map);
		circle = L.circle([lat, lng], {
			radius: radioMetros,
			color: '#e85d04',
			fillColor: '#e85d04',
			fillOpacity: 0.15,
			weight: 2
		}).addTo(map);

		if (draggable && onMove) {
			marker.on('dragend', () => {
				const p = marker!.getLatLng();
				circle!.setLatLng(p);
				onMove(p.lat, p.lng);
			});
		}

		setTimeout(() => map?.invalidateSize(), 50);
	});

	$effect(() => {
		if (!map || !marker || !circle) return;
		const pos = { lat, lng };
		marker.setLatLng(pos);
		circle.setLatLng(pos);
		circle.setRadius(radioMetros);
		map.setView(pos);
	});

	onDestroy(() => {
		map?.remove();
		map = undefined;
	});
</script>

<div class="overflow-hidden rounded-xl border border-slate-300 shadow-sm" style="height: {height};">
	<div bind:this={container} class="h-full w-full"></div>
</div>
<p class="mt-1 text-xs text-slate-500">© OpenStreetMap — geocerca de {radioMetros} m</p>

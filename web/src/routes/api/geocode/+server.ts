import { json } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

export const GET: RequestHandler = async ({ url }) => {
	const q = url.searchParams.get('q')?.trim();
	if (!q) {
		return json({ error: 'Falta la dirección' }, { status: 400 });
	}

	const controller = new AbortController();
	const timer = setTimeout(() => controller.abort(), 5000);

	try {
		const endpoint = new URL('https://nominatim.openstreetmap.org/search');
		endpoint.searchParams.set('q', q);
		endpoint.searchParams.set('format', 'json');
		endpoint.searchParams.set('limit', '1');
		endpoint.searchParams.set('countrycodes', 'mx');

		const res = await fetch(endpoint, {
			headers: {
				'User-Agent': 'CampoServ/1.0 (SINSA Chihuahua; proyecto-academico-uach)',
				Accept: 'application/json'
			},
			signal: controller.signal
		});

		if (!res.ok) {
			return json({ error: 'Nominatim no respondió', results: [] }, { status: 502 });
		}

		const data = (await res.json()) as Array<{ lat: string; lon: string; display_name: string }>;
		if (!data.length) {
			return json({ results: [], message: 'No se encontró la dirección' });
		}

		const first = data[0];
		return json({
			results: [
				{
					lat: Number(first.lat),
					lng: Number(first.lon),
					display_name: first.display_name
				}
			]
		});
	} catch {
		return json(
			{ error: 'No se pudo geocodificar (tiempo agotado o red)', results: [] },
			{ status: 504 }
		);
	} finally {
		clearTimeout(timer);
	}
};

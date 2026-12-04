import { json } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

export const GET: RequestHandler = async ({ url }) => {
	const lat = Number(url.searchParams.get('lat'));
	const lng = Number(url.searchParams.get('lng'));
	if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
		return json({ error: 'Parámetros inválidos' }, { status: 400 });
	}

	const controller = new AbortController();
	const timer = setTimeout(() => controller.abort(), 5000);

	try {
		const endpoint = new URL('https://nominatim.openstreetmap.org/reverse');
		endpoint.searchParams.set('lat', String(lat));
		endpoint.searchParams.set('lon', String(lng));
		endpoint.searchParams.set('format', 'jsonv2');
		endpoint.searchParams.set('zoom', '18');
		endpoint.searchParams.set('addressdetails', '1');

		const res = await fetch(endpoint, {
			headers: {
				'User-Agent': 'CampoServ/1.0 (SINSA Chihuahua; proyecto-academico-uach)',
				Accept: 'application/json'
			},
			signal: controller.signal
		});

		if (!res.ok) {
			return json({ error: 'Nominatim no respondió' }, { status: 502 });
		}

		const data = (await res.json()) as { display_name?: string };
		return json({ display_name: data.display_name ?? '' });
	} catch {
		return json({ error: 'No se pudo obtener el domicilio' }, { status: 504 });
	} finally {
		clearTimeout(timer);
	}
};

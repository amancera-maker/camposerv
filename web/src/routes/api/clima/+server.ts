import { json } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

export const GET: RequestHandler = async ({ url }) => {
	const lat = Number(url.searchParams.get('lat'));
	const lng = Number(url.searchParams.get('lng'));
	const fecha = url.searchParams.get('fecha');

	if (!Number.isFinite(lat) || !Number.isFinite(lng) || !fecha) {
		return json({ error: 'Parámetros inválidos' }, { status: 400 });
	}

	const controller = new AbortController();
	const timer = setTimeout(() => controller.abort(), 5000);

	try {
		const endpoint = new URL('https://api.open-meteo.com/v1/forecast');
		endpoint.searchParams.set('latitude', String(lat));
		endpoint.searchParams.set('longitude', String(lng));
		endpoint.searchParams.set('daily', 'temperature_2m_max,temperature_2m_min,precipitation_probability_max');
		endpoint.searchParams.set('timezone', 'America/Chihuahua');
		endpoint.searchParams.set('start_date', fecha);
		endpoint.searchParams.set('end_date', fecha);

		const res = await fetch(endpoint, { signal: controller.signal });
		if (!res.ok) {
			return json({ disponible: false, message: 'Pronóstico no disponible' });
		}

		const data = await res.json();
		const daily = data?.daily;
		if (!daily?.time?.length) {
			return json({ disponible: false, message: 'Pronóstico no disponible' });
		}

		const tempMax = daily.temperature_2m_max?.[0] ?? null;
		const tempMin = daily.temperature_2m_min?.[0] ?? null;
		const lluvia = daily.precipitation_probability_max?.[0] ?? null;

		const alertaCalor = typeof tempMax === 'number' && tempMax > 38;
		const alertaFrio = typeof tempMin === 'number' && tempMin < 0;

		return json({
			disponible: true,
			temp_max: tempMax,
			temp_min: tempMin,
			probabilidad_lluvia: lluvia,
			alerta_calor: alertaCalor,
			alerta_frio: alertaFrio
		});
	} catch {
		return json({ disponible: false, message: 'Pronóstico no disponible' });
	} finally {
		clearTimeout(timer);
	}
};

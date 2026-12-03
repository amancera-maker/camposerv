import { json } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

let cache: { year: number; dates: Set<string>; names: Record<string, string> } | null = null;

export const GET: RequestHandler = async ({ url }) => {
	const fecha = url.searchParams.get('fecha');
	if (!fecha || !/^\d{4}-\d{2}-\d{2}$/.test(fecha)) {
		return json({ error: 'Fecha inválida' }, { status: 400 });
	}

	const year = Number(fecha.slice(0, 4));
	const controller = new AbortController();
	const timer = setTimeout(() => controller.abort(), 5000);

	try {
		if (!cache || cache.year !== year) {
			const res = await fetch(`https://date.nager.at/api/v3/PublicHolidays/${year}/MX`, {
				signal: controller.signal
			});
			if (!res.ok) {
				return json({ feriado: false });
			}
			const list = (await res.json()) as Array<{ date: string; localName: string }>;
			cache = {
				year,
				dates: new Set(list.map((h) => h.date)),
				names: Object.fromEntries(list.map((h) => [h.date, h.localName]))
			};
		}

		const feriado = cache.dates.has(fecha);
		return json({
			feriado,
			nombre: feriado ? cache.names[fecha] : null
		});
	} catch {
		return json({ feriado: false });
	} finally {
		clearTimeout(timer);
	}
};

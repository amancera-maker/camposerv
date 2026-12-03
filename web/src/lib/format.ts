const TZ = 'America/Chihuahua';

export function formatFecha(isoDate: string | null | undefined): string {
	if (!isoDate) return '—';
	const d = isoDate.includes('T') ? new Date(isoDate) : new Date(`${isoDate}T12:00:00`);
	return new Intl.DateTimeFormat('es-MX', {
		timeZone: TZ,
		day: '2-digit',
		month: '2-digit',
		year: 'numeric'
	}).format(d);
}

export function formatFechaHora(iso: string | null | undefined): string {
	if (!iso) return '—';
	return new Intl.DateTimeFormat('es-MX', {
		timeZone: TZ,
		day: '2-digit',
		month: '2-digit',
		year: 'numeric',
		hour: '2-digit',
		minute: '2-digit',
		hour12: false
	}).format(new Date(iso));
}

export function badgeClass(estado: string): string {
	switch (estado) {
		case 'ASIGNADA':
			return 'badge badge-asignada';
		case 'EN_SITIO':
			return 'badge badge-ensito';
		case 'COMPLETADA':
			return 'badge badge-completada';
		case 'CANCELADA':
			return 'badge badge-cancelada';
		default:
			return 'badge';
	}
}

export function etiquetaEstado(estado: string): string {
	switch (estado) {
		case 'ASIGNADA':
			return 'Asignada';
		case 'EN_SITIO':
			return 'En sitio';
		case 'COMPLETADA':
			return 'Completada';
		case 'CANCELADA':
			return 'Cancelada';
		default:
			return estado;
	}
}

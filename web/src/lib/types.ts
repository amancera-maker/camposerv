export type Rol = 'Coordinador' | 'Tecnico';

export type EstadoOrden = 'ASIGNADA' | 'EN_SITIO' | 'COMPLETADA' | 'CANCELADA';

export interface Profile {
	id: string;
	nombre: string;
	email: string;
	rol: Rol;
}

export interface Planta {
	id: string;
	nombre: string;
	cliente: string;
	correo_contacto: string;
	direccion: string;
	latitud: number;
	longitud: number;
	geocerca_metros: number;
	created_at?: string;
}

export interface Orden {
	id: string;
	folio: string;
	planta_id: string;
	tecnico_id: string;
	descripcion: string;
	fecha_programada: string;
	estado: EstadoOrden;
	temp_max: number | null;
	temp_min: number | null;
	probabilidad_lluvia: number | null;
	clima_disponible: boolean;
	hora_llegada: string | null;
	lat_llegada: number | null;
	lng_llegada: number | null;
	hora_cierre: string | null;
	notas: string | null;
	reporte_enviado_at: string | null;
	motivo_cancelacion: string | null;
	created_at?: string;
	plantas?: Planta | null;
	tecnico?: Profile | null;
	evidencias?: Evidencia[];
}

export interface Evidencia {
	id: string;
	orden_id: string;
	etiqueta: 'Antes' | 'Despues';
	storage_path: string;
	created_at?: string;
	public_url?: string;
}

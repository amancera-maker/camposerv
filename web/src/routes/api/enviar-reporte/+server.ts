import { json } from '@sveltejs/kit';
import { BREVO_API_KEY, RESEND_API_KEY, EMAIL_FROM } from '$app/env/private';
import { PUBLIC_SUPABASE_URL } from '$app/env/public';
import { getSupabaseAdmin } from '#lib/server/supabaseAdmin.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
	const body = await request.json().catch(() => null);
	const ordenId = body?.ordenId as string | undefined;
	if (!ordenId) {
		return json({ error: 'Falta ordenId' }, { status: 400 });
	}

	const admin = getSupabaseAdmin();
	const { data: orden, error } = await admin
		.from('ordenes')
		.select(
			`
			*,
			plantas (*),
			tecnico:profiles!ordenes_tecnico_id_fkey (nombre, email),
			evidencias (*)
		`
		)
		.eq('id', ordenId)
		.single();

	if (error || !orden) {
		return json({ error: 'Orden no encontrada' }, { status: 404 });
	}

	if (orden.estado !== 'COMPLETADA') {
		return json({ error: 'Solo se pueden reportar órdenes completadas' }, { status: 400 });
	}

	const planta = orden.plantas;
	const tecnico = orden.tecnico;
	const evidencias = (orden.evidencias ?? []) as Array<{ etiqueta: string; storage_path: string }>;

	const fotoLinks = evidencias
		.map((e) => {
			const url = `${PUBLIC_SUPABASE_URL}/storage/v1/object/public/evidencias/${e.storage_path}`;
			return `<li><strong>${e.etiqueta}:</strong> <a href="${url}">${url}</a></li>`;
		})
		.join('');

	const html = `
		<div style="font-family:Segoe UI,Arial,sans-serif;max-width:560px;margin:0 auto;color:#0f1c2e;">
			<h1 style="font-size:20px;">Reporte de servicio — CampoServ</h1>
			<p>Estimado contacto de <strong>${planta?.cliente ?? ''}</strong>,</p>
			<p>Adjuntamos el resumen del servicio realizado en <strong>${planta?.nombre ?? ''}</strong>.</p>
			<table style="width:100%;border-collapse:collapse;font-size:14px;">
				<tr><td style="padding:6px 0;"><strong>Folio</strong></td><td>${orden.folio}</td></tr>
				<tr><td style="padding:6px 0;"><strong>Planta</strong></td><td>${planta?.nombre ?? ''}</td></tr>
				<tr><td style="padding:6px 0;"><strong>Técnico</strong></td><td>${tecnico?.nombre ?? ''}</td></tr>
				<tr><td style="padding:6px 0;"><strong>Llegada</strong></td><td>${orden.hora_llegada ?? '—'}</td></tr>
				<tr><td style="padding:6px 0;"><strong>Cierre</strong></td><td>${orden.hora_cierre ?? '—'}</td></tr>
			</table>
			<p><strong>Notas del técnico</strong></p>
			<p style="background:#f4efe6;padding:12px;border-radius:8px;">${orden.notas ?? 'Sin notas'}</p>
			<p><strong>Evidencias</strong></p>
			<ul>${fotoLinks || '<li>Sin fotos</li>'}</ul>
			<p style="font-size:12px;color:#64748b;">SINSA — Servicios Industriales del Norte · CampoServ</p>
		</div>
	`;

	const fromEmail = EMAIL_FROM;
	const toEmail = planta?.correo_contacto as string;

	if (!BREVO_API_KEY && !RESEND_API_KEY) {
		return json(
			{
				error:
					'Falta BREVO_API_KEY o RESEND_API_KEY en el servidor. Configúrala en el hosting.'
			},
			{ status: 500 }
		);
	}

	try {
		let ok = false;
		let detail = '';

		if (BREVO_API_KEY) {
			const senderEmail = fromEmail.includes('<')
				? (fromEmail.match(/<([^>]+)>/)?.[1] ?? fromEmail)
				: fromEmail;
			const res = await fetch('https://api.brevo.com/v3/smtp/email', {
				method: 'POST',
				headers: {
					'api-key': BREVO_API_KEY,
					'Content-Type': 'application/json',
					Accept: 'application/json'
				},
				body: JSON.stringify({
					sender: {
						name: 'CampoServ SINSA',
						email: senderEmail
					},
					to: [{ email: toEmail }],
					subject: `Reporte de servicio ${orden.folio} — ${planta?.nombre ?? ''}`,
					htmlContent: html
				})
			});
			ok = res.ok;
			detail = await res.text();
		} else {
			const res = await fetch('https://api.resend.com/emails', {
				method: 'POST',
				headers: {
					Authorization: `Bearer ${RESEND_API_KEY}`,
					'Content-Type': 'application/json'
				},
				body: JSON.stringify({
					from: fromEmail,
					to: [toEmail],
					subject: `Reporte de servicio ${orden.folio} — ${planta?.nombre ?? ''}`,
					html
				})
			});
			ok = res.ok;
			detail = await res.text();
		}

		if (!ok) {
			return json({ error: 'Falló el envío de correo', detail }, { status: 502 });
		}

		const enviadoAt = new Date().toISOString();
		await admin.from('ordenes').update({ reporte_enviado_at: enviadoAt }).eq('id', ordenId);

		return json({ ok: true, enviado_at: enviadoAt });
	} catch (e) {
		return json(
			{ error: e instanceof Error ? e.message : 'Error al enviar correo' },
			{ status: 500 }
		);
	}
};

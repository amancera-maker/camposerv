import { defineEnvVars } from '@sveltejs/kit/env';

export const variables = defineEnvVars({
	PUBLIC_SUPABASE_URL: {
		public: true,
		schema: (value: string | undefined) => {
			if (!value) throw new Error('PUBLIC_SUPABASE_URL es obligatoria');
			return value;
		}
	},
	PUBLIC_SUPABASE_ANON_KEY: {
		public: true,
		schema: (value: string | undefined) => {
			if (!value) throw new Error('PUBLIC_SUPABASE_ANON_KEY es obligatoria');
			return value;
		}
	},
	SUPABASE_SERVICE_ROLE_KEY: {
		schema: (value: string | undefined) => value ?? ''
	},
	BREVO_API_KEY: {
		schema: (value: string | undefined) => value ?? ''
	},
	RESEND_API_KEY: {
		schema: (value: string | undefined) => value ?? ''
	},
	EMAIL_FROM: {
		schema: (value: string | undefined) => value ?? 'CampoServ <onboarding@resend.dev>'
	}
});

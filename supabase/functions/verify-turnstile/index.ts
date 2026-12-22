const SITEVERIFY_URL = 'https://challenges.cloudflare.com/turnstile/v0/siteverify';
const SITEVERIFY_TIMEOUT_MS = 8000;
const MAX_TOKEN_LENGTH = 2048;
const GENERIC_FAIL_MESSAGE = 'Verifikasi keamanan gagal. Silakan coba lagi.';

const DEFAULT_ALLOWED_ORIGINS = [
  'http://localhost:5173',
  'http://127.0.0.1:5173'
];

function getAllowedOrigins(): Set<string> {
  const extraOrigins = (Deno.env.get('ALLOWED_ORIGINS') || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  return new Set([...DEFAULT_ALLOWED_ORIGINS, ...extraOrigins]);
}

function buildCorsHeaders(req: Request): Record<string, string> {
  const origin = req.headers.get('Origin') || '';
  const allowedOrigins = getAllowedOrigins();
  const matchedOrigin = origin && allowedOrigins.has(origin) ? origin : '';

  const headers: Record<string, string> = {
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Vary': 'Origin'
  };

  if (matchedOrigin) {
    headers['Access-Control-Allow-Origin'] = matchedOrigin;
  }

  return headers;
}

function jsonResponse(
  status: number,
  corsHeaders: Record<string, string>,
  body: Record<string, unknown>
) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' }
  });
}

Deno.serve(async (req: Request) => {
  const corsHeaders = buildCorsHeaders(req);

  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse(405, corsHeaders, {
      ok: false,
      error: 'Method tidak diizinkan.'
    });
  }

  try {
    const secretKey = (Deno.env.get('TURNSTILE_SECRET_KEY') || '').trim();
    if (!secretKey) {
      return jsonResponse(500, corsHeaders, {
        ok: false,
        error: 'Konfigurasi verifikasi keamanan server belum lengkap.'
      });
    }

    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return jsonResponse(400, corsHeaders, {
        ok: false,
        error: GENERIC_FAIL_MESSAGE
      });
    }

    const rawToken =
      body && typeof body === 'object' ? (body as Record<string, unknown>).token : null;
    const token = typeof rawToken === 'string' ? rawToken.trim() : '';

    if (!token || token.length > MAX_TOKEN_LENGTH) {
      return jsonResponse(400, corsHeaders, {
        ok: false,
        error: GENERIC_FAIL_MESSAGE
      });
    }

    const remoteIp =
      req.headers.get('cf-connecting-ip')?.trim() ||
      req.headers.get('x-forwarded-for')?.split(',')[0]?.trim() ||
      '';

    const formData = new URLSearchParams();
    formData.set('secret', secretKey);
    formData.set('response', token);
    if (remoteIp) {
      formData.set('remoteip', remoteIp);
    }

    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), SITEVERIFY_TIMEOUT_MS);

    let verifyRes: Response;
    let verifyData: Record<string, unknown> | null = null;

    try {
      verifyRes = await fetch(SITEVERIFY_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded'
        },
        body: formData.toString(),
        signal: controller.signal
      });

      try {
        const parsed = await verifyRes.json();
        if (parsed && typeof parsed === 'object') {
          verifyData = parsed as Record<string, unknown>;
        }
      } catch (parseErr) {
        if (parseErr instanceof Error && parseErr.name === 'AbortError') {
          throw parseErr;
        }
        verifyData = null;
      }
    } catch (err) {
      if (err instanceof Error && err.name === 'AbortError') {
        console.warn('[verify-turnstile] siteverify timeout');
        return jsonResponse(504, corsHeaders, {
          ok: false,
          error: GENERIC_FAIL_MESSAGE
        });
      }
      console.warn(
        '[verify-turnstile] siteverify request failed:',
        err instanceof Error ? err.name : 'UnknownError'
      );
      return jsonResponse(400, corsHeaders, {
        ok: false,
        error: GENERIC_FAIL_MESSAGE
      });
    } finally {
      clearTimeout(timeoutId);
    }

    if (!verifyRes.ok || verifyData?.success !== true) {
      const errorCodes = Array.isArray(verifyData?.['error-codes'])
        ? verifyData['error-codes']
        : [];
      console.warn('[verify-turnstile] siteverify rejected', {
        status: verifyRes.status,
        errorCodes
      });
      return jsonResponse(400, corsHeaders, {
        ok: false,
        error: GENERIC_FAIL_MESSAGE
      });
    }

    return jsonResponse(200, corsHeaders, {
      ok: true,
      hostname: typeof verifyData.hostname === 'string' ? verifyData.hostname : null
    });
  } catch {
    console.warn('[verify-turnstile] unexpected internal error');
    return jsonResponse(500, corsHeaders, {
      ok: false,
      error: GENERIC_FAIL_MESSAGE
    });
  }
});

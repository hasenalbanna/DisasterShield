export interface Env {}

const CORS_HEADERS: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

function jsonResponse(body: unknown, status = 200, extraHeaders: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
      ...extraHeaders,
    },
  });
}

export default {
  async fetch(request: Request, _env: Env, ctx: ExecutionContext): Promise<Response> {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const url = new URL(request.url);

    if (url.pathname === '/health' || url.pathname === '/') {
      return jsonResponse({
        service: 'DisasterShield Edge API',
        status: 'ok',
        edge: 'Cloudflare Workers',
        endpoints: ['/weather?lat=6.93&lng=79.85', '/health'],
      });
    }

    if (url.pathname === '/weather') {
      const lat = url.searchParams.get('lat') ?? '6.93';
      const lng = url.searchParams.get('lng') ?? '79.85';

      const cache = caches.default;
      const cacheKey = new Request(url.toString(), request);
      const cached = await cache.match(cacheKey);
      if (cached) {
        return cached;
      }

      const upstreamUrl = new URL('https://api.open-meteo.com/v1/forecast');
      upstreamUrl.searchParams.set('latitude', lat);
      upstreamUrl.searchParams.set('longitude', lng);
      upstreamUrl.searchParams.set('hourly', 'wind_gusts_10m,surface_pressure,precipitation');
      upstreamUrl.searchParams.set('forecast_days', '3');
      upstreamUrl.searchParams.set('timezone', 'auto');

      try {
        const upstreamRes = await fetch(upstreamUrl.toString());
        if (!upstreamRes.ok) {
          return jsonResponse(
            { error: `Upstream Open-Meteo HTTP ${upstreamRes.status}` },
            502,
          );
        }
        const text = await upstreamRes.text();
        const edgeResponse = new Response(text, {
          status: 200,
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'Cache-Control': 'public, max-age=1800',
            'X-Edge-Cache': 'MISS',
            ...CORS_HEADERS,
          },
        });

        ctx.waitUntil(cache.put(cacheKey, edgeResponse.clone()));
        return edgeResponse;
      } catch (err) {
        return jsonResponse(
          { error: 'Failed to reach Open-Meteo', detail: String(err) },
          502,
        );
      }
    }

    return jsonResponse({ error: 'Not Found' }, 404);
  },
};

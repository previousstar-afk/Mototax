// MotoCall aktarma (TURN) kapısı. Cloudflare Workers'a yapıştırılır.
// Gizli bilgiler koda yazılmaz; Worker ayarlarında "Secret" olarak eklenir:
//   TURN_KEY_ID, TURN_KEY_API_TOKEN
export default {
  async fetch(request, env) {
    if (request.method !== 'GET') return new Response('yok', { status: 405 });
    const res = await fetch(
      `https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/generate-ice-servers`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${env.TURN_KEY_API_TOKEN}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ ttl: 86400 }),
      },
    );
    if (!res.ok) return new Response('aktarma bilgisi alinamadi', { status: 502 });
    return new Response(await res.text(), {
      headers: { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' },
    });
  },
};

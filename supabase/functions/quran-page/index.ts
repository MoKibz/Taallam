// Provider credentials and access tokens stay in the edge worker.
let token = "";
let expires = 0;
let pending: Promise<string> | undefined;

async function authorize(id: string, secret: string) {
  if (token && Date.now() < expires) return token;
  pending ??= (async () => {
    const response = await fetch(
      "https://oauth2.quran.foundation/oauth2/token",
      {
        method: "POST",
        headers: {
          "User-Agent": "Madhouse/1.0 (+https://madrasa.khubaib.me)",
          Authorization: "Basic " + btoa(id + ":" + secret),
        },
        body: new URLSearchParams({
          grant_type: "client_credentials",
          scope: Deno.env.get("QF_SCOPE") ||
            "content.quran.read content.translations.read",
        }),
        signal: AbortSignal.timeout(5000),
      },
    );
    if (!response.ok) throw new Error("Authorization unavailable");
    const data = await response.json();
    if (typeof data.access_token !== "string") throw new Error("Missing token");
    expires = Date.now() + (Number(data.expires_in) - 60) * 1000;
    return token = data.access_token;
  })().finally(() => pending = undefined);
  return await pending;
}

Deno.serve(async (req) => {
  const reply = (body: unknown, status: number) =>
    Response.json(body, {
      status,
      headers: { "Cache-Control": "private, no-store" },
    });
  if (req.method !== "POST") return reply({}, 405);
  const input = await req.json().catch(() => null);
  const page = input?.page;
  if (!Number.isInteger(page) || page < 1 || page > 604) return reply({}, 400);
  const id = Deno.env.get("QF_CLIENT_ID"),
    secret = Deno.env.get("QF_CLIENT_SECRET");
  if (!id || !secret) return reply({}, 503);
  try {
    const response = await fetch(
      "https://apis.quran.foundation/content/api/v4/verses/by_page/" + page +
        "?language=en&words=true&translations=131&per_page=50",
      {
        headers: {
          "User-Agent": "Madhouse/1.0 (+https://madrasa.khubaib.me)",
          "x-client-id": id,
          "x-auth-token": await authorize(id, secret),
        },
        signal: AbortSignal.timeout(5000),
      },
    );
    if (!response.ok) {
      if (response.status === 401) expires = 0;
      return reply({}, 503);
    }
    const { verses } = await response.json();
    const meanings: Record<string, string> = {},
      translations: Record<string, string> = {};
    for (const verse of verses) {
      for (const word of verse.words ?? []) {
        if (word.char_type_name === "word" && word.translation?.text) {
          meanings[verse.verse_key + ":" + word.position] =
            word.translation.text;
        }
      }
      const translation = verse.translations?.find((
        t: { resource_id: number },
      ) => t.resource_id === 131);
      if (translation?.text) {
        translations[verse.verse_key] = translation.text.replace(
          /<sup\b[^>]*>[\s\S]*?<\/sup>/gi,
          "",
        ).replace(/<[^>]+>/g, "");
      }
    }
    return reply({ meanings, translations }, 200);
  } catch {
    return reply({}, 503);
  }
});

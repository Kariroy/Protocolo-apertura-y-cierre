// Cloudflare Pages Function → GET /api/fudo-consulta?ruta=sales&…filtros de la API de Fudo
// Puerta de SOLO LECTURA para que Claude consulte Fudo desde la base: select fudo.pedir('sales', '{…}') (migración 033).
// No la usa ninguna pantalla. Mismas claves de Fudo que /api/fudo-cierre.
// Acceso: header X-Puerta con la llave que vive en Supabase Vault; la valida la base (función fudo_puerta_ok).
// Para cortar el acceso: delete from vault.secrets where name = 'fudo_puerta';
import { json, token, todas, SUPABASE_URL, SUPABASE_ANON } from "./fudo-cierre.js";

const RUTAS = ["sales", "products", "product-categories", "expenses", "expense-categories", "payment-methods"];
const PARAM = /^(filter\[\w+\]|fields\[\w+\]|include|sort)$/;

async function llaveOk(request) {
  const t = request.headers.get("X-Puerta") || "";
  if (!/^[0-9a-f]{64}$/.test(t)) return false;
  const r = await fetch(SUPABASE_URL + "/rest/v1/rpc/fudo_puerta_ok", {
    method: "POST",
    headers: { apikey: SUPABASE_ANON, Authorization: "Bearer " + SUPABASE_ANON, "Content-Type": "application/json" },
    body: JSON.stringify({ llave: t }),
  });
  return r.ok && (await r.json()) === true;
}

// los datos de clientes no salen por acá
function sinClientes(x) {
  ["attributes", "relationships"].forEach((k) => {
    Object.keys(x[k] || {}).forEach((c) => { if (/customer/i.test(c)) delete x[k][c]; });
  });
  return x;
}

export async function onRequestGet({ request, env }) {
  try {
    if (!(await llaveOk(request))) return json({ error: "No autorizado" }, 401);
    if (!env.FUDO_API_KEY || !env.FUDO_API_SECRET) return json({ error: "Faltan las claves de Fudo en Cloudflare" }, 500);

    const q = new URL(request.url).searchParams;
    const ruta = q.get("ruta") || "";
    if (!RUTAS.includes(ruta)) return json({ error: "Ruta no permitida. Hay: " + RUTAS.join(", ") }, 400);
    const params = {};
    for (const [k, v] of q) {
      if (k === "ruta") continue;
      if (!PARAM.test(k) || /customer/i.test(k + v)) return json({ error: "Parámetro no permitido: " + k }, 400);
      params[k] = v;
    }
    const r = await todas(await token(env), "/" + ruta, params);
    return json({
      data: r.data.map(sinClientes),
      included: r.included.filter((x) => !/customer/i.test(x.type || "")).map(sinClientes),
    });
  } catch (e) {
    return json({ error: e.message || String(e) }, 502);
  }
}

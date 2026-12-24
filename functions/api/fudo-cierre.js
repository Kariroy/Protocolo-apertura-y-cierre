// Cloudflare Pages Function → GET /api/fudo-cierre?mes=YYYY-MM
// Trae de la API de Fudo las ventas cerradas y los gastos del mes (por categoría › subcategoría)
// para el Cierre de mes de Administración. Las claves viven como secretos del proyecto en Cloudflare
// (FUDO_API_KEY, FUDO_API_SECRET): nunca llegan al navegador.
// Acceso: header Authorization con la sesión de Google (Supabase); tiene que tener rol administracion en la tabla accesos.

export const SUPABASE_URL = "https://mohfvdagkqpkeutcbauu.supabase.co";
export const SUPABASE_ANON = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1vaGZ2ZGFna3Fwa2V1dGNiYXV1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODk4NTU5NzMsImV4cCI6MjEwNTQzMTk3M30.KKfVxaBjPfvg7XVfqZlIQW0coXj_kWyKxfUomlN7VWg";
const API = "https://api.fu.do/v1alpha1";
const PAGE = 500;

export function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store" },
  });
}

// rol de quien llama, según la base (null = sin acceso)
export async function rolDe(request) {
  const auth = request.headers.get("Authorization") || "";
  if (!/^Bearer .+/.test(auth)) return null;
  const r = await fetch(SUPABASE_URL + "/rest/v1/rpc/mi_acceso", {
    method: "POST",
    headers: { apikey: SUPABASE_ANON, Authorization: auth, "Content-Type": "application/json" },
    body: "{}",
  });
  return r.ok ? r.json() : null;
}

export async function token(env) {
  const r = await fetch("https://auth.fu.do/api", {
    method: "POST",
    headers: { Accept: "application/json", "Content-Type": "application/json" },
    body: JSON.stringify({ apiKey: env.FUDO_API_KEY, apiSecret: env.FUDO_API_SECRET }),
  });
  if (!r.ok) throw new Error("Fudo no aceptó las claves (" + r.status + ")");
  const j = await r.json();
  if (!j.token) throw new Error("Fudo no devolvió token");
  return j.token;
}

// Pide todas las páginas de una colección (Fudo: page[size] máx. 500, termina cuando viene una página incompleta)
export async function todas(tk, ruta, params) {
  const out = { data: [], included: [] };
  for (let n = 1; n <= 200; n++) {
    const q = new URLSearchParams(params);
    q.set("page[size]", String(PAGE));
    q.set("page[number]", String(n));
    const r = await fetch(API + ruta + "?" + q.toString(), {
      headers: { Accept: "application/json", Authorization: "Bearer " + tk },
    });
    if (!r.ok) {
      let t = "";
      try { t = (await r.text()).slice(0, 300); } catch (e) {}
      throw new Error("Fudo " + ruta + ": " + r.status + (t ? " " + t : ""));
    }
    const j = await r.json();
    const d = Array.isArray(j.data) ? j.data : [];
    out.data.push(...d);
    if (Array.isArray(j.included)) out.included.push(...j.included);
    if (d.length < PAGE) return out;
  }
  throw new Error("Fudo " + ruta + ": demasiadas páginas");
}

function rangoMes(mes) {
  const [y, m] = mes.split("-").map(Number);
  const p2 = (n) => String(n).padStart(2, "0");
  const ultimo = new Date(Date.UTC(y, m, 0)).getUTCDate();
  const sig = new Date(Date.UTC(y, m, 1));
  return {
    // Montevideo = UTC−3: el mes local va de las 03:00 UTC del día 1 a las 03:00 UTC del día 1 siguiente
    desdeUTC: `${y}-${p2(m)}-01T03:00:00Z`,
    hastaUTC: `${sig.getUTCFullYear()}-${p2(sig.getUTCMonth() + 1)}-01T03:00:00Z`,
    desdeDia: `${y}-${p2(m)}-01`,
    hastaDia: `${y}-${p2(m)}-${p2(ultimo)}`,
  };
}

export async function onRequestGet({ request, env }) {
  if ((await rolDe(request)) !== "administracion") return json({ error: "No autorizado" }, 401);
  if (!env.FUDO_API_KEY || !env.FUDO_API_SECRET) return json({ error: "Faltan las claves de Fudo en Cloudflare" }, 500);

  const mes = new URL(request.url).searchParams.get("mes") || "";
  if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(mes)) return json({ error: "Mes inválido (YYYY-MM)" }, 400);
  const R = rangoMes(mes);

  try {
    const tk = await token(env);

    // Ventas cerradas del mes
    const ventas = await todas(tk, "/sales", {
      "filter[closedAt]": `and(gte.${R.desdeUTC},lt.${R.hastaUTC})`,
      "filter[saleState]": "in.(CLOSED)",
    });
    let ventasTotal = 0;
    ventas.data.forEach((s) => { ventasTotal += Number((s.attributes || {}).total) || 0; });

    // Categorías de gastos (para armar categoría › subcategoría con la categoría padre)
    const cats = await todas(tk, "/expense-categories", { "fields[expenseCategory]": "name,parentCategory" });
    const catPorId = {};
    cats.data.forEach((c) => {
      const padre = (((c.relationships || {}).parentCategory || {}).data || {}).id || null;
      // en Fudo las categorías van numeradas ("1) Mercadería", "1.2) Insumos"): se saca el número
      const nombre = ((c.attributes || {}).name || "").trim().replace(/^\d+(?:[.\-]\d+)*\s*[).\-]\s*/, "");
      catPorId[c.id] = { nombre, padre };
    });

    // Gastos del mes (por fecha del gasto), sin los anulados
    const gastos = await todas(tk, "/expenses", {
      "filter[date]": `and(gte.${R.desdeDia},lte.${R.hastaDia})`,
      // sin fields Fudo devuelve solo id y tipo
      "fields[expense]": "amount,canceled,date,expenseCategory",
    });
    const suma = {};
    let anulados = 0;
    gastos.data.forEach((g) => {
      const a = g.attributes || {};
      if (a.canceled) { anulados++; return; }
      const cid = (((g.relationships || {}).expenseCategory || {}).data || {}).id;
      const c = cid ? catPorId[cid] : null;
      let categoria = "Sin categoría", concepto = "Sin categoría";
      if (c) {
        const p = c.padre ? catPorId[c.padre] : null;
        categoria = p ? p.nombre : c.nombre;
        concepto = c.nombre;
      }
      const k = categoria + "|" + concepto;
      suma[k] = (suma[k] || 0) + (Number(a.amount) || 0);
    });
    const porCategoria = Object.keys(suma).map((k) => {
      const [categoria, concepto] = k.split("|");
      return { categoria, concepto, monto: Math.round(suma[k] * 100) / 100 };
    });

    // ?debug=1 → muestra la forma de un gasto y una categoría tal como llegan de Fudo (sin claves)
    const debug = new URL(request.url).searchParams.get("debug") === "1";
    return json({
      ...(debug ? { debug: { gasto: gastos.data[0] || null, categoria: cats.data[0] || null, cantidad_categorias: cats.data.length } } : {}),
      mes,
      ventas: Math.round(ventasTotal * 100) / 100,
      cantidad_ventas: ventas.data.length,
      gastos: porCategoria,
      cantidad_gastos: gastos.data.length - anulados,
      gastos_anulados: anulados,
    });
  } catch (e) {
    return json({ error: e.message || String(e) }, 502);
  }
}

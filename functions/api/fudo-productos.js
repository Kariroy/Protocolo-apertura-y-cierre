// Cloudflare Pages Function → GET /api/fudo-productos
// Trae de la API de Fudo los productos activos (categoría, subcategoría, nombre, precio y costo)
// y los ingredientes (nombre, costo y unidad), para Costos PedidosYa de Administración. Mismas claves y mismo acceso que /api/fudo-cierre.
import { json, rolDe, token, todas } from "./fudo-cierre.js";

const num = (v) => (v == null || v === "" || !isFinite(Number(v)) ? null : Number(v));

export async function onRequestGet({ request, env }) {
  if ((await rolDe(request)) !== "administracion") return json({ error: "No autorizado" }, 401);
  if (!env.FUDO_API_KEY || !env.FUDO_API_SECRET) return json({ error: "Faltan las claves de Fudo en Cloudflare" }, 500);

  try {
    const tk = await token(env);
    const [cats, prods, ings] = await Promise.all([
      todas(tk, "/product-categories", { include: "products,parentCategory" }),
      // cost = costo cargado a mano; componentsCost = suma de los ingredientes de la receta
      todas(tk, "/products", { "fields[product]": "active,componentsCost,cost,name,price", include: "productCategory" }),
      // si fallan los ingredientes, los productos se muestran igual (la app avisa)
      todas(tk, "/ingredients", { include: "unit" }).catch(() => null),
    ]);

    const catPorId = {};
    [...cats.included, ...prods.included, ...cats.data].forEach((c) => {
      if (c.type !== "ProductCategory") return;
      const nombre = ((c.attributes || {}).name || "").trim();
      const padre = (((c.relationships || {}).parentCategory || {}).data || {}).id || null;
      const ya = catPorId[c.id] || {};
      catPorId[c.id] = { nombre: nombre || ya.nombre || "", padre: padre || ya.padre || null };
    });

    // la categoría no se puede pedir en fields: sale de la relación del producto o, si no viene, de los productos de cada categoría
    const catDeProd = {};
    cats.data.forEach((c) => {
      (((c.relationships || {}).products || {}).data || []).forEach((p) => { catDeProd[p.id] = c.id; });
    });

    const productos = prods.data
      .filter((p) => (p.attributes || {}).active === true)
      .map((p) => {
        const a = p.attributes || {};
        const cid = (((p.relationships || {}).productCategory || {}).data || {}).id || catDeProd[p.id];
        const c = cid ? catPorId[cid] : null;
        const padre = c && c.padre ? catPorId[c.padre] : null;
        // sin costo en ninguno de los dos = null (en la tabla queda vacío, no en cero)
        const costo = num(a.componentsCost) || num(a.cost) || null;
        return {
          id: Number(p.id),
          categoria: padre ? padre.nombre : c ? c.nombre : "Sin categoría",
          subcategoria: padre ? c.nombre : "",
          nombre: (a.name || "").trim(),
          precio: num(a.price),
          costo,
        };
      });

    const unidades = {};
    if (ings) ings.included.forEach((u) => { if (u.type === "Unit") unidades[u.id] = (u.attributes || {}).name; });
    const ingredientes = ings && ings.data.map((i) => {
      const a = i.attributes || {};
      const u = unidades[(((i.relationships || {}).unit || {}).data || {}).id];
      return { id: Number(i.id), nombre: (a.name || "").trim(), costo: num(a.cost), unidad: { kg: "kg", litre: "litro" }[u] || "unidad" };
    });

    // ?debug=1 → muestra un producto y una categoría tal como llegan de Fudo (sin claves)
    const debug = new URL(request.url).searchParams.get("debug") === "1";
    return json({ ...(debug ? { debug: { producto: prods.data[0] || null, categoria: cats.data[0] || null } } : {}), productos, ingredientes });
  } catch (e) {
    return json({ error: e.message || String(e) }, 502);
  }
}

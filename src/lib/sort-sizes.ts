const ORDER = ["XXS", "XS", "S", "CH", "M", "L", "G", "XL", "XXL", "XXXL"];

function rank(size?: string | null): number {
  const s = (size ?? "").trim().toUpperCase();
  const i = ORDER.indexOf(s);
  if (i >= 0) return i;
  const n = parseFloat(s);
  return Number.isNaN(n) ? 10_000 : 100 + n;
}

// El SKU numera las variantes en orden de inserción, así que van de la talla chica a la grande
export function sortBySize<T extends { size?: string | null }>(variants: T[]): T[] {
  return [...variants].sort((a, b) => rank(a.size) - rank(b.size));
}

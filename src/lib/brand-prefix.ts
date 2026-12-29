// VTG es de consignatarios vintage, ninguna marca puede tomarlo
const RESERVED = ["VTG"];

export function generatePrefix(name: string, taken: string[]): string {
  const used = new Set([...taken, ...RESERVED].map((p) => p.trim().toUpperCase()));
  const words = name
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toUpperCase()
    .split(/\s+/)
    .map((w) => w.replace(/[^A-Z0-9]/g, ""))
    .filter(Boolean);

  // Varias palabras: iniciales. Una sola: primeras 2 letras.
  const base = words.length > 1
    ? words.map((w) => w[0]).join("").slice(0, 4)
    : (words[0] ?? "M").slice(0, 2);

  // Si está ocupado, la última letra avanza por las siguientes de la última palabra
  const rest = (words.at(-1) ?? "").slice(words.length > 1 ? 1 : 2);
  const candidates = [base, ...[...rest].map((letter) => base.slice(0, -1) + letter)];

  const free = candidates.find((c) => !used.has(c));
  if (free) return free;

  let n = 2;
  while (used.has(`${base}${n}`)) n++;
  return `${base}${n}`;
}

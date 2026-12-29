// Aplana los errores de react-hook-form a mensajes legibles, incluyendo campos ocultos
export function describeErrors(node: unknown, path: string[] = []): string[] {
  if (!node || typeof node !== "object") return [];
  const { message } = node as { message?: unknown };
  if (typeof message === "string") {
    const [, index, ...field] = path;
    return [`Producto ${Number(index) + 1} (${field.join(" ")}): ${message}`];
  }
  return Object.entries(node)
    .filter(([key]) => key !== "ref")
    .flatMap(([key, child]) => describeErrors(child, [...path, key]));
}

// Supabase image transformations (/render/image/) require the Pro plan, so on the
// free plan this returns the original URL. Swap the body back in if the plan is upgraded.
export function storageImg(
  url: string | null | undefined,
  _width: number,
  _quality = 60,
): string | null {
  return url ?? null;
}

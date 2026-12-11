/**
 * Converts a Supabase Storage public URL to an image-transformation URL.
 * Supabase serves a resized/compressed version instead of the full original,
 * drastically reducing bandwidth.
 *
 * /storage/v1/object/public/... → /storage/v1/render/image/public/...?width=W&quality=Q
 */
export function storageImg(
  url: string | null | undefined,
  width: number,
  quality = 60,
): string | null {
  if (!url) return null;
  // Already a transform URL — just return as-is
  if (url.includes("/render/image/")) return url;
  // Only transform Supabase storage URLs
  if (!url.includes("/storage/v1/object/public/")) return url;
  return url
    .replace("/storage/v1/object/public/", "/storage/v1/render/image/public/")
    + `?width=${width}&quality=${quality}`;
}

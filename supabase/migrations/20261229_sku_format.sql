-- Nuevo formato de SKU: PREFIJO-PP (sin variantes) o PREFIJO-PPVV. Los SKUs existentes no se tocan.
BEGIN;

ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS sku_number      int,
  ADD COLUMN IF NOT EXISTS sku_variant_seq int NOT NULL DEFAULT 0;

-- sku_sequences pasa a contar productos por prefijo; vintage comparte un solo contador
INSERT INTO public.sku_sequences (prefix, last_val)
SELECT 'VTG', COALESCE(MAX(substring(sku FROM '^VTG-[^0-9-]*-?([0-9]+)')::int), 0)
FROM public.product_variants
WHERE sku LIKE 'VTG%'
ON CONFLICT (prefix) DO UPDATE SET last_val = GREATEST(sku_sequences.last_val, EXCLUDED.last_val);

CREATE OR REPLACE FUNCTION public.generate_sku()
  RETURNS trigger
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = public
AS $function$
declare
  v_prefix  text;
  v_number  int;
  v_variant int;
  v_base    text;
begin
  SELECT UPPER(sku_prefix), sku_number INTO v_prefix, v_number
  FROM public.products WHERE id = new.product_id FOR UPDATE;

  IF v_prefix IS NULL OR v_prefix = '' THEN
    RAISE EXCEPTION 'El producto no tiene sku_prefix definido';
  END IF;

  IF v_prefix LIKE 'VTG%' THEN
    v_prefix := 'VTG';
  END IF;

  IF v_number IS NULL THEN
    INSERT INTO public.sku_sequences (prefix, last_val)
      VALUES (v_prefix, 1)
    ON CONFLICT (prefix) DO UPDATE SET last_val = sku_sequences.last_val + 1
    RETURNING last_val INTO v_number;
  END IF;

  UPDATE public.products
    SET sku_number = v_number, sku_variant_seq = sku_variant_seq + 1
    WHERE id = new.product_id
    RETURNING sku_variant_seq INTO v_variant;

  v_base := v_prefix || '-' || LPAD(v_number::text, GREATEST(2, LENGTH(v_number::text)), '0');

  IF v_variant = 1
     AND COALESCE(new.size, '') IN ('', 'Único')
     AND COALESCE(new.color, '') = '' THEN
    new.sku := v_base;
  ELSE
    new.sku := v_base || LPAD(v_variant::text, GREATEST(2, LENGTH(v_variant::text)), '0');
  END IF;

  RETURN new;
end;
$function$;

COMMIT;

-- Tabla de secuencias por prefix (un contador atómico por marca)
CREATE TABLE IF NOT EXISTS public.sku_sequences (
  prefix   text PRIMARY KEY,
  last_val int  NOT NULL DEFAULT 0
);

-- Sembrar con el máximo actual para no reiniciar desde 1
INSERT INTO public.sku_sequences (prefix, last_val)
SELECT
  p.sku_prefix,
  COALESCE(
    MAX((regexp_match(pv.sku, '^' || p.sku_prefix || '(\d+)'))[1]::int),
    0
  )
FROM public.product_variants pv
JOIN public.products p ON p.id = pv.product_id
WHERE p.sku_prefix IS NOT NULL AND p.sku_prefix != ''
GROUP BY p.sku_prefix
ON CONFLICT (prefix) DO UPDATE SET last_val = EXCLUDED.last_val;

-- Trigger corregido
CREATE OR REPLACE FUNCTION public.generate_sku()
  RETURNS trigger
  LANGUAGE plpgsql
AS $function$
declare
  v_prefix   text;
  v_seq      int;
  v_size     text;
  v_candidate text;
  v_attempts  int := 0;
begin
  SELECT p.sku_prefix INTO v_prefix
  FROM public.products p WHERE p.id = new.product_id;

  IF v_prefix IS NULL OR v_prefix = '' THEN
    RAISE EXCEPTION 'El producto no tiene sku_prefix definido';
  END IF;

  -- Incremento atómico: cada invocación del trigger obtiene un número distinto
  -- incluso dentro de la misma transacción (batch insert)
  INSERT INTO public.sku_sequences (prefix, last_val)
    VALUES (v_prefix, 1)
  ON CONFLICT (prefix) DO UPDATE
    SET last_val = sku_sequences.last_val + 1
  RETURNING last_val INTO v_seq;

  v_size := CASE WHEN new.size IS NOT NULL THEN '-' || new.size ELSE '' END;

  -- Safety loop por si el contador quedó desfasado con datos históricos
  LOOP
    v_candidate := UPPER(v_prefix) || LPAD(v_seq::text, 2, '0') || v_size;
    EXIT WHEN NOT EXISTS (
      SELECT 1 FROM public.product_variants WHERE sku = v_candidate
    );
    v_seq      := v_seq + 1;
    v_attempts := v_attempts + 1;
    -- Actualizar la secuencia para que próximos inserts no repitan este número
    UPDATE public.sku_sequences SET last_val = v_seq WHERE prefix = v_prefix;
    IF v_attempts > 200 THEN
      RAISE EXCEPTION 'No se pudo generar SKU único para prefix %', v_prefix;
    END IF;
  END LOOP;

  new.sku := v_candidate;
  RETURN new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.generate_sku()
  RETURNS trigger
  LANGUAGE plpgsql
AS $function$
declare
  prefix    text;
  seq       int;
  size_part text;
  candidate text;
  attempts  int := 0;
begin
  select p.sku_prefix into prefix
  from public.products p where p.id = new.product_id;

  -- MAX del número en los SKUs existentes del mismo prefix
  -- (COUNT causaba duplicados en inserts batch porque todos leían el mismo valor)
  select coalesce(
    max((regexp_match(pv.sku, '^' || prefix || '(\d+)'))[1]::int),
    0
  ) + 1 into seq
  from public.product_variants pv
  where pv.sku ~ ('^' || prefix || '\d+');

  size_part := case when new.size is not null then '-' || new.size else '' end;

  -- Loop hasta encontrar un SKU que no exista
  loop
    candidate := upper(prefix) || lpad(seq::text, 2, '0') || size_part;
    exit when not exists (
      select 1 from public.product_variants where sku = candidate
    );
    seq      := seq + 1;
    attempts := attempts + 1;
    if attempts > 200 then
      raise exception 'No se pudo generar SKU único para prefix %', prefix;
    end if;
  end loop;

  new.sku := candidate;
  return new;
end;
$function$;

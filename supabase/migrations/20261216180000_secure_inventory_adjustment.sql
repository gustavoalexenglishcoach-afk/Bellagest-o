create or replace function public.adjust_inventory(
  p_product_id uuid, p_movement_type text, p_quantity numeric, p_notes text default null
) returns numeric language plpgsql security invoker set search_path = public as $$
declare v_new_quantity numeric;
begin
  if auth.uid() is null then raise exception 'Autenticação necessária'; end if;
  if p_movement_type not in ('in','out','adjustment') then raise exception 'Tipo de movimentação inválido'; end if;
  if p_quantity is null or p_quantity <= 0 then raise exception 'Informe uma quantidade maior que zero'; end if;
  update public.inventory_products
  set quantity = case when p_movement_type='in' then quantity+p_quantity when p_movement_type='out' then quantity-p_quantity else p_quantity end
  where id=p_product_id and user_id=auth.uid()
  returning quantity into v_new_quantity;
  if not found then raise exception 'Produto não encontrado ou sem permissão'; end if;
  insert into public.inventory_movements(user_id,product_id,movement_type,quantity,notes)
  values(auth.uid(),p_product_id,p_movement_type,p_quantity,nullif(trim(coalesce(p_notes,'')),''));
  return v_new_quantity;
end; $$;
revoke all on function public.adjust_inventory(uuid,text,numeric,text) from public, anon;
grant execute on function public.adjust_inventory(uuid,text,numeric,text) to authenticated;

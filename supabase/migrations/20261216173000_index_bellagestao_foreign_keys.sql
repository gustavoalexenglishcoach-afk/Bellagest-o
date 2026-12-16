create index if not exists appointments_client_id_idx on public.appointments(client_id);
create index if not exists appointments_service_id_idx on public.appointments(service_id);
create index if not exists financial_entries_appointment_id_idx on public.financial_entries(appointment_id);
create index if not exists inventory_movements_product_id_idx on public.inventory_movements(product_id);

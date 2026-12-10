-- La copia en la nube de la partida y los logros: una fila por jugador.
--
-- La partida va como texto, tal como la escribe el juego en su guardado, y los logros como JSON.
-- Una tabla nueva no se expone sola: acá se declara qué puede hacer cada rol, y las reglas por
-- fila dejan a cada jugador leer y escribir sólo la suya. Los topes de tamaño, en bytes, impiden
-- usar la fila como depósito de otra cosa.

create table public.guardado_en_la_nube (
  jugador_id uuid primary key references auth.users (id) on delete cascade,
  partida text,
  logros jsonb not null default '{}'::jsonb,
  actualizada timestamptz not null default now(),
  constraint partida_acotada check (partida is null or octet_length(partida) <= 65536),
  constraint logros_acotados check (octet_length(logros::text) <= 16384)
);

alter table public.guardado_en_la_nube enable row level security;

-- Sin sesión no se ve nada. Con sesión, sólo lo que las reglas de abajo dejan. Borrar la partida
-- es poner `partida` en nulo, y la fila se va con la cuenta.
revoke all on table public.guardado_en_la_nube from anon, authenticated;
grant select, insert, update on table public.guardado_en_la_nube to authenticated;

create policy "leer la fila propia"
  on public.guardado_en_la_nube
  for select
  to authenticated
  using ((select auth.uid()) = jugador_id);

create policy "crear la fila propia"
  on public.guardado_en_la_nube
  for insert
  to authenticated
  with check ((select auth.uid()) = jugador_id);

create policy "cambiar la fila propia"
  on public.guardado_en_la_nube
  for update
  to authenticated
  using ((select auth.uid()) = jugador_id)
  with check ((select auth.uid()) = jugador_id);

-- Borra la cuenta de quien la llama: el email, y con él la fila.
create function public.borrar_mi_cuenta()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from auth.users where id = (select auth.uid());
$$;

revoke all on function public.borrar_mi_cuenta() from public, anon;
grant execute on function public.borrar_mi_cuenta() to authenticated;

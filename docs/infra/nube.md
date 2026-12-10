# La nube: cuenta y guardado

La web puede guardar la partida y los logros en un proyecto de Supabase. La cuenta es opcional
y el contrato vive en [`specs/cloud-save/`](../../specs/cloud-save/cloud-save.md). El juego le
habla por HTTP, sin backend propio.

## Qué hay en el proyecto

- **Una tabla**, `guardado_en_la_nube`, con una fila por jugador: la partida (texto), los logros
  (JSON) y la fecha de la última escritura. La crea la migración de `supabase/migrations/`.
- **Un tope de tamaño por fila**: 64 KiB para la partida y 16 KiB para los logros.
- **Reglas por fila**: cada jugador lee y escribe sólo la suya. Una tabla nueva no se expone sola
  (la Data API tiene apagada la exposición automática), así que la migración declara los permisos.
- **Una función**, `borrar_mi_cuenta`, que borra la cuenta de quien la llama. La fila se va con ella.
- **Ingreso por email con código de un solo uso.** El proyecto manda códigos de **ocho dígitos** y
  los vence a la hora. El servicio de correo incluido tiene un límite bajo de envíos por hora.
  No se monta otro: la pantalla de cuenta deja pedir el código otra vez.

## Qué viaja en el juego

La URL del proyecto y la **clave pública** están en `ConfiguracionDeLaNube`. La clave pública
puede viajar: lo que protege los datos son las reglas por fila. **La clave `service_role` no entra
nunca al repo ni al export**, y un test lo vigila.

## Cómo se aplica la migración

Desde el panel de SQL del proyecto, o con la CLI de Supabase contra el proyecto vinculado:

```bash
supabase db push
```

## Cómo se prueba contra el proyecto real

El aislamiento entre jugadores no se puede probar sin el proyecto. Con dos cuentas (A y B) con
sesión iniciada, cada una con su `access_token`:

1. A escribe su fila y B escribe la suya.
2. A pide la fila de B (`GET /rest/v1/guardado_en_la_nube?jugador_id=eq.<id de B>`): contesta una
   lista vacía.
3. A intenta escribir la fila de B (`POST` con el `jugador_id` de B): la base lo rechaza.
4. B conserva su fila.

El resultado va escrito en el PR.

## Lo que el navegador exige

La build web se sirve con `Cross-Origin-Embedder-Policy: require-corp`. Un pedido a otro origen
pasa si la respuesta trae los encabezados CORS, y Supabase los trae. Se verifica en Chrome y en
Firefox: iniciar sesión y una subida tienen que terminar bien.

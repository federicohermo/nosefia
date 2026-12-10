## Dónde está la nube y con qué clave se le habla. La clave es la pública del proyecto: viaja en
## el juego a propósito, y lo que protege los datos son las reglas por fila de la base. Una clave
## con poder de administrador no va nunca acá.
class_name ConfiguracionDeLaNube
extends RefCounted

const URL_DEL_PROYECTO := "https://oicizghbppyxbscyfomt.supabase.co"
const CLAVE_PUBLICA := "sb_publishable_1jCJoOA78MdRZf_b9d1tsQ_DClTZOLm"

## La tabla con una fila por jugador, y la función que borra la cuenta de quien la llama.
const TABLA := "guardado_en_la_nube"
const FUNCION_DE_BORRADO := "borrar_mi_cuenta"

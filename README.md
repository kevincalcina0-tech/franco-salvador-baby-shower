# Invitación web — Baby Shower de Franco Salvador

Sitio estático de dos pantallas, con estética azul/celeste inspirada en el concepto de bebé ejecutivo. La imagen `assets/images/franco-jefe.webp` es un recorte de la imagen que compartiste. No hay galería.

## Qué incluye

- Portada con botón **¡Sí, allí estaré!**.
- Al pulsar el botón se abre la invitación y se intenta reproducir `assets/musica.mp3`.
- Formulario para registrar el nombre y la asistencia.
- Información del evento con fecha, hora y dirección pendientes de validar.
- Lista interactiva de 54 regalos, con selección mediante una X.
- Supabase para compartir reservas entre todos los invitados, evitar regalos duplicados y actualizar la lista en tiempo real.
- En modo sin configurar, la página funciona como demostración local y avisa que las reservas no se comparten.

## 1. Crear el proyecto en Supabase

1. Entra en <https://supabase.com/> y crea una cuenta o inicia sesión.
2. Crea un proyecto nuevo, por ejemplo `franco-baby-shower`.
3. Guarda la contraseña de la base de datos en un gestor seguro. No la pongas en archivos de la web.
4. Abre **SQL Editor** → **New query**.
5. Copia todo el contenido de `supabase/schema.sql`, pégalo en el editor y pulsa **Run**.
6. En **Project Settings** → **API Keys** (o el diálogo **Connect**, según la vista), copia el **Project URL** y la **Publishable key** (`sb_publishable_...`).
7. Abre `assets/js/config.js` y pega esos dos valores:

```js
window.FRANCO_SUPABASE_CONFIG = {
  url: "https://TU-PROYECTO.supabase.co",
  publishableKey: "sb_publishable_TU_CLAVE_PUBLICA"
};
```

La publishable key está diseñada para aparecer en el navegador, siempre con las políticas RLS de este proyecto. **Nunca** pongas una `Secret key` (`sb_secret_...`) ni una clave antigua `service_role` en `config.js` o en GitHub.

## 2. Probar localmente

Abre `index.html` en un navegador. Para que la conexión con Supabase funcione correctamente desde el equipo, es preferible levantar un servidor local simple:

- En Windows PowerShell: `py -m http.server 8000` (o `python -m http.server 8000`)
- Luego abre <http://localhost:8000>.

Si la configuración de Supabase todavía está vacía, verás el modo de demostración. Las marcas hechas en ese modo no se comparten con otros dispositivos.

## 3. Publicar gratis con GitHub Pages

1. Crea o inicia sesión en <https://github.com/>.
2. Crea un repositorio público llamado `franco-salvador-baby-shower`.
3. Sube **el contenido** de esta carpeta al nivel principal del repositorio: `index.html`, `.nojekyll`, `assets/`, `supabase/` y `README.md`.
4. Abre el repositorio → **Settings** → **Pages**.
5. En **Build and deployment**, selecciona **Deploy from a branch**.
6. Selecciona la rama `main` y la carpeta `/(root)`, luego pulsa **Save**.
7. GitHub mostrará la dirección pública del sitio, normalmente `https://TU-USUARIO.github.io/franco-salvador-baby-shower/`.

El despliegue puede tardar unos minutos. Después de cada modificación, sube los archivos actualizados al mismo repositorio.

## 4. Agregar tu música

Cuando elijas la canción, nómbrala `musica.mp3` y colócala dentro de `assets/`. El botón de música ya está preparado para esa ruta. Los navegadores no permiten forzar la reproducción con sonido antes de una interacción del usuario; por eso el audio se inicia al pulsar **¡Sí, allí estaré!**.

## 5. Revisar y administrar los registros

Para revisar los datos del evento, entra en Supabase > **Table Editor**:

- `guest_confirmations`: invitados y confirmaciones.
- `gift_reservation_details`: relación privada entre invitados y regalos.
- `gift_reservations`: artículos reservados; incluye `guest_name` para identificar al invitado desde el panel de Supabase.
- `gift_catalog`: catálogo de regalos.

La disponibilidad se determina por la existencia de una fila en `gift_reservations`. Para liberar un regalo reservado por error, elimina la fila correspondiente de esa tabla; la fila de detalle se elimina automáticamente por la relación `ON DELETE CASCADE`.

No elimines directamente un invitado que tenga reservas sin liberar antes sus artículos. La gestión administrativa se realiza desde el Dashboard de Supabase, no desde la web pública.

## 6. Datos pendientes antes de compartir

- Confirmar la fecha: fecha del evento: **7 de diciembre de 2026**, a las **6:30 p. m.**
- Ubicación: Local 3 de Diciembre, distrito Coronel Gregorio Albarracín Lanchipa, Tacna. Coordenadas: 18°01'58.9"S 70°14'59.1"W.
- Confirmar los nombres de los padres, si se mostrarán.
- Agregar el MP3 elegido.

## Seguridad de la base de datos

El SQL habilita RLS. Los visitantes pueden leer el catálogo y los identificadores de regalos ya reservados, pero no pueden consultar nombres de invitados ni los detalles privados de reservas. La asistencia y las reservas se registran mediante funciones SQL controladas. La publicación `supabase_realtime` se configura para que los artículos reservados se actualicen en las páginas abiertas. La clave pública no sustituye a RLS: conserva las políticas y no publiques nunca claves secretas.


## Catálogo actualizado

La lista de regalos se basa en los 41 renglones de la sección «Detalles» del presupuesto compartido. Las unidades repetidas de pañales Huggies Dermacare (dos talla P y cuatro talla M) se muestran como unidades independientes.

Para añadir los 13 artículos nuevos a una base ya distribuida, ejecuta `supabase/add_more_gifts.sql`. Es una migración aditiva: no borra ni modifica las reservas ni las confirmaciones existentes. El archivo histórico `supabase/update_gift_catalog.sql` reinicia las reservas y no debe ejecutarse para ampliar el catálogo.


## Mostrar el nombre del invitado junto a cada reserva

En una base existente, ejecuta una sola vez `supabase/add_guest_name_to_reservations.sql`. Esto agrega `guest_name` a `gift_reservations`, copia los nombres de las reservas actuales y actualiza la función para las nuevas selecciones. El nombre queda visible en el Table Editor de Supabase, mientras que los permisos de la web pública siguen limitados a `gift_id`.

Para eliminar una reserva de prueba, elimina la fila correspondiente en `gift_reservations`; el detalle relacionado se elimina automáticamente. Esto libera el regalo, pero conserva la confirmación de asistencia del invitado.


## Catálogo ampliado sin perder reservas

El catálogo ahora contiene 54 artículos numerados del 01 al 54. El número aparece en cada tarjeta de regalo para que invitados y administradores puedan identificarlo. Para actualizar una base ya utilizada, ejecuta `supabase/add_more_gifts.sql`. El script agrega los 13 artículos incorporados desde la lista inicial, actualiza el límite técnico de la función de reservas y conserva todas las filas existentes en `gift_reservations`, `gift_reservation_details` y `guest_confirmations`.

El último artículo añadido es el n.º 54: Canguro para bebé. En Supabase, la columna `sort_order` corresponde al número visible en la invitación.

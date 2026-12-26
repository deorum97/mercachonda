# Mercachonda

Aplicación móvil para hacer la lista de la compra: apuntas lo que quieres, por
teclado o por voz, y lo vas tachando según lo coges.

## Descargar

**[⬇ Descargar la última versión](https://github.com/deorum97/mercachonda/releases/latest/download/mercachonda.apk)**
· [ver qué trae](https://github.com/deorum97/mercachonda/releases/latest)

Abre el enlace en un móvil Android, descarga `mercachonda.apk` y ábrelo. Android pedirá
permiso para instalar aplicaciones desde el navegador. Las versiones nuevas se instalan
encima, sin perder las listas, y desde la 1.4.0 la propia app avisa cuando hay una,
la descarga y abre el instalador.
Descárgala solo desde aquí.

### Todas las versiones

| Versión | Qué trajo |
|---|---|
| [1.7.1](https://github.com/deorum97/mercachonda/releases/tag/v1.7.1) | El nombre solo se pregunta la primera vez que se comparte |
| [1.7.0](https://github.com/deorum97/mercachonda/releases/tag/v1.7.0) | Invitar con un enlace que abre la app en la lista |
| [1.6.0](https://github.com/deorum97/mercachonda/releases/tag/v1.6.0) | Un color por grupo, modo oscuro, pantalla de perfil e icono propio |
| [1.5.0](https://github.com/deorum97/mercachonda/releases/tag/v1.5.0) | Compartir listas con un código de invitación |
| [1.4.0](https://github.com/deorum97/mercachonda/releases/tag/v1.4.0) | La app descarga las versiones nuevas y abre el instalador |
| [1.3.0](https://github.com/deorum97/mercachonda/releases/tag/v1.3.0) | Novedades en el menú del perfil y tras actualizar; el aviso de versión nueva es más fiable |
| [1.2.0](https://github.com/deorum97/mercachonda/releases/tag/v1.2.0) | Precios de los productos, total de la lista y de lo cogido |
| [1.1.0](https://github.com/deorum97/mercachonda/releases/tag/v1.1.0) | Aviso de versión nueva con sus novedades al abrir la app, y búsqueda de actualizaciones desde el menú de la cuenta |
| [1.0.0 (4)](https://github.com/deorum97/mercachonda/releases/tag/apk-4) | Entrar con correo y contraseña o con Google, recuperar la contraseña y cerrar sesión. Primera que guarda listas |
| [1.0.0 (1)](https://github.com/deorum97/mercachonda/releases/tag/apk-1) | Listas, grupos, cantidades y tachar; añadir productos por voz. Sin conectar a Firebase: solo muestra un aviso |

Para volver a una versión anterior hay que desinstalar antes la actual. Las listas no se
pierden, porque están en la cuenta.

## Qué se quiere

- Varias listas ("Mercadona", "Casa"...), con productos que se marcan y desmarcan.
- Añadir productos **escribiendo** o **hablando**: "dos leches, un kilo de tomates y pan".
- Indicar cuánto se quiere de cada cosa: unidades, paquetes, kilos, litros...
- Organizar los productos en grupos con el nombre que se elija ("Frutería", "Limpieza").
- Poner **precios** y ver el total de la compra.
- **Compartir** listas y ver los cambios de los demás al momento.
- Que funcione **sin cobertura**, algo habitual dentro de un supermercado.
- Entrar con correo y contraseña o con Google.

Primero para Android; iPhone, más adelante.

## Estado

| Fase | Contenido | Estado |
|---|---|---|
| 1. App básica | Listas, grupos, productos por teclado, cantidades y tachar | Hecha |
| 2. Voz | Dictado en español, interpretación y confirmación antes de añadir | Hecha, falta probarla en un móvil |
| 3. Login | Correo y contraseña o Google, recuperar la contraseña y cerrar sesión | Hecha, falta probar Google en un móvil |
| 4. Compartir | Invitaciones, miembros y cambios en tiempo real | Hecha, falta probarla con dos móviles |
| 5. Publicación | Icono, firma, borrado de cuenta (lo exige Google Play), quitar la actualización desde GitHub (no la permite), pruebas y Google Play | Pendiente |

Las listas están ligadas a la cuenta: se recuperan al entrar desde otro móvil o tras
reinstalar la app. Solo hace falta internet para entrar la primera vez.

### Cómo se usa

- **Tocar** un producto lo tacha y lo baja a "Cogido"; tocarlo otra vez lo devuelve.
- **Mantener pulsado**, o tocar la cantidad, abre la edición: nombre, cantidad, unidad, precio y grupo.
- **Deslizar** a la izquierda lo borra, con opción de deshacer.
- El **micrófono** escucha, enseña lo entendido para corregirlo y solo entonces lo añade.
  Entiende frases como "medio kilo de fresas", "una docena de huevos" o "cuarto y mitad
  de jamón", y separa los productos aunque se digan seguidos.
- Repetir un producto pendiente suma la cantidad en vez de duplicarlo.
- La app recuerda la unidad, el grupo y el precio de cada producto y los propone la próxima vez.
- **Compartir**: quien creó la lista genera un código, que caduca a los 7 días, y envía
  el enlace. Al tocarlo se abre la app en esa lista, o una página para descargarla; también se
  puede escribir el código en "Unirme a una lista". Todos pueden cambiar la lista;
  solo quien la creó puede invitar, quitar a alguien o borrarla.
- En el **perfil** se cambia el nombre que ven los demás y el modo claro u oscuro, y están la
  versión, las novedades y las actualizaciones.
- Los grupos se ordenan arrastrando, por ejemplo según se recorre la tienda.

## Cómo se plantea

- **Flutter**: un solo código que servirá después para iPhone.
- **Firebase** (plan gratuito Spark): Authentication para los usuarios y Firestore
  para los datos, que ya resuelve el tiempo real y el uso sin cobertura.
- **Voz**: el reconocimiento del propio móvil (`speech_to_text`), sin coste. Según el
  móvil puede necesitar internet. La frase la interpreta la propia app.
- **Sin Rust por ahora**: su sitio natural sería el servidor, y ese papel lo hace
  Firebase. Se puede retomar si se pasa a un servidor propio.

### Preparado para cambiar a un servidor propio

Las pantallas solo conocen las interfaces `Repositorio` y `Sesion`; no saben que detrás
está Firebase. Para cambiar de servidor se escriben otras implementaciones. Además, los
identificadores los genera la app y los datos llevan fechas, para poder
exportarlos. Quedarían por hacer la sincronización sin cobertura y la migración de
las cuentas.

```
lib/
  modelo/      Listas, grupos, artículos, unidades
  logica/      Agrupar, comparar nombres, cantidades, interpretar frases (sin Flutter ni Firebase)
  datos/       Repositorio y Sesion (interfaces) y su implementación con Firebase
  enlaces/     Enlaces de invitación que abren la app
  voz/         Dictado (interfaz) y su implementación con el móvil
  version/     Avisos de versión nueva, a partir de las Releases de GitHub
  pantallas/   Interfaz
docs/          Página de los enlaces de invitación (GitHub Pages)
imagenes/      Icono de la app
fuentes/       Letra Fredoka (licencia OFL)
novedades.json Qué trae cada versión
test/          Tests de lógica, datos y pantallas
test_reglas/   Tests de las reglas de seguridad de Firestore
firestore.rules
```

### Datos

```
usuarios/{usuario}/productos/{producto}   nombre, unidad, grupo y precioCentimos habituales
listas/{lista}                            nombre, duenoId, miembros, nombres, grupos, invitacion, entradas, creado, modificado
invitaciones/{codigo}                     listaId, creadoPor, caduca
listas/{lista}/articulos/{articulo}       nombre, cantidad, unidad, grupoId, precioCentimos, cogido, anadidoPor, creado, modificado
```

El precio es por kilo aunque la cantidad esté en gramos, y por litro si está en mililitros.

`firestore.rules` garantiza que solo los miembros ven y cambian una lista, y que
solo quien la creó puede borrarla. Para entrar hay que escribir en `entradas` el código
vigente, que está en `invitacion` y solo leen los miembros; `invitaciones` únicamente
sirve para encontrar la lista a partir del código. Cada lista admite 20 personas.

## Desarrollo

Hace falta [Flutter](https://docs.flutter.dev/get-started/install) 3.50 o
posterior y Android Studio. Para el emulador de Firebase, también Node.js 22 y Java 25.

```sh
flutter pub get
flutter analyze
flutter test

cd test_reglas && npm ci && npm test   # reglas de seguridad
```

### Probar sin tocar los datos reales

```sh
# Terminal 1, tras "npm ci" en test_reglas
test_reglas/node_modules/.bin/firebase emulators:start --project demo-mercachonda

# Terminal 2, con el emulador de Android abierto
flutter run --dart-define=EMULADOR=true
```

En un móvil real, conectado a la misma wifi, añade
`--dart-define=HOST_EMULADOR=<IP del ordenador>`. Este modo solo sirve en versiones
de desarrollo, porque la conexión no va cifrada.

### Firebase

El proyecto ya está configurado en `android/app/google-services.json`; ese archivo no es
secreto, porque los datos los protegen las reglas. Al cambiar `firestore.rules` hay que
publicarlas en la [consola](https://console.firebase.google.com/project/mercachonda-601d5/firestore/rules).

### Enlaces de invitación

Apuntan a `docs/unirse`, publicada con GitHub Pages (Settings → Pages → rama principal,
carpeta `/docs`). Su botón abre la app con `mercachonda://unirse/<código>`.

### Publicar una versión

1. Sube el número en `version:` de `pubspec.yaml`.
2. Añade la versión y sus novedades al principio de `novedades.json`. Es lo que enseña la
   app, y con lo que las versiones instaladas saben que hay otra.
3. Añade la versión a la tabla de arriba.

Al llegar a la rama principal, `.github/workflows/apk.yml` pasa los tests y publica el APK.
Si la versión ya estaba publicada, solo pasa los tests.

El APK se firma con `android/app/desarrollo.jks`, una clave fija **solo para pruebas** que
permite actualizar sin desinstalar. Es pública, así que no garantiza quién hizo un APK.
Para Google Play habrá que crear otra y no subirla nunca (fase 5).

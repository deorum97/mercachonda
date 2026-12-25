# Mercachonda

Aplicación móvil para hacer la lista de la compra: apuntas lo que quieres, por
teclado o por voz, y lo vas tachando según lo coges.

## Descargar

**[Última versión para Android](https://github.com/deorum97/mercachonda/releases/latest)**:
abre el enlace en el móvil, descarga `mercachonda.apk` y ábrelo. Android pedirá
permiso para instalar aplicaciones desde el navegador. El repositorio es privado, así
que hay que haber entrado en GitHub.

Las versiones nuevas se instalan encima, sin perder las listas.

## Qué se quiere

- Varias listas ("Mercadona", "Casa"...), con productos que se marcan y desmarcan.
- Añadir productos **escribiendo** o **hablando**: "dos leches, un kilo de tomates y pan".
- Indicar cuánto se quiere de cada cosa: unidades, paquetes, kilos, litros...
- Organizar los productos en grupos con el nombre que se elija ("Frutería", "Limpieza").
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
| 4. Compartir | Invitaciones, miembros y cambios en tiempo real | Pendiente |
| 5. Publicación | Icono, firma, borrado de cuenta (lo exige Google Play), pruebas y Google Play | Pendiente |

Las listas están ligadas a la cuenta: se recuperan al entrar desde otro móvil o tras
reinstalar la app. Solo hace falta internet para entrar la primera vez.

### Cómo se usa

- **Tocar** un producto lo tacha y lo baja a "Cogido"; tocarlo otra vez lo devuelve.
- **Mantener pulsado**, o tocar la cantidad, abre la edición: nombre, cantidad, unidad y grupo.
- **Deslizar** a la izquierda lo borra, con opción de deshacer.
- El **micrófono** escucha, enseña lo entendido para corregirlo y solo entonces lo añade.
  Entiende frases como "medio kilo de fresas", "una docena de huevos" o "cuarto y mitad
  de jamón", y separa los productos aunque se digan seguidos.
- Repetir un producto pendiente suma la cantidad en vez de duplicarlo.
- La app recuerda la unidad y el grupo de cada producto y los propone la próxima vez.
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
  voz/         Dictado (interfaz) y su implementación con el móvil
  pantallas/   Interfaz
test/          Tests de lógica, datos y pantallas
test_reglas/   Tests de las reglas de seguridad de Firestore
firestore.rules
```

### Datos

```
usuarios/{usuario}/productos/{producto}   nombre, unidad y grupo habituales
listas/{lista}                            nombre, duenoId, miembros, grupos, creado, modificado
listas/{lista}/articulos/{articulo}       nombre, cantidad, unidad, grupoId, cogido, anadidoPor, creado, modificado
```

`firestore.rules` garantiza que solo los miembros ven y cambian una lista, y que
solo quien la creó puede borrarla. Los miembros no se pueden modificar hasta la fase 4.

## Desarrollo

Hace falta [Flutter](https://docs.flutter.dev/get-started/install) 3.50 o
posterior y Android Studio. Para el emulador de Firebase, también Node.js 22 y Java 25.

```sh
flutter pub get
flutter analyze
flutter test

cd test_reglas && npm ci && npm test   # reglas de seguridad
```

### Probar sin proyecto de Firebase

```sh
# Terminal 1, tras "npm ci" en test_reglas
test_reglas/node_modules/.bin/firebase emulators:start --project demo-mercachonda

# Terminal 2, con el emulador de Android abierto
flutter run --dart-define=EMULADOR=true
```

En un móvil real, conectado a la misma wifi, añade
`--dart-define=HOST_EMULADOR=<IP del ordenador>`. Este modo solo sirve en versiones
de desarrollo, porque la conexión no va cifrada.

### Usar un proyecto de Firebase real

1. Crea un proyecto en la [consola de Firebase](https://console.firebase.google.com)
   con el plan **Spark**.
2. **Firestore Database** → crear base de datos en modo de producción. Elige una región
   cercana, como `europe-southwest1` (Madrid): **no se puede cambiar después**.
3. **Authentication** → método de acceso → activa **Correo electrónico/contraseña** y **Google**.
4. Añade una app de Android con el identificador `com.deorum97.mercachonda` y la huella
   SHA-1 de la firma, sin la que Google no deja entrar
   (`keytool -list -v -keystore android/app/desarrollo.jks -storepass android`). Descarga
   `google-services.json` y súbelo a `android/app/`. No es una contraseña: va dentro de
   cualquier app de Android, y lo que protege los datos son las reglas.
5. Publica las reglas: pega `firestore.rules` en Firestore → Reglas, o ejecuta
   `firebase login` y `firebase deploy --only firestore:rules --project <id>`.
   Sin este paso la app no puede leer ni guardar nada.
6. Al subir el archivo, GitHub genera un APK ya conectado a Firebase. Para hacerlo a mano:

   ```sh
   flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
   ```

### APK automático

Cada cambio en la rama principal pasa por `.github/workflows/apk.yml`: comprueba el
código, pasa los tests y publica el APK en Releases.

Se firma con `android/app/desarrollo.jks`, una clave fija **solo para pruebas** que permite
actualizar sin desinstalar. Para Google Play habrá que crear otra y no subirla nunca (fase 5).

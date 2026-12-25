# Mercachonda

Aplicación móvil para hacer la lista de la compra: apuntas lo que quieres, por
teclado o por voz, y lo vas tachando según lo coges.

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
| 2. Voz | Dictado en español, interpretación y confirmación antes de añadir | Pendiente |
| 3. Login | Correo y Google, sin perder las listas de la cuenta anónima | Pendiente |
| 4. Compartir | Invitaciones, miembros y cambios en tiempo real | Pendiente |
| 5. Publicación | Icono, firma, pruebas y Google Play | Pendiente |

Hasta que exista el login, cada móvil usa una cuenta anónima automática: **si se
desinstala la app o se borran sus datos, se pierde el acceso a las listas**.

### Cómo se usa

- **Tocar** un producto lo tacha y lo baja a "Cogido"; tocarlo otra vez lo devuelve.
- **Mantener pulsado**, o tocar la cantidad, abre la edición: nombre, cantidad, unidad y grupo.
- **Deslizar** a la izquierda lo borra, con opción de deshacer.
- Repetir un producto pendiente suma la cantidad en vez de duplicarlo.
- La app recuerda la unidad y el grupo de cada producto y los propone la próxima vez.
- Los grupos se ordenan arrastrando, por ejemplo según se recorre la tienda.

## Cómo se plantea

- **Flutter**: un solo código que servirá después para iPhone.
- **Firebase** (plan gratuito Spark): Authentication para los usuarios y Firestore
  para los datos, que ya resuelve el tiempo real y el uso sin cobertura.
- **Sin Rust por ahora**: su sitio natural sería el servidor, y ese papel lo hace
  Firebase. Se puede retomar si se pasa a un servidor propio.

### Preparado para cambiar a un servidor propio

Las pantallas solo conocen la interfaz `Repositorio`; no saben que detrás está
Firebase. Para cambiar de servidor se escribe otra implementación. Además, los
identificadores los genera la app y los datos llevan fechas, para poder
exportarlos. Quedarían por hacer la sincronización sin cobertura y la migración de
las cuentas.

```
lib/
  modelo/      Listas, grupos, artículos, unidades
  logica/      Agrupar, comparar nombres, cantidades (sin Flutter ni Firebase)
  datos/       Repositorio (interfaz) y su implementación con Firebase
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
3. **Authentication** → método de acceso → activa **Anónimo**.
4. Añade una app de Android con el identificador `com.deorum97.mercachonda`, descarga
   `google-services.json` y guárdalo en `android/app/`. Git lo ignora.
5. Publica las reglas: pega `firestore.rules` en Firestore → Reglas, o ejecuta
   `firebase login` y `firebase deploy --only firestore:rules --project <id>`.
   Sin este paso la app no puede leer ni guardar nada.
6. Con el móvil conectado, `flutter run`. Para generar el instalable:

   ```sh
   flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
   ```

   De momento se firma con la clave de desarrollo; la definitiva llegará en la fase 5.

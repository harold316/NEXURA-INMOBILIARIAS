# AGENTS.md

## Cursor Cloud specific instructions

NEXURA es una app **Flutter** (Dart) con Firebase (Auth, Firestore, Storage, FCM). En la nube solo se
ejecuta el target **web**; no hay emulador Android/iOS disponible.

### Toolchain
- El SDK de Flutter (canal `stable`, incluye Dart) está instalado en `~/flutter` y agregado al `PATH`
  vía `~/.bashrc`. El update script instala dependencias con `flutter pub get`.
- Comandos estándar de lint/test/build están en `README.md` (`flutter analyze`, `flutter test`).

### Ejecutar la app (web)
- Levantar en modo desarrollo: `flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080`
  (la primera compilación web tarda ~30 s). Chrome está disponible en el VM para pruebas manuales.
- `flutter run -d chrome` también sirve, pero `web-server` es más estable para pruebas headless/remotas.

### Gotcha importante: la app arranca SIN Firebase
- `lib/firebase_options.dart` contiene valores placeholder (`REPLACE_WITH_...`, `000000000000`).
  `lib/main.dart` detecta esto y pone `firebaseReady = false`, arrancando en **"modo UI"** sin backend.
- Esto es intencional: la app **corre sin secretos**. Auth/Firestore están deshabilitados, por lo que
  los feeds de propiedades aparecen **vacíos** ("No encontramos propiedades...") y las rutas protegidas
  (Favoritos, Perfil, Mensajes, Admin, Agente) **redirigen a Login**. Es el comportamiento esperado.
- Para datos reales hay que ejecutar `flutterfire configure` con un proyecto Firebase real (ver `README.md`),
  lo cual regenera `lib/firebase_options.dart`.

### Qué se puede probar sin Firebase
- Splash, Home (banner, buscador, categorías), resultados de búsqueda + filtros, navegación inferior,
  pantallas de Login/Registro, y el tema claro/oscuro. Todo esto renderiza y navega correctamente.

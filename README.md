# NEXURA — Plataforma Inmobiliaria

Aplicación móvil Android en Flutter para inmobiliarias, con Firebase, Riverpod, GoRouter y Material 3.

## Arquitectura

```
lib/
  core/          # Tema, router, constantes, errores, extensiones
  models/        # Entidades de dominio (User, Property, Message…)
  services/      # Firebase Auth, Firestore, Storage, FCM, Cache
  repositories/  # Capa de acceso a datos + reglas de negocio
  providers/     # Estado global (Riverpod)
  screens/       # Pantallas por feature
  widgets/       # UI reutilizable
  utils/         # Validadores y helpers (WhatsApp, Maps, share)
```

Se eligió **Riverpod** frente a Provider por mejor testabilidad, composición y escalabilidad en Clean Architecture.

## Roles

| Rol | Capacidades |
|-----|-------------|
| **Administrador** | CRUD completo, aprobar propiedades, cambiar estados, administrar usuarios, dashboard |
| **Agente** | Registrar/editar sus propiedades, fotos/video, responder consultas |
| **Usuario** | Registro, favoritos, contacto WhatsApp/teléfono/mensaje, navegación guest |

## Colecciones Firestore

- `users`
- `properties`
- `favorites`
- `messages`
- `notifications`
- `banners` (opcional, banners del home)

## Configuración Firebase (obligatorio)

1. Crea un proyecto en [Firebase Console](https://console.firebase.google.com/).
2. Activa **Authentication** (Email/Password), **Firestore**, **Storage** y **Cloud Messaging**.
3. Desde la raíz del proyecto:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Esto regenerará `lib/firebase_options.dart` y `android/app/google-services.json`.

4. Despliega reglas e índices:

```bash
firebase deploy --only firestore:rules,firestore:indexes,storage
```

5. Google Maps: crea una API Key en Google Cloud (Maps SDK for Android) y reemplázala en:

`android/app/src/main/AndroidManifest.xml` → `com.google.android.geo.API_KEY`

6. Ajusta WhatsApp/teléfono por defecto en `lib/core/constants/app_constants.dart`.

## Primer administrador

1. Registra un usuario desde la app.
2. En Firestore, edita el documento `users/{uid}` y cambia `role` a `admin`.
3. Cierra sesión y vuelve a entrar.

Para agentes: cambia `role` a `agent`.

## Ejecutar

```bash
flutter pub get
flutter run
```

## Funcionalidades incluidas

- Home: banner, buscador, categorías, recientes, destacadas, más vistas, FAB WhatsApp
- Buscador avanzado + búsqueda en tiempo real + infinite scroll / paginación
- Detalle: galería con zoom, Google Maps, Directions, compartir, favoritos, llamar, WhatsApp, solicitar info, similares
- Favoritos, mensajes, perfil, dark/light mode
- Panel admin con KPIs y gráficos (`fl_chart`)
- Panel agente + formulario completo con multi-imagen, video e indicador de carga
- Cache local (`SharedPreferences`), pull-to-refresh, skeleton loading
- Notificaciones in-app + FCM (tokens en `users.fcmTokens`)

## Notificaciones push en producción

Los eventos (nueva propiedad, cambio de estado, destacada) escriben en `notifications`.  
Para push real a dispositivos, despliega una **Cloud Function** que lea esos documentos / triggers de Firestore y envíe FCM usando los tokens guardados.

## Índices

Si Firestore solicita un índice compuesto al filtrar, usa el enlace del error o despliega `firebase/firestore.indexes.json`.

## Calidad

- Modelos tipados + `Equatable`
- Errores centralizados (`AppFailure`)
- Validaciones de formularios
- Separación Services → Repositories → Providers → UI
- Principios SOLID aplicados en repositorios y servicios

## Licencia

Uso interno / privado — NEXURA.

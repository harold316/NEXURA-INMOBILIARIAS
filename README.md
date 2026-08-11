# NEXURA — Plataforma Inmobiliaria

App Flutter de **compra, venta, alquiler y renta** de propiedades.  
Producto de **Sofy Tech** para inmobiliarias y usuarios en **Trinidad, Beni (Bolivia)** y la región.

**Autor:** Harold · **Empresa:** Sofy Tech · **Ubicación:** Trinidad, Beni, Bolivia  

Repo: [harold316/NEXURA-INMOBILIARIAS](https://github.com/harold316/NEXURA-INMOBILIARIAS)

[Portafolio + CV](./PORTFOLIO.md) · [App Play Store SofyTech](https://play.google.com/store/apps/details?id=com.trinidad.restaurant_app)

---

## Qué es

NEXURA conecta compradores, inquilinos, agentes y administradores en una sola app:

- Publicación y búsqueda de inmuebles
- Favoritos, mensajes y contacto (WhatsApp / teléfono)
- Paneles de agente y administrador
- Mapas, galería, notificaciones y modo claro/oscuro

---

## Stack

| Área | Tecnología |
|------|------------|
| App | Flutter · Dart 3.11+ · Material 3 |
| Estado / rutas | Riverpod · go_router |
| Backend | Firebase Auth · Firestore · Storage · FCM |
| Mapas | Google Maps · map_launcher |
| UI | Google Fonts · Shimmer · fl_chart · photo_view · carousel_slider |
| Extra | image_picker · share_plus · SharedPreferences · local notifications |

---

## Roles

| Rol | Capacidades |
|-----|-------------|
| **Administrador** | CRUD completo, aprobar propiedades, estados, usuarios, dashboard con KPIs |
| **Agente** | Registrar/editar sus propiedades, fotos/video, responder consultas |
| **Usuario** | Registro, favoritos, contacto WhatsApp/teléfono/mensaje |
| **Guest** | Navegar y explorar sin cuenta |

---

## Características

- Home: banner, buscador, categorías, recientes, destacadas, más vistas, FAB WhatsApp
- Buscador avanzado + búsqueda en tiempo real + paginación / infinite scroll
- Detalle: galería con zoom, Google Maps, Directions, compartir, favoritos, llamar, WhatsApp, solicitar info, similares
- Favoritos, mensajes, perfil, dark/light mode
- Panel admin con KPIs y gráficos (`fl_chart`)
- Panel agente + formulario con multi-imagen, video e indicador de carga
- Cache local, pull-to-refresh, skeleton loading
- Notificaciones in-app + FCM (`users.fcmTokens`)

---

## Arquitectura

```text
lib/
  core/          # Tema, router, constantes, errores, extensiones
  models/        # User, Property, Message…
  services/      # Auth, Firestore, Storage, FCM, Cache
  repositories/  # Acceso a datos + reglas de negocio
  providers/     # Estado global (Riverpod)
  screens/       # Pantallas por feature
  widgets/       # UI reutilizable
  utils/         # Validadores, WhatsApp, Maps, share
```

Flujo: **Services → Repositories → Providers → UI** (orientado a Clean Architecture).

---

## Colecciones Firestore

- `users`
- `properties`
- `favorites`
- `messages`
- `notifications`
- `banners` (opcional)

---

## Inicio rápido

```bash
flutter pub get
flutter run
```

### Firebase (obligatorio)

1. Crea un proyecto en [Firebase Console](https://console.firebase.google.com/).
2. Activa **Authentication** (Email/Password), **Firestore**, **Storage** y **Cloud Messaging**.
3. Configura FlutterFire:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

4. Despliega reglas e índices:

```bash
firebase deploy --only firestore:rules,firestore:indexes,storage
```

5. Google Maps: API Key en  
   `android/app/src/main/AndroidManifest.xml` → `com.google.android.geo.API_KEY`

6. WhatsApp/teléfono por defecto en `lib/core/constants/app_constants.dart`.

### Primer administrador

1. Registra un usuario desde la app.
2. En Firestore, en `users/{uid}`, cambia `role` a `admin` (o `agent`).
3. Cierra sesión y vuelve a entrar.

---

## Notificaciones push

Los eventos escriben en `notifications`.  
Para push real, despliega una **Cloud Function** que lea esos documentos/triggers y envíe FCM con los tokens guardados.

---

## Calidad

- Modelos tipados + `Equatable`
- Errores centralizados (`AppFailure`)
- Validaciones de formularios
- Separación clara de capas y principios SOLID en repositorios/servicios

```bash
flutter analyze
flutter test
```

---

## Relacionado (Sofy Tech)

| Proyecto | Descripción |
|----------|-------------|
| [trinidad-beni-guide](https://github.com/harold316/trinidad-beni-guide) | Portal turístico-comercial de Trinidad |
| [restaurantes-trinidad-](https://github.com/harold316/restaurantes-trinidad-) | App de pedidos y restaurantes |
| [agenda_medica_2026](https://github.com/harold316/agenda_medica_2026) | Agenda médica Flutter |
| [mi-pagina-web](https://github.com/harold316/mi-pagina-web) | Sitio corporativo Sofy Tech |

---

## Licencia

© Sofy Tech — Trinidad, Beni, Bolivia  
Uso privado / comercial. `publish_to: 'none'`.

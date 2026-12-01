# Comic Reader App (Flutter + GitHub Actions)

Estructura base de una aplicación móvil en **Flutter** con arquitectura modular de **proveedores (`ComicProvider`)**, diseñada para compilarse directamente en la nube usando **GitHub Actions** aunque solo trabajes desde un teléfono.

## Estructura del proyecto

```text
comic-reader-app/
├── .github/workflows/build-apk.yml   # Compila el APK automáticamente en GitHub
├── lib/
│   ├── main.dart                     # Tema oscuro Material 3 y punto de entrada
│   ├── core/
│   │   ├── models/comic_models.dart  # Modelos: ComicTitle, ComicChapter, ComicDetail, ChapterPage
│   │   └── providers/
│   │       ├── comic_provider.dart   # Interfaz base ComicProvider
│   │       ├── mock_demo_provider.dart # Proveedor demo offline para probar la app
│   │       ├── json_api_provider.dart  # Plantilla para APIs REST/JSON autorizadas
│   │       └── provider_registry.dart  # Gestor de proveedores activos
│   └── features/
│       ├── catalog/catalog_screen.dart     # Catálogo y buscador
│       ├── detail/detail_screen.dart       # Detalles, sinopsis y lista de capítulos
│       ├── reader/reader_screen.dart       # Lector (modo Webtoon vertical y página a página)
│       └── providers/providers_screen.dart # Cambiar/probar proveedores y agregar APIs JSON
└── test/provider_test.dart           # Pruebas unitarias de los proveedores
```

## Cómo subirlo a GitHub y obtener el APK desde el móvil

1. **Crea un repositorio nuevo en GitHub** (desde el navegador de tu móvil en `github.com/new`, por ejemplo `comic-reader-app`).
2. **Sube esta carpeta al repositorio** usando `git`:
   ```bash
   git init
   git add .
   git commit -m "Estructura inicial Comic Reader"
   git branch -M main
   git remote add origin https://github.com/TU_USUARIO/comic-reader-app.git
   git push -u origin main
   ```
3. **Compila el APK en la nube:**
   - Entra a tu repositorio en GitHub desde el navegador del móvil.
   - Abre la pestaña **Actions**.
   - Verás el workflow **Build Android APK** ejecutándose automáticamente (también puedes lanzarlo manual con *Run workflow*).
4. **Descarga e instala el APK:**
   - Cuando termine en verde, entra a esa ejecución y baja hasta la sección **Artifacts**.
   - Descarga `comic-reader-apks.zip`, descomprímelo e instala `app-release.apk` (o `app-debug.apk`).

## Cómo probar o agregar un nuevo proveedor

- Al abrir la app ya viene activo **Demo Local (Pruebas)** (`MockDemoProvider`) para probar catálogo, capítulos y lector sin depender de internet.
- Desde el ícono de extensión en la esquina superior derecha puedes probar la conexión de cualquier proveedor o registrar una URL base de un servidor JSON propio que exponga:
  - `GET /catalog?page=1&q=...`
  - `GET /titles/{titleId}`
  - `GET /chapters/{chapterId}/pages`
- Para crear un proveedor personalizado en código, implementa `ComicProvider` en `lib/core/providers/` y regístralo en `ProviderRegistry`.

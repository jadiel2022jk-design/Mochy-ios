# Mochy iOS 🎵

Versión para **iPhone** de [Mochy Music](https://github.com/realidkroo/Mochy-Music),
el reproductor de música de código abierto para Android. Está escrita desde cero
en **SwiftUI**, sin dependencias externas, y se compila en la nube con GitHub
Actions para generar un **IPA** que instalas en tu iPhone con **AltStore** o
**Sideloadly** (no necesitas una Mac).

> **Crédito y licencia:** este proyecto es una adaptación de Mochy Music
> (© realidkroo y colaboradores). Como pide el proyecto original, se mantiene
> el crédito y la app se mantiene **gratuita**, sin funciones de pago.
> Licencia **GPL-3.0** (ver el archivo `LICENSE`).

## Qué hace esta versión (v1)

- 🔎 **Buscar canciones** con la iTunes Search API pública de Apple (sin claves,
  sin cuentas), con portadas en alta resolución.
- ▶️ **Reproductor completo:** play/pausa, siguiente/anterior, barra de
  progreso con seek, cola de reproducción (la lista desde la que tocaste),
  modo aleatorio y repetir (desactivado / todo / una).
- 🎧 **Pantalla «Ahora suena»** con portada grande, fondo difuminado con los
  colores de la portada (estilo Mochy) y mini-reproductor persistente.
- 🎤 **Letras sincronizadas** desde [LRCLIB](https://lrclib.net), con la línea
  actual resaltada y desplazamiento automático. Toca una línea para saltar a
  ese momento.
- ❤️ **Biblioteca local:** favoritos («Me gusta») e historial de escuchadas,
  guardados en tu iPhone.
- 🔒 **Audio en segundo plano** y controles en la pantalla de bloqueo
  (play/pausa, siguiente, anterior y barra de progreso).
- 🏠 **Inicio** con tendencias y secciones (reguetón, pop latino, rock…).

## ⚠️ Limitaciones honestas de la v1

- **Las canciones suenan como vista previa de 30 segundos.** Apple solo da
  ese fragmento gratis a través de su API pública; las canciones completas
  exigirían MusicKit con suscripción a Apple Music. El reproductor está
  construido desacoplado de la fuente de audio, así que en una v2 se puede
  cambiar la fuente sin rehacer la app.
- **Sin cuenta de YouTube Music / Spotify** en esta versión: no hay inicio de
  sesión ni importación de playlists (la app de Android sí lo tiene).
- **No está en la App Store** y no puede estarlo tal cual: se instala por
  fuera (sideload) con tu propio Apple ID.
- Con un **Apple ID gratuito**, la app instalada caduca a los **7 días** y hay
  que renovarla (AltStore lo hace solo si tu PC y tu iPhone están en la misma
  red Wi-Fi; ver abajo). Con cuenta de desarrollador de pago dura 1 año.

---

## Paso 1: Subir el proyecto a GitHub

1. Crea una cuenta en [github.com](https://github.com) si no tienes.
2. Pulsa **New repository**, ponle un nombre (por ejemplo `mochy-ios`),
   déjalo **público** (las compilaciones de Actions son gratis en repos
   públicos) y crea el repositorio **sin** README ni .gitignore.
3. Sube **todos los archivos de esta carpeta** (incluida la carpeta oculta
   `.github`, que es la que compila el IPA):
   - **Desde la web:** en tu repo vacío pulsa *uploading an existing file*,
     arrastra los archivos y confirma con *Commit changes*. Ojo: la web de
     GitHub a veces no sube carpetas ocultas arrastrando; si `.github` no
     sube, crea el archivo a mano con *Add file → Create new file* y escribe
     la ruta `.github/workflows/build-ipa.yml`, pegando su contenido.
   - **Con Git (recomendado):**
     ```bash
     cd mochy-ios
     git init
     git add .
     git commit -m "Mochy iOS v1"
     git branch -M main
     git remote add origin https://github.com/TU-USUARIO/mochy-ios.git
     git push -u origin main
     ```

## Paso 2: Descargar el IPA desde GitHub Actions

1. En tu repositorio, entra en la pestaña **Actions**.
2. La compilación **«Compilar IPA»** arranca sola al subir a `main`
   (también puedes lanzarla a mano con *Run workflow*).
3. Espera a que termine (unos minutos; debe salir con ✅ verde).
4. Entra en esa ejecución y, abajo del todo, en **Artifacts**, descarga
   **`MochyIOS-ipa`**. Es un `.zip` que contiene **`MochyIOS.ipa`**: descomprímelo.

> El IPA va **sin firmar** a propósito: AltStore/Sideloadly lo firman con tu
> Apple ID al instalarlo, que es como funciona el sideload en iPhone.

## Paso 3A: Instalar con AltStore (recomendado)

AltStore renueva la app automáticamente cada 7 días, así no tienes que
reinstalarla a mano.

1. En tu PC (Windows o Mac) instala **iTunes** e **iCloud** desde la web de
   Apple (en Windows, mejor las versiones de apple.com que las de la
   Microsoft Store).
2. Descarga **AltServer** desde [altstore.io](https://altstore.io) e instálalo.
3. Conecta el iPhone por cable, desbloquéalo y acepta «Confiar en este
   ordenador» si lo pide.
4. En la PC, abre AltServer (icono en la bandeja del sistema / barra de
   menús) → **Install AltStore** → elige tu iPhone e introduce tu Apple ID
   y contraseña (se usan solo para firmar; si tienes verificación en dos
   pasos, te pedirá el código).
5. En el iPhone: **Ajustes → General → VPN y gestión de dispositivos** →
   confía en tu Apple ID.
6. Abre **AltStore** en el iPhone, ve a **My Apps**, toca el **+** y elige el
   archivo **`MochyIOS.ipa`** que descargaste. Introduce tu Apple ID si lo pide.
7. ¡Listo! Mochy iOS aparece en tu pantalla de inicio. Deja AltServer abierto
   en la PC y el iPhone en la misma Wi-Fi para que se renueve solo antes de
   los 7 días.

## Paso 3B: Instalar con Sideloadly (alternativa)

1. Descarga **Sideloadly** desde [sideloadly.io](https://sideloadly.io)
   (Windows/Mac) e instala iTunes e iCloud de apple.com si estás en Windows.
2. Conecta el iPhone por cable y desbloquéalo.
3. Abre Sideloadly, arrastra **`MochyIOS.ipa`** a la ventana, escribe tu
   Apple ID y pulsa **Start**. Introduce tu contraseña (y el código de
   verificación en dos pasos si lo pide).
4. En el iPhone: **Ajustes → General → VPN y gestión de dispositivos** →
   confía en tu Apple ID.
5. Abre Mochy iOS. Recuerda: a los **7 días** caduca y hay que repetir la
   instalación con Sideloadly (tus favoritos e historial se conservan si
   instalas encima sin borrar la app).

> Consejo de seguridad: si te preocupa usar tu Apple ID principal, crea uno
> secundario gratuito solo para sideload. Nunca compartas tu contraseña con
> nadie: AltStore y Sideloadly solo te la piden en tu propia PC.

---

## Para desarrolladores

- **Requisitos:** iOS 16.0+, Swift 5.9+. Sin CocoaPods ni paquetes SPM:
  solo frameworks de Apple (SwiftUI, AVFoundation, MediaPlayer).
- **Proyecto generado con [XcodeGen](https://github.com/yonaskolb/XcodeGen):**
  no hay `.xcodeproj` en el repo; se genera desde `project.yml`.
  En una Mac: `brew install xcodegen && xcodegen generate && open MochyIOS.xcodeproj`
- **Bundle ID:** `com.mochy.ios` (cámbialo en `project.yml` si quieres).
- **Estructura del código:**
  - `MochyIOS/App` — entrada de la app y pestañas.
  - `MochyIOS/Models` — modelo `Song`.
  - `MochyIOS/Services` — iTunes Search API, LRCLIB, biblioteca local.
  - `MochyIOS/Player` — `PlayerManager` (cola, aleatorio, repetir,
    pantalla de bloqueo). La fuente de audio está aislada en `load(_:)`
    para poder cambiarla en el futuro.
  - `MochyIOS/Views` — Inicio, Buscar, Biblioteca, Ahora suena, Letra.
  - `MochyIOS/Components` — fila de canción, mini-reproductor, portada.
- **Compilación en la nube:** `.github/workflows/build-ipa.yml` corre en
  macOS, genera el proyecto con XcodeGen, compila sin firma y empaqueta
  el `.ipa` como artefacto descargable.

## Aviso

Proyecto independiente y no oficial, con fines personales y educativos.
No está afiliado ni respaldado por Apple, YouTube, Google, Spotify ni
ningún otro servicio. La app no aloja ni distribuye música: el contenido
proviene de APIs públicas de terceros (iTunes Search API y LRCLIB) cuando
el usuario lo solicita. Apoya a los artistas suscribiéndote a tu servicio
de música favorito. ❤️

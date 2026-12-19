# Russian Phonetic Les for Android physical keyboards

This Android layout-provider app adds **Russian (Phonetic - Les)** to the physical-keyboard layouts offered by Android. It is not an on-screen keyboard or an IME. The mapping is intended for the Clicks Power Keyboard; the app can also be selected for another standard QWERTY Bluetooth or USB keyboard.

The Android application ID is `me.lesovoy.russianphonetic` (the reverse-domain form of `lesovoy.me`).

## Build and install

To download a CI build, open the repository's **Actions** tab, select a successful **Build Android APK** run, and download the `russian-phonetic-les` artifact. It contains `russian-phonetic-les.apk`.

To build locally, open this directory in Android Studio and build the `app` debug APK, or run `gradle :app:assembleDebug` with Android SDK Platform 35 installed. The generated APK is at `app/build/outputs/apk/debug/app-debug.apk`; rename it to `russian-phonetic-les.apk` if needed.

## Set up on Android

1. Download the `russian-phonetic-les` artifact from a successful GitHub Actions run and extract `russian-phonetic-les.apk` from it, or build the APK locally as described above (the local build is named `app-debug.apk`).
2. Transfer the APK to your Android device if needed, open it, and confirm installation. Android may ask you to allow app installs from the app you used to open the APK.
3. Pair or connect the Clicks Power Keyboard, then open Android **Settings → System → Languages & input → Physical keyboard**. The exact path and wording varies by device and Android version.
4. Select **Russian Phonetic Les → Russian (Phonetic - Les)**. If the layout does not appear, reconnect the keyboard or check the device's physical-keyboard settings while it is connected.

The [Android GitHub Actions workflow](../../../.github/workflows/android.yml) builds this APK on pushes, pull requests, and manual runs. Its downloadable artifact is named `russian-phonetic-les` and contains the APK named `russian-phonetic-les.apk`.

The Android project registers its KCM map through `android.hardware.input.action.QUERY_KEYBOARD_LAYOUTS`, so the layout is listed in system settings after the provider app is installed. It does not remap keys globally or require root.

## Mapping

The 26 letter keys keep the existing Russian Phonetic Les assignments (for example `Q → я`, `W → ш`, `E → е`, `A → а`). Shift and Caps Lock produce the corresponding uppercase/lowercase forms. Punctuation and number keys are left to Android's default US physical-keyboard map.

The seven letters that do not fit on the 26 alphabetic keys are on the Clicks **Sym** layer:

| Combination | Letter | Mnemonic |
| --- | --- | --- |
| Sym + Y | ё | “yo” begins with Y |
| Sym + U | ю | “yu” begins with U |
| Sym + S | щ | “shch” begins with S |
| Sym + L | ь | soft sign |
| Sym + H | ъ | hard sign |
| Sym + Z | ж | “zh” begins with Z |
| Sym + E | э | “e” |

Hold Shift with a Sym combination for uppercase. Android's `sym` modifier is used in the KCM file; this depends on the Clicks keyboard sending its Sym key as the Android symbol modifier. If the layer does not work on a particular device/firmware, check the key's reported modifier and use an alternative layout option below.

## Alternatives for the extra letters

- **Recommended — Sym + mnemonic letters:** keeps punctuation on its normal keys and gives all seven letters a consistent one-chord access layer, as implemented here.
- **Sym + punctuation keys:** keeps the letter row untouched, but puts Russian letters behind punctuation positions and can make punctuation awkward on this compact keyboard.
- **Dead-key/compose sequences:** can work for a small number of accent-derived letters in apps that compose dead keys, but arbitrary sequences such as `zh → ж` need an input method or text-expansion tool; a physical KCM layout maps key events and does not expand digraphs.
- **Use the number row with Sym:** another option if mnemonic letter combinations conflict with shortcuts, at the cost of making some number/symbol combinations less direct.

## Validation notes

The KCM uses Android's `OVERLAY` map type so untouched keys inherit the generic physical keyboard map. Validate `app/src/main/res/raw/ru_phonetic_les.kcm` with Android's `validatekeymaps` tool before publishing a built APK, then test on the Clicks Power Keyboard for letter case, punctuation, shortcuts, and the Sym layer. Android manufacturers can hide third-party layouts or use different settings paths.
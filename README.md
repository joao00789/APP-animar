# Ateliê Studio

Estúdio portátil de desenho digital, pintura e animação 2D para Android.
Projeto modular em Kotlin + Jetpack Compose, compilável no Termux e no GitHub Actions.

## Estrutura

Veja [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Compilar no Termux (no próprio celular)

```bash
cd ~/Projetos/atelie-studio

# Dependências (se ainda não estiverem instaladas)
pkg update -y
pkg install -y openjdk-21 git curl unzip

# Android SDK (se já existir em ~/android-sdk, pule)
export ANDROID_SDK_ROOT=$HOME/android-sdk
echo "sdk.dir=$ANDROID_SDK_ROOT" > local.properties

# Gerar wrapper (uma vez)
~/gradle-8.9/bin/gradle wrapper --gradle-version 8.9

# Build
./gradlew :app:assembleDebug
```

O APK fica em:

```
app/build/outputs/apk/debug/app-debug.apk
```

Para instalar no próprio dispositivo:

```bash
termux-open app/build/outputs/apk/debug/app-debug.apk
```

## Compilar no GitHub

1. Faça push para `main`.
2. O workflow `.github/workflows/build.yml` gera **debug** e **release** e publica ambos como artifacts.
3. Para assinar com sua própria chave, configure os secrets:
   - `KEYSTORE_BASE64` (keystore em base64)
   - `KEYSTORE_PASSWORD`
   - `KEY_ALIAS`
   - `KEY_PASSWORD`

Sem esses secrets, o workflow gera uma chave temporária apenas para o build de CI.

## Estado atual

Fase 0 concluída: engines e modelos implementados; interface definitiva pendente da análise visual das referências (o modelo usado não consegue ler imagens, mas todas foram processadas por OCR — ver `docs/ARCHITECTURE.md`).

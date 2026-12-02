# Studio Anim

Aplicativo Flutter para desenho e animação 2D no Android, com interface em
orientação horizontal, pincéis configuráveis, camadas, casca de cebola, timeline,
paletas, projetos e exportação.

## Compilar o APK

O workflow **Build Flutter Studio APK** executa análise, testes e build de
release do app Studio Anim; baixe o artifact `studio-anim-apk`. O workflow
**Build APK** existente continua compilando o aplicativo Android nativo
independentemente.

No Termux, clone o repositório e envie alterações com:

```sh
pkg install git
git add .
git commit -m "Atualizar Studio Anim"
git push
```

O SDK Flutter/Android é configurado pelo workflow; não é necessário versionar a
pasta `android/`, pois ela é criada durante o build.

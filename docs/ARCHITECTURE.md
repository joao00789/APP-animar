# Ateliê Studio — Arquitetura (Fase 0)

## Decisão tecnológica

| Camada | Escolha | Motivo |
|---|---|---|
| Linguagem | **Kotlin** | Ecossistema Android nativo, melhor acesso a `MotionEvent`, `Bitmap`, `MediaCodec`, `RenderEffect` e canetas. |
| UI | **Jetpack Compose (Material 3)** | Layout responsivo, painéis recolhíveis e temas escuros sem XML pesado. |
| Motor de desenho | **SurfaceView + Canvas 2D nativo** | Controle total de multitouch, pressão, transformações e composição de camadas; sem engine 3D desnecessária. |
| Efeitos especiais | **RenderEffect / Shader / blur em duas passadas** | Neon real (núcleo + halo desfocado), não apenas cor fluorescente. |
| Serialização | **kotlinx.serialization** | Formato de projeto próprio e paletas persistentes sem dependências grandes. |
| Exportação | **MediaCodec + MediaMuxer + codificador GIF próprio** | MP4 e GIF funcionais sem libs externas. |
| Build | **Gradle 8.9 + AGP 8.7.3 + JDK 17/21** | Compila no Termux e no GitHub Actions. |

Flutter/WebView foram descartados: adicionariam uma camada entre o app e os eventos de caneta/ pressão, além de aumentar o APK sem benefício para um estúdio de pintura.

## Módulos

```
app
├── feature:home        Gerenciador de projetos, pastas, miniaturas
├── feature:editor      Tela de desenho, painéis, timeline (depende das referências visuais)
├── engine:drawing      Viewport (zoom/pan/rotação), estabilização, histórico
├── engine:brush        16 pincéis, parâmetros, geração de carimbos, spec neon
├── engine:color        HSV/HSL/RGB/HEX, harmonia, extração de imagem
├── engine:palette      (Fase 2) gerenciador de paletas + swatches
├── engine:layer        Pilha de camadas, blend modes, onion skin config
├── engine:fill         Flood fill com tolerância, gap closing, gradiente/padrão
├── engine:animation    Timeline, frames, playback, onion skinning
├── engine:export       GIF, MP4, sequência PNG
├── core:model          Modelos serializáveis compartilhados
└── core:storage        .atelie (ZIP), repositório de projetos, paletas, autosave
```

> `engine:palette` será criado na Fase 2; nesta fase as operações de paleta já estão em `core:storage`.

## Formato de projeto `.atelie`

ZIP com:
- `project.json` — metadados, camadas, frames, pincéis, paletas vinculadas, onion skin.
- `pixels/*.png` — bitmap de cada camada/frame.
- `thumbs/*.png` — miniaturas.

Isso preserva edição posterior e permite recuperação por autosave separado.

## Desempenho

- Amostragem de traço com estabilização adaptativa (reduz suavização em movimentos rápidos).
- Carimbos gerados por interpolação com espaçamento configurável.
- Flood fill com fila + máscara booleana; fechamento de falhas por morfologia.
- Extração de cores com amostragem limitada a ~24 mil pixels.
- Histórico limitado a 100 ações para não acumular bitmaps.
- Exportação em background (a ser conectada com coroutines na Fase 3).

## Referências visuais

Pasta: `/storage/emulated/0/atelier.studio/imagens/` — 19 screenshots.

O modelo atual **não consegue decodificar imagens visualmente**. Todas foram processadas por OCR e estatística de arquivo. Os rótulos extraídos confirmam:

- Seletor com abas **Basic / Gradient / Pattern** e texto “Desbloquear”, “Aplicar”.
- Diálogo **Criar Animação**: nome do projeto, formato **GIF / MP4**, proporção **1:1 / 3:4 / 16:9**, fps (**7, 9, 24**), fundo opcional.
- Tela inicial com filtros (“Todos”, “Line art style”, “People”, “Cute”, “Animals”, “Christmas”, “Featured”), cards com nível (“Fácil/Médio/Difícil”) e contagem de quadros.
- Idioma da interface de referência: português.

A identidade do Ateliê Studio será própria: tons grafite/azul-noite/verde/vinho/roxo escuro, sem neon na UI (neon apenas como ferramenta artística).

## Fases

1. **Fase 0 (atual)** — arquitetura, build, modelos, engines de cor/pincel/camada/desenho/preenchimento/animação/exportação e scaffold compilável.
2. **Fase 1** — UI do editor com base nas referências: canvas, barra de ferramentas, painéis recolhíveis, seletor de cores com 3 abas, diálogo de criação de projeto.
3. **Fase 2** — Color Palette Studio completo (globais/projeto, harmonia, extração, import/export, swatches e histórico).
4. **Fase 3** — timeline visual, onion skinning em tempo real, exportação com progresso, testes e APK release.

# CONTEXT.md — memória do projeto (Claude: leia ANTES de cada sessão, atualize AO FINAL)

## Objetivo
App Android profissional de desenho + animação 2D (Flutter). Plano completo do usuário: 16 pincéis, 4 borrachas,
cores (Basic/Gradient/Pattern), Palette Studio, balde com gap closing, camadas com blend, onion skin, timeline,
projetos (.sanim), export GIF/MP4/PNG. NADA de botão decorativo: tudo funcional.

## Regras fixas
- Idioma com o usuário: português. Usuário trabalha só no celular (GitHub Actions + Termux). Sem depender de PC.
- UI: tons escuros da paleta P (lib/ui/theme.dart). NUNCA neon na UI; neon só no pincel. Nada de visual "feito por IA".
- Cada módulo em sua pasta (core/engine, core/brush, core/color, core/palette, core/fill, core/anim, core/export, core/project, ui/).
- Não compilo Flutter no ambiente do Claude: código escrito "às cegas". CI roda analyze+test. Usuário me manda log de erro.
- `flutter create` roda no CI (pasta android/ NÃO é versionada). Código nativo Kotlin vai em android_overlay/ (Marco 5, MP4).
- Evitar dependências; permitidas: flutter_colorpicker. Descartado: ffmpeg_kit (descontinuado).

## Arquitetura do motor (Marco 1)
- Document: layers[] (cada Layer = ui.Image raster no tamanho do documento) + histórico de comandos (undo/redo, máx 50).
- Traço: LiveStroke (pontos + pressão) desenhado ao vivo por cima da camada ativa; ao soltar o dedo vira commit
  (PictureRecorder -> toImageSync). Opacidade/borracha são aplicadas via saveLayer (sem acúmulo nas sobreposições).
- Borracha = dstOut; borracha suave = dstOut com força 0.2 por passada.
- Gestos: 1 dedo desenha; 2 dedos = pan+zoom+rotação (Listener manual, sem gesture arena). Matriz doc->tela.
- Estabilizador: suavização exponencial (Stabilizer).

## Status dos marcos
- [x] M1 motor raster, gestos, pressão, estabilização, undo/redo, camadas (visível/bloqueio/opacidade/blend/duplicar/excluir/reordenar), novo desenho
- [x] M2 16 pincéis data-driven (JSON), 4 borrachas, painel de pincéis, pincel neon por render (glow)
- [~] M3 PARCIAL: feito = balde (tolerância, gap closing, expandir/contrair, todas camadas, sólido/gradiente/padrão), conta-gotas, Palette Studio (criar/renomear/duplicar/excluir, editar, mover, copiar HEX, grade/lista, harmonias, recentes, extração de cores de imagem, reorder por arrastar, paletas por projeto e Color Wheel). Editor de gradientes agora permite selecionar, adicionar/remover e reposicionar stops, editar cor/alpha e configurar gradiente linear/radial. FALTA = pacotes de padrões importáveis/personalizáveis.
- [x] M4 frames (imagem por camada por quadro), timeline com miniaturas e reordenar (segurar e arrastar), onion skin configurável, play/pausa/loop/velocidade/FPS/duração por quadro, copiar/colar/duplicar/excluir. FALTA: seleção múltipla, intervalos.
- [x] M5 projetos (pasta .sanim: manifest.json+.bak, PNG por camada/quadro, thumb), autosave 3s + ao pausar + ao voltar, home com miniaturas, renomear/duplicar/excluir/pastas; export GIF (LZW próprio, paleta fixa 252 cores), PNG, MP4 (Kotlin MediaCodec em android_overlay/). FALTA: dither/otimização do GIF e recuperação de projetos excluídos.
- [~] M6 PARCIAL: feito = simetria (vertical/horizontal/quadrantes), régua (linha reta), grade, travar rotação, modo foco, mesclar camada, limite de histórico por memória. FALTA = grupos de camadas, cache incremental de traço e shaders (desempenho real), dispose de imagens do histórico, tiles, seleção múltipla de quadros, paletas por projeto, M3 restante (gradient editor, patterns, extração de cor).

## Limitações conhecidas / dívidas
- Histórico guarda ui.Image inteira por traço (memória alta em telas grandes) -> migrar para tiles/diff no M6.
- Move/ordem de camadas ainda não entra no histórico além de add/delete/traço/reordenar simples.
- Imagens antigas do histórico não são dispose()adas.
- Faltam grupos de camadas e seleção múltipla/intervalos de quadros.
- O render do traço refaz trabalho durante o movimento; faltam cache incremental e cache de shaders.

## Log
- Sessão 1: Fase 1 vetorial descartada. Reescrito como M1 raster.
- Sessão 1 (fim): removido lib/theme.dart antigo (duplicado). M1 entregue, NÃO testado em compilador. Próximo: M2.

## M2 (feito) — notas
- core/brush/: brush_def (dados + 20 built-ins), brush_engine (stamping por estilo, neon em 4 passes, smudge, borrachas dstOut),
  brush_store (brushes.json via path_provider), tool_state. UI: ui/brush_panel.dart (categorias, prévia real, sliders, salvar "meu pincel").
- Opacidade = camada de composição (sem acúmulo); Fluxo = alpha por carimbo (acumula). Borracha de esboço = dstOut baixa + grão.
- Dívidas M2: stamping refaz o traço inteiro a cada move (otimizar com cache incremental no M6); smudge amostra a camada base
  (não propaga progressivamente); soft/watercolor criam shader por carimbo (cachear no M6); pincéis personalizados ainda não
  guardam textura por imagem (pacotes de textura PNG virão no M3 junto com Pattern).
- Regra: LiveStroke recebe CÓPIA do BrushDef (brush.copy()) para o histórico/preview não mudar se o usuário mexer nos sliders.
- Neon: cor principal = ToolState.color; secundária opcional = ToolState.color2 (halo).
- Próximo: M3 (cores Basic/Gradient/Pattern, eyedropper, Palette Studio, balde + gap closing).
- Sessão 3: M3 parcial entregue (ver status). Próximo: M4 animação (timeline/onion/play), depois M5 (projetos+export), M6.

## M4+M5 — notas
- Layer.img = imagem do quadro ATUAL; Frame.imgs guarda as outras. flush()/reload() sincronizam; setFrame limpa o histórico (undo é por quadro).
- paintDocument(frame:, onion:, paper:) é usado por canvas, miniaturas, export e thumb. Frame.id (global) nomeia os PNGs salvos.
- MP4: MethodChannel 'sanim/mp4' -> android_overlay/.../MainActivity.kt (copiado no CI após flutter create). NV12; pode falhar em aparelhos que não aceitem esse formato.
- Riscos conhecidos: GIF com paleta fixa (qualidade média); reabrir projeto re-grava todos os PNGs 1x; histórico com imagem inteira (M6).
- Sessão 4: M4+M5 entregues sem compilar. Próximo: M3 restante (gradient editor, patterns, extração de cor) + M6.

## M6 — notas
- LiveStroke agora é lista (traço + espelhos). commitStroke(List) e paintDocument(live: List). Régua: _put(replace:true) mantém só 1º e último ponto.
- Guias (grade/eixos) são desenhados só no painter da tela (não vão para export).
- Sessão 5: M6 parcial entregue sem compilar. Próximo: fechar M3 restante + desempenho real (cache incremental) + grupos de camadas.

## Sessão atual
- Home e editor receberam hierarquia visual, cards, dock de ferramentas identificado e ícones alinhados ao tema grafite/roxo.
- Editor de gradiente agora oferece stops selecionáveis, inclusão no maior intervalo, remoção mantendo ao menos dois pontos, posição, cor com alpha e modos linear/radial.
- Corrigida recursão no autosave do editor; falhas de persistência agora são mostradas ao usuário e a fila de gravação não mascara erros.
- Extração de cores de imagem libera recursos e informa sucesso/falha.
- Próximos itens de maior impacto: grupos de camadas, render incremental/tiles e seleção múltipla de quadros. O app ainda precisa passar analyze/test/build no CI.
- Correção mobile: seletor de temas em cards com prévia de cores, altura limitada e rolagem; todos os bottom sheets agora respeitam a área segura do Android para não ficarem atrás da navegação do sistema.
- A régua do canvas fica nas faixas superior e esquerda, fora da área de arte; o canvas é recuado e recortado para que a régua não cubra o desenho nem receba traços.
- Interface prioriza paisagem; ajustes do balde ficam recolhidos ao selecioná-lo e podem ser abertos/fechados pelo botão de ajustes.
- Sliders padronizados com trilho e alça maiores, realce de interação e valor visível durante o ajuste.
- Criação de projetos oferece proporções pré-definidas com prévia visual de quadro/player, seletor de resolução por proporção e dimensões personalizadas.
- O painel de camadas importa imagem da galeria como referência bloqueada, ajustada proporcionalmente ao quadro e mantida entre os quadros; cria uma camada de desenho ativa acima dela.
- Ícones de pincéis e borrachas foram individualizados, com destaque animado nas ferramentas selecionadas; a logo em `assets/app_logo.jpeg` é usada para gerar o ícone Android no CI.

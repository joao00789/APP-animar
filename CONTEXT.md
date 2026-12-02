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
- [~] M3 PARCIAL: feito = balde (tolerância, gap closing, expandir/contrair, todas camadas, sólido/gradiente 2 cores), conta-gotas, Palette Studio (criar/renomear/duplicar/excluir, editar, mover, copiar HEX, grade/lista, harmonias, recentes, import/export por JSON na área de transferência), editor de gradiente com stops, posição, alpha, preview linear/radial. FALTA = Pattern packs, extração de cores de imagem, reorder por arrastar, paletas por projeto (depende M5), Color Wheel próprio, undo de balde ok
- [x] M4 frames (imagem por camada por quadro), timeline com miniaturas e reordenar (segurar e arrastar), onion skin configurável, play/pausa/loop/velocidade/FPS/duração por quadro, copiar/colar/duplicar/excluir. FALTA: seleção múltipla, intervalos.
- [x] M5 projetos (pasta .sanim: manifest.json+.bak, PNG por camada/quadro, thumb), autosave 3s + ao pausar + ao voltar, home com miniaturas, renomear/duplicar/excluir/pastas; export GIF (LZW próprio, paleta fixa 252 cores), PNG, MP4 (Kotlin MediaCodec em android_overlay/). FALTA: paletas por projeto, dither/otimização do GIF.
- [~] M6 PARCIAL: feito = simetria (vertical/horizontal/quadrantes), régua (linha reta), grade, travar rotação, modo foco, mesclar camada, limite de histórico por memória. FALTA = grupos de camadas, cache incremental de traço e shaders (desempenho real), dispose de imagens do histórico, tiles, seleção múltipla de quadros, paletas por projeto, M3 restante (patterns, extração de cor).

## Limitações conhecidas / dívidas
- Histórico guarda ui.Image inteira por traço (memória alta em telas grandes) -> migrar para tiles/diff no M6.
- Move/ordem de camadas ainda não entra no histórico além de add/delete/traço/reordenar simples.
- Imagens antigas do histórico não são dispose()adas.
- Sem grupos de camadas, sem merge ainda (M2/M3).
- Sem salvamento ainda: fechar o app perde o desenho (M5).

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

## Atualização da sessão atual
- Gradiente: pontos ordenados, posição ajustável, interpolação de cor, serialização e preview linear/radial.
- Correção crítica: autosave do editor agora chama ProjectStore.save em vez de chamar a si próprio recursivamente.
- Correção: duplicação de paleta preserva o escopo global ou vinculado ao projeto.
- UI: orientação vertical padrão com escolha persistente entre vertical/horizontal, editor com barra lateral de ferramentas e inspetor compacto para o canvas.
- Marca e animação: logo integrada à tela inicial; casca de cebola agora tem cores configuráveis e presets de quadro anterior/posterior.
- Pincéis: adicionados presets de arco elétrico, aura mágica e pulso de energia; pontos de entrada subpixel muito próximos são descartados antes de compor o traço.
- Polimento: sliders animados com valores contextualizados, temas com prévia e fundos em gradiente, escolha de resolução com prévia proporcional animada, ícones por ferramenta e renomear camadas por toque longo.
- Pintura: pincel tem opção de acúmulo de fluxo entre carimbos; modo uniforme usa composição da opacidade no traço. Ícone e nome do app são aplicados no APK pelo workflow Flutter.
- Limitações: seleção/transformação, grupos/máscaras avançadas, timeline por camada/keyframes, áudio, Brush Studio completo, importação PSD/vídeo e otimização por tiles/cache ainda não estão implementados.

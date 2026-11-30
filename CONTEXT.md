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
- [ ] M2 16 pincéis data-driven (JSON), 4 borrachas, painel de pincéis, pincel neon por render (glow)
- [ ] M3 Color (Basic/Gradient/Pattern, eyedropper), Palette Studio, balde + gap closing
- [ ] M4 Timeline, onion skin configurável, reprodução, frames
- [ ] M5 Projetos .sanim, autosave, export GIF/PNG/MP4 (Kotlin MediaCodec)
- [ ] M6 Polimento UI, desempenho (tiles de 256px, diff de histórico), testes

## Limitações conhecidas / dívidas
- Histórico guarda ui.Image inteira por traço (memória alta em telas grandes) -> migrar para tiles/diff no M6.
- Move/ordem de camadas ainda não entra no histórico além de add/delete/traço/reordenar simples.
- Imagens antigas do histórico não são dispose()adas.
- Sem grupos de camadas, sem merge ainda (M2/M3).
- Sem salvamento ainda: fechar o app perde o desenho (M5).

## Log
- Sessão 1: Fase 1 vetorial descartada. Reescrito como M1 raster.
- Sessão 1 (fim): removido lib/theme.dart antigo (duplicado). M1 entregue, NÃO testado em compilador. Próximo: M2.

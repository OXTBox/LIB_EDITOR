# Entity Editor

Friday, December 18, 2026. A window beside a running Vibecode3D game: pick all objects, a kind (its mesh), one object, or the
words / shots / particles; give it a glow, a shadow, a color overlay or make it see-through; the game shows it at once.
Layout: the owner's `Entity_Property_Inspector_Template` (kept in `LIB_LLMOUT/Read/LIB_Entity_Editor`).

| Open it | EFFECTS on the pause screen, or ... > Entities... |
|---|---|
| File | `entity_editor.livecodescript`: built by code each time, by the Game Player's `Player.EntityEditor` |
| Effects | works: the six effects with every setting LiveCode has for them |
| Action, Shape | only tell what the engine knows; nothing to change yet |
| Kept | per game, `LIB_CONFIG` section `effects_<game>`, when a slider is let go |
| xRay | not there (raylib draws, not LiveCode) |

## The same from a script

Every change in the window is one of these lines, and the window shows it, ready to copy into `Game.OnStart`:

```
Entity.SetEffect "kind:Rock", "outerGlow", "size=14;color=70,235,255"
Entity.SetEffect tId, "dropShadow", "on"
Entity.SetEffect "all", "blendLevel", 30
Entity.SetEffect tId, "outerGlow", "off"      -- empty instead of "off": its kind's counts again
```

`Entity.GetEffect`, `Entity.ShownEffect`, `Entity.ClearEffects`: LIB_ig3d `ENGINE_CONTRACT.md`, section 4. What the user set in the
window wins over the game's script; Reset goes back to the script's.

LiveCode takes only three blend modes on these effects (normal, multiply, colorDodge); any other name quietly becomes normal
(measured in 9.6.3 and OXT-Beyond), so only those are offered.

Tests: `tests/entity_effects_headless.txt` (the calls), `tests/entity_editor_headless.txt` (the window with the real Game Player).

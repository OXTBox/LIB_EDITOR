# Entity Editor

Friday, December 18, 2026. A window beside a running Vibecode3D game: pick all objects, a kind (its mesh), one object, or the
words / shots / particles; give it a glow, a shadow, a color overlay or make it see-through; the game shows it at once.
Layout: the owner's `Entity_Property_Inspector_Template` (kept in `LIB_LLMOUT/Read/LIB_Entity_Editor`).

| Open it | EFFECTS on the pause screen, or ... > Entities... |
|---|---|
| Pick | a line of the list, or a click on the object in the game while it stands still (19 Dec). The same place again: the next one there. A small thing comes before a much bigger one round or below it, else the nearest (`Scene.ObjectsAt`, for games too). While the game plays a click is the game's |
| File | `entity_editor.livecodescript`: built by code each time, by the Game Player's `Player.EntityEditor` |
| Effects | works: the six effects with every setting LiveCode has for them |
| Object | works: the properties of the graphic it is drawn with (below) |
| Action, Shape | only tell what the engine knows; nothing to change yet |
| Kept | per game, `LIB_CONFIG` sections `effects_<game>` and `object_<game>`, when a slider is let go |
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

## The Object tab

```
Entity.SetGraphic "kind:Rock", "lineSize", 3
Entity.SetGraphic "kind:Rock", "dashes", "8,4"      -- "none": a whole line
Entity.SetGraphic tId, "label", "Big Rock"
Entity.SetGraphic tId, "showName", true
Entity.SetGraphic "kind:Rock", "markerDrawn", true
Entity.SetGraphic "kind:Rock", "markerShape", "diamond"
```

| Property | In the game |
|---|---|
| name, points | made by the game: shown, locked |
| label, showName | the label in the middle of the object, or its name when there is no label |
| opaque | **only from a script**, not in the window (the owner, 18 Dec: left out for now, objects of one color are drawn together): its outline filled in the background color: it hides what is further away. Also covers the lines of nearer objects that are not opaque; a hollow shape is filled as if wrapped |
| visible | only hides it: it still moves and is still hit |
| disabled | changes only how a shown name looks (seen in OXT-Beyond's engine; 9.6.3 shows no difference) |
| antialiased | this one's own, over the Screen page's Antialias |
| lineSize, dashes | all its lines |
| startArrow, endArrow | one at the first and one at the last point of all its lines, not on every line |
| markerDrawn, markerLineSize, markerFilled | a marker on every corner, in the line's color; with lineSize 0 only the markers are left |
| markerSize, markerShape | 2 to 200 pixels wide; square, diamond, triangle, circle, cross, or points of your own: `-1,0 0,-1 1,0` (or a line each, as xTalk's markerPoints). 0,0 is the corner, `/` or a blank line lifts the pen, each stroke is closed, at most 64 points |

An x beside a property: it is set on this one itself; a click takes it off. Names, arrows and opaque give each object a graphic of its own.
Script time a frame, 60 objects, no window: 12.7 ms with nothing set, about the same with line size, markers or names, about 22 ms with all
opaque. Painting is not in it (60 names are 60 graphics to paint), and dashes and arrows were not measured.

`Entity.GetGraphic`, `Entity.ShownGraphic`, `Entity.ClearGraphic`: ENGINE_CONTRACT.md, section 4.

LiveCode takes only three blend modes on these effects (normal, multiply, colorDodge); any other name quietly becomes normal
(measured in 9.6.3 and OXT-Beyond), so only those are offered.

Tests: `tests/entity_effects_headless.txt` and `tests/entity_graphic_headless.txt` (the calls), `tests/entity_editor_headless.txt` (the window with the real Game Player). `tests/pick_games.sh`: picking in seven real games; `tests/pick_speed_headless.txt`: how long a pick takes.

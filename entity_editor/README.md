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
| Shape | works: what a whole kind is drawn with (below) |
| Action | only tells what the engine knows; nothing to change yet |
| Kept | per game, `LIB_CONFIG` sections `effects_<game>`, `object_<game>` and `shapes_<game>`, when a slider is let go. An own script for a shape is **not kept yet**: gone at a new level, Reset or the next start |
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

## The Shape tab (19 Dec)

```
Entity.SetShape "kind:Rock", "gen:Vehicles/car"      -- a made model of iGame3D XT's Tools: 19 groups
Entity.SetShape "kind:Rock", "box:2,1,3"             -- box, prism, pyramid, sphere: only the proportions count
Entity.SetShape "kind:Rock", tShape                  -- a script with function Shape.Make pKind that gives back a mesh
Entity.SetShape "kind:Rock", empty                   -- the game's own again
```

- A whole kind only. A picked object shows and changes its kind's.
- As big as fits in the ball of the game's own mesh, so radius and collisions stay. Middle on middle; a mesh that stands on its 0 (a tree) foot on foot.
- The made models have lines and no faces: the laser hits the faces of the game's own mesh, not drawn; Hiding does not thin them out. Simple
  shapes, and a script's mesh with faces, are hit and hidden as they are.
- The line may stand at the top of `Game.OnStart`, before the mesh is defined: the shape waits for it.
- The game may define its mesh again: the shape stays, as big as the new one.
- Own script: begins with the user's last script for that kind, else the game's own drawing script, else an example. Kept by `... > Save game`
  (below), not at once, since it can hang a game. Run when Use is clicked, and once saved at every start, in a stack nobody sees. What is wrong with it is told and the shape before stays. A script that never
  ends hangs the game: nothing stops it.
- `~` in the list: the game gave an object of this kind another mesh, or this one to another (`Entity.SetMesh`). Dead Days, Vector Toss and
  Meadow Marsh animate so, a kind for each picture: a shape on one of them would come
  and go, so the tab is locked for a marked kind (the owner, 19 Dec); only "The game's own shape" still works, for one set before the swap was seen.
- Speed, script time, 60 objects: set 0.3 to 9 ms. A frame: box 14 ms, robot 23, car 40, sphere of 72 lines 46, `gen:Shapes/sphere` (380 lines) 220.

`Entity.GetShape`, `Entity.ClearShape`: ENGINE_CONTRACT.md, section 4.

## Drawing scripts, Save game, Save game as... (19 Dec)

A game may keep its drawing apart from its rules. Eleven do: Bat Duel, Rock Field, Wall Breaker, Long Worm, Sky Raiders, Vine Run,
Cross Traffic, Stack Down, Soft Landing, City Shield, Deep Dive:

```
Mesh.Define "Duel.Bat", Mesh.Drawn("Duel.Bat", 14, sBatH, 14)                     in the game: only the size its rules use
LIB_GAMES/Vibecode3D_Games/BatDuel/Data/Scripts/Wireframe/Duel_Bat/bat_001.txt     what it looks like

-- Duel.Bat
function Shape.Make pKind, pWidth, pHeight, pDepth
   return Mesh.Box(pWidth, pHeight, pDepth)
end Shape.Make
```

- Folder: the kind, with `_` for anything but letters, digits, `-` and `_`. The file with the highest number counts; older ones can stay.
- Numbered kinds are a family: `Vine.Pit3` is drawn by `Vine_Pit3/` when there is one, else by `Vine_Pit/`. One script for all the pits.
  The Shape tab, and the user's own files, work on one number only (`Vine.Pit3`, folder `Vine_Pit3`): a file of the user's in `Vine_Pit` is
  not used, for no object is called that.
- No file, or one that fails: a box of that size, so the game still plays. The window and GAME_PLAYER_ERRORS.txt say what failed.
- The user's own: `Documents/Vibecode3D/Data/Games/<Game>/Data/Scripts/Wireframe/<Kind_Name>/`, the same form, for every game, also
  one without drawing scripts. Looked for at each start: a file put there is enough. Scaled into the game's size, as any shape.
- `... > Save game` writes the own scripts there, a new number when one changed. Effects, models and simple shapes need no saving here:
  they are in the settings (My Games). Save game also writes them beside the drawings, `look.txt`, so that the game's folder copied to
  another computer brings its whole look. A look.txt from elsewhere is taken once: its lines win, what it says nothing of stays.
- `... > Save game as...` asks for a name and goes on as that game: its own settings and drawings, the first game's script
  (`Games/<Name>/game.txt` says which). `... > Saved games` goes from one to the other; `Game_Player.exe <Name>`
  opens one. In the GAME_Browser's list too. The game's own files are never written.
- "The game's own shape" and "Reset all shapes" stop using the user's files; they do not delete them.

LiveCode takes only three blend modes on these effects (normal, multiply, colorDodge); any other name quietly becomes normal
(measured in 9.6.3 and OXT-Beyond), so only those are offered.

Tests: `tests/entity_effects_headless.txt` and `tests/entity_graphic_headless.txt` (the calls), `tests/entity_editor_headless.txt` (the window with the real Game Player). `tests/entity_shape_headless.txt`, `tests/entity_shape_skin_headless.txt`, `tests/drawing_scripts_headless.txt` (drawing scripts, saving), `tests/drawing_games_headless.txt` (each such game looks as before), `tests/shape_games.sh` (ten real games), `tests/shape_speed_headless.txt` (run it alone): shapes. `tests/pick_games.sh`: picking in seven real games; `tests/pick_speed_headless.txt`: how long a pick takes.

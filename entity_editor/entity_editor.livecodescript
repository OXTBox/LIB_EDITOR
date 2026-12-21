######################################################################################
## STACK SCRIPT: "Entity_Editor"  (LIB_EDITOR/entity_editor, 12 18 2026)
## Every visual element of a running game, controlled by scripts: a window beside the game. Pick all objects, a kind (its mesh), one
## object, or the words / shots / particles on the left; change it on the right; the game behind shows it at once.
## The layout is the owner's Entity_Property_Inspector_Template (18 Dec 2026): the name in vector letters, a preview, the list,
## the tabs Action, Effects, Object, Shape, ?.
##
## Nothing here is a second way of doing things: every change is one Entity.SetEffect line (the Object tab: Entity.SetGraphic;
## the Shape tab: Entity.SetShape; all LIB_ig3d contract_calls), the line a game's script would use. The window shows that line and copies it.
##
## SOURCE OF TRUTH: this file. The window is built by code each time (the Game Player's Player.EntityEditor does this):
##   create invisible stack "Entity_Editor"; set its script to this file; dispatch "Ent.Build" to it with <the player's long id>
## A click on the game while it stands still comes here as Ent.PickFrom (the player's Player.PickAt).
## It is never "start using"d. It asks the player: Player.FxKinds, Player.FxObjects, Player.FxColor, Player.FxStyle,
## Player.FxPoints, Player.FxKeep, Player.FxReset, Player.GfxKeep, Player.GfxReset, Player.Redraw, Player.EditorPlay, Player.EntityEditorGone.
## The engine library is in this window's message path too and would take its opening for its own app's: the empty handlers below
## keep those messages here.
######################################################################################

global gEntTyping, bPaused

constant kBack = "48,40,64"          -- the template's own colours
constant kPink = "255,128,192"
constant kPage = "30,25,41"
constant kText = "226,220,236"
constant kDim = "150,140,170"
constant kLit = "0,120,215"
constant kGlowYellow = "255,255,128"
constant kRows = "color,opacity,blendMode,filter,size,spread,distance,angle"
constant kShapes = "square,diamond,triangle,circle,cross"
constant kSwatches = "own,half,255;60;60,255;150;40,255;240;80,80;255;110,70;235;255,80;120;255,190;90;255,255;255;255,0;0;0"

local sPlayer                 -- the long id of the game's window
local sWho                    -- who is edited: all, words, shots, particles, kind:<mesh>, object:<id>
local sEffect                 -- which effect's settings show
local sOpen                   -- the kinds whose objects are listed: sOpen[kind] = true
local sLines                  -- who each line of the list stands for
local sSeen, sPreviewed       -- what the list / the preview was made from (nothing is redrawn without a change)
local sTick, sFilling, sTab
local sPickX, sPickY          -- where the game was last clicked (a click at the same place: the next object behind)
local sSource                 -- the Shape tab: made, simple or script
local sGroup, sSimple         -- the group of made models, the simple shape picked there
local sShapeOf                -- the kind the Shape tab shows now
local sDraft, sAuto           -- by kind: the script in its field; the one written for it (replaced while nobody changed it)
local sTold                   -- until when a message stays in "Ent.State" (the milliseconds)

-------------------------------------------------------------------- messages the engine must not get from this window

on preOpenStack
end preOpenStack
on openStack
end openStack
on preOpenCard
end preOpenCard
on openCard
end openCard
on closeCard
end closeCard
on mouseMove
end mouseMove
on rawKeyUp
end rawKeyUp
on mouseDown
end mouseDown
on mouseUp
end mouseUp

-- Escape: out of a number being typed, else the window closes. Other keys are the typed number's, or nobody's
on rawKeyDown pKey
   if pKey is 65307 then
      if gEntTyping is true then
         focus on nothing
      else
         close me
      end if
      exit rawKeyDown
   end if
   pass rawKeyDown
end rawKeyDown

on arrowKey pKey
   if gEntTyping is true then pass arrowKey
end arrowKey

on tabKey
end tabKey

-- another program in front: the game must hear it, whichever of the two windows was in use (it pauses itself then)
on suspend
   if there is a stack (Ent.PlayerName()) then dispatch "suspend" to sPlayer
end suspend

on resume
   if there is a stack (Ent.PlayerName()) then dispatch "resume" to sPlayer
end resume

on closeStackRequest
   set the destroyStack of me to true
   close me
end closeStackRequest

on closeStack
   set the uOpen of me to false
   if sTick is not empty then cancel sTick
   put empty into sTick
   put false into gEntTyping
   if there is a stack (Ent.PlayerName()) then dispatch "Player.EntityEditorGone" to sPlayer
end closeStack

function Ent.PlayerName
   if sPlayer is empty then return "no player"
   return char 2 to -2 of word 2 to -1 of sPlayer
end Ent.PlayerName

-------------------------------------------------------------------- the window

command Ent.Build pPlayer
   local tWas, tY, tKey, tE, i, x
   put pPlayer into sPlayer
   put "all" into sWho
   put "outerGlow" into sEffect
   put empty into sOpen
   put empty into sSeen
   put empty into sPreviewed
   put false into gEntTyping
   put the defaultStack into tWas
   lock messages
   lock screen
   set the defaultStack to the short name of me
   set the destroyStack of me to true
   set the uOpen of me to true         -- Player.EntityEditor asks: this one, or one that is closing
   set the resizable of me to false
   set the width of me to 600
   set the height of me to 620
   set the title of me to "FOR OWNER | Entities | pick one on the left or in the game, change it on the right"
   dispatch "Users.TitleStack" with the short name of me, "Entities | pick one on the left or in the game, change it on the right"
   set the backgroundColor of me to "0,0,0"
   set the foregroundColor of me to kText
   set the textFont of me to "Segoe UI"
   set the textSize of me to 12
   -- the top: the name in vector letters, the preview
   Ent.Line "Ent.Name", "255,255,255"
   Ent.Line "Ent.Rule", kGlowYellow
   set the points of graphic "Ent.Rule" to "0,36" & return & "600,36" & return & return & "0,150" & return & "600,150"
   Ent.GlowYellow the long id of graphic "Ent.Name"
   Ent.GlowYellow the long id of graphic "Ent.Rule"
   Ent.Line "Ent.Preview", "255,255,255"
   Ent.Button "Ent.Play", "Play", "496,48,590,72", "Ent.PlayPick", empty
   Ent.Label "Ent.State", "440,78,594,96", empty, kDim, "right", empty
   -- the list
   Ent.List
   -- the tabs (drawn: the house rule, the native ones are grey on white whatever their colours)
   put 190 into x
   repeat for each item tKey in "Action,Effects,Object,Shape,?"
      Ent.Button "Ent.Tab_" & tKey, tKey, x & ",154," & (x + 78) & ",178", "Ent.TabPick", empty
      add 81 to x
   end repeat
   repeat for each item tKey in "Action,Effects,Object,Shape,Help"
      create group ("Ent.Page_" & tKey)
      set the visible of group ("Ent.Page_" & tKey) to false
   end repeat
   Ent.Facts "Action"
   Ent.Facts "Help"
   -- the Effects page: the six effects, how this one stands, its settings
   put 0 into i
   repeat for each item tE in Effect.Names()
      put 190 + (i mod 3) * 136 into x
      put 188 + (i div 3) * 28 into tY
      Ent.Button "Ent.Fx_" & tE, Ent.Words(tE), x & comma & tY & comma & (x + 130) & comma & (tY + 24), "Ent.EffectPick", "Effects"
      add 1 to i
   end repeat
   Ent.Button "Ent.Set_on", "On", "190,250,270,274", "Ent.StatePick", "Effects"
   Ent.Button "Ent.Set_off", "Off", "274,250,354,274", "Ent.StatePick", "Effects"
   Ent.Button "Ent.Set_as", "Not set", "358,250,592,274", "Ent.StatePick", "Effects"
   put 284 into tY
   repeat for each item tKey in kRows & ",level"
      if tKey is "level" then put 284 into tY      -- See-through has this one row only
      Ent.Row tKey, tY
      add 28 to tY
   end repeat
   Ent.ScriptBox "Effects", empty
   Ent.Button "Ent.Reset", "Reset this game's effects", "394,588,592,612", "Ent.ResetPick", "Effects"
   Ent.ObjectPage
   Ent.ShapePage
   unlock screen
   unlock messages
   if tWas is not empty and there is a stack tWas then set the defaultStack to tWas
   Ent.ShowTab "Effects"
   Ent.Refresh
   Ent.Tick
end Ent.Build

-- the bottom of the Effects, the Object and the Shape page: the script lines, Copy, Take all off. pMark: after the names ("_object")
command Ent.ScriptBox pPage, pMark
   local tName
   Ent.Label "Ent.ScriptTitle" & pMark, "190,512,400,530", "The same from a script:", kDim, "left", pPage
   put "Ent.Script" & pMark into tName
   Ent.Field tName, "190,530,520,578", pPage
   set the lockText of field tName to true
   set the textFont of field tName to "Courier New"
   set the textSize of field tName to 11
   Ent.Button "Ent.Copy" & pMark, "Copy", "526,530,592,554", "Ent.CopyPick", pPage
   Ent.Button "Ent.Clear" & pMark, "Take all off this one", "190,588,386,612", "Ent.ClearPick", pPage
end Ent.ScriptBox

-- the Object page: the properties of the graphic it is drawn with, in the owner's order. Each has an x, seen only when it is set on
-- this one itself: a click takes it off again
command Ent.ObjectPage
   local tItem, tName, x, tY
   Ent.Label "Ent.ObWord_name", "190,188,268,210", "Name", kText, "right", "Object"
   Ent.Field "Ent.Ob_name", "274,188,592,210", "Object"
   Ent.Label "Ent.ObWord_label", "190,214,268,236", "Label", kText, "right", "Object"
   Ent.Field "Ent.Ob_label", "274,214,568,236", "Object"
   Ent.Label "Ent.ObWord_lineSize", "190,298,268,320", "Line size", kText, "right", "Object"
   Ent.Field "Ent.Ob_lineSize", "274,298,322,320", "Object"
   Ent.Label "Ent.ObWord_dashes", "190,326,268,348", "Dashes", kText, "right", "Object"
   Ent.Field "Ent.Ob_dashes", "274,326,354,348", "Object"
   Ent.Label "Ent.ObHint", "360,326,568,348", "drawn, not drawn: 8,4", kDim, "left", "Object"
   Ent.Label "Ent.ObWord_points", "190,354,268,376", "Points", kText, "right", "Object"
   Ent.Field "Ent.Ob_points", "274,354,592,400", "Object"
   Ent.Label "Ent.ObWord_markerLineSize", "190,432,268,454", "Marker line", kText, "right", "Object"
   Ent.Field "Ent.Ob_markerLineSize", "274,432,322,454", "Object"
   Ent.Label "Ent.ObWord_markerSize", "190,460,268,482", "Marker size", kText, "right", "Object"
   Ent.Field "Ent.Ob_markerSize", "274,460,322,482", "Object"
   Ent.Label "Ent.ObWord_markerShape", "190,488,268,510", "Shape", kText, "right", "Object"
   Ent.Field "Ent.Ob_markerShape", "404,488,568,510", "Object"
   repeat for each item tItem in "name,label,lineSize,dashes,points,markerLineSize,markerSize,markerShape"
      put "Ent.Ob_" & tItem into tName
      set the autoTab of field tName to false
      if tItem is among the items of "name,points" then
         -- made by the game: shown, dimmed and locked
         set the lockText of field tName to true
         set the traversalOn of field tName to false
         set the foregroundColor of field tName to kDim
         set the toolTip of field tName to "Made by the game: it can't be changed here"
      else
         Ent.TypedField tName, "Ent.ObTyped", tItem
      end if
      if tItem is not "points" then
         set the dontWrap of field tName to true
         set the topMargin of field tName to 7
      end if
   end repeat
   set the textSize of field "Ent.Ob_points" to 11
   set the vScrollbar of field "Ent.Ob_points" to true
   set the toolTip of field "Ent.Ob_markerShape" to "A name, or points of your own: -1,0 0,-1 1,0   ( / lifts the pen)"
   -- the shapes there are, drawn; points of one's own go into the field beside them
   put 274 into x
   repeat for each item tItem in kShapes
      Ent.ShapeButton tItem, x, 488
      add 25 to x
   end repeat
   repeat for each item tItem in "lineSize,markerLineSize,markerSize"
      Ent.Slider "Ent.ObSlider_" & tItem, "328," & the top of field ("Ent.Ob_" & tItem) & ",568," & the bottom of field ("Ent.Ob_" & tItem), Ent.ObMost(tItem), "Object", "Ent.ObSlide", "Ent.ObKeep", tItem
   end repeat
   repeat for each line tItem in "visible 190 242" & return & "disabled 326 242" & return & "showName 462 242" & return & "antialiased 190 270" & return & "startArrow 326 270" & return & \
         "endArrow 462 270" & return & "markerDrawn 190 404" & return & "markerFilled 326 404"
      Ent.Check word 1 of tItem, word 2 of tItem, word 3 of tItem
   end repeat
   repeat for each item tItem in "label,lineSize,dashes,markerLineSize,markerSize,markerShape"
      Ent.Button "Ent.ObOff_" & tItem, "x", "574," & (the top of field ("Ent.Ob_" & tItem) + 2) & ",592," & (the bottom of field ("Ent.Ob_" & tItem) - 2), "Ent.ObOffPick", "Object"
   end repeat
   repeat for each item tItem in Ent.ObProps()
      set the topMargin of field ("Ent.ObOff_" & tItem) to 4
      set the toolTip of field ("Ent.ObOff_" & tItem) to "Set on this one: a click takes it off"
      set the visible of field ("Ent.ObOff_" & tItem) to false
   end repeat
   Ent.ScriptBox "Object", "_object"
   set the vScrollbar of field "Ent.Script_object" to true      -- a line for each property
   Ent.Button "Ent.Reset_object", "Reset all Object settings", "394,588,592,612", "Ent.ResetPick", "Object"
end Ent.ObjectPage

-- the Shape page: what a whole kind is drawn with. Three sources, one at a time; the game's own with "Take all off this one"
command Ent.ShapePage
   local tItem, i
   put empty into sDraft
   put empty into sAuto
   put empty into sShapeOf
   put "made" into sSource
   put "Vehicles" into sGroup
   put "box" into sSimple
   Ent.Label "Ent.ShapeNow", "190,186,592,206", empty, kText, "left", "Shape"
   Ent.Label "Ent.ShapeNote", "190,206,592,242", empty, kGlowYellow, "left", "Shape"
   set the dontWrap of field "Ent.ShapeNote" to false
   set the topMargin of field "Ent.ShapeNote" to 3
   Ent.Button "Ent.Source_made", "Made models", "190,246,320,270", "Ent.SourcePick", "Shape"
   Ent.Button "Ent.Source_simple", "Simple shapes", "326,246,456,270", "Ent.SourcePick", "Shape"
   Ent.Button "Ent.Source_script", "Own script", "462,246,592,270", "Ent.SourcePick", "Shape"
   Ent.PickList "Ent.ShapeGroups", "190,276,346,508", "Ent.GroupPick"
   Ent.PickList "Ent.ShapeNames", "352,276,592,508", "Ent.NamePick"
   Ent.PickList "Ent.ShapeSimple", "190,276,346,372", "Ent.SimplePick"
   set the text of field "Ent.ShapeSimple" to "box" & return & "prism" & return & "pyramid" & return & "sphere"
   repeat with i = 1 to 3
      Ent.Label "Ent.ShapeWord_" & i, "352," & (248 + i * 28) & ",436," & (270 + i * 28), empty, kText, "right", "Shape"
      Ent.Field "Ent.ShapeNumber_" & i, "442," & (248 + i * 28) & ",502," & (270 + i * 28), "Shape"
      set the dontWrap of field ("Ent.ShapeNumber_" & i) to true
      set the autoTab of field ("Ent.ShapeNumber_" & i) to false
      set the topMargin of field ("Ent.ShapeNumber_" & i) to 7
      Ent.TypedField "Ent.ShapeNumber_" & i, "Ent.NumberTyped", i
   end repeat
   Ent.Label "Ent.ShapeHint", "352,360,592,382", "Only the proportions count: the size is the game's.", kDim, "left", "Shape"
   -- typed into like an editor: Return is a new line, so not Ent.TypedField
   Ent.Field "Ent.ShapeScript", "190,276,592,480", "Shape"
   set the textFont of field "Ent.ShapeScript" to "Courier New"
   set the textSize of field "Ent.ShapeScript" to 11
   set the dontWrap of field "Ent.ShapeScript" to true
   set the vScrollbar of field "Ent.ShapeScript" to true
   set the autoTab of field "Ent.ShapeScript" to false
   set the script of field "Ent.ShapeScript" to "on openField" & return & "   Ent.Typing true" & return & "end openField" & return & \
         "on closeField" & return & "   Ent.Typing false" & return & "end closeField" & return & "on exitField" & return & "   Ent.Typing false" & return & "end exitField"
   Ent.Button "Ent.ShapeUse", "Use this script", "190,484,320,508", "Ent.ScriptPick", "Shape"
   Ent.Label "Ent.ShapeScriptHint", "326,484,592,508", "Runs when you click; saved, at each start", kDim, "left", "Shape"
   Ent.ScriptBox "Shape", "_shape"
   set the vScrollbar of field "Ent.Script_shape" to true      -- an own script is a line for each of its lines
   set the text of field "Ent.Clear_shape" to "The game's own shape"
   Ent.Button "Ent.Reset_shape", "Reset all shapes", "394,588,592,612", "Ent.ResetPick", "Shape"
end Ent.ShapePage

command Ent.PickList pName, pRect, pDoes
   Ent.Field pName, pRect, "Shape"
   set the lockText of field pName to true
   set the listBehavior of field pName to true
   set the autoHilite of field pName to true
   set the traversalOn of field pName to false
   set the dontWrap of field pName to true
   set the vScrollbar of field pName to true
   set the hiliteColor of field pName to kPink      -- as Ent.List: dark words on blue are hard to read
   set the script of field pName to "on mouseDown" & return & "end mouseDown" & return & "on mouseUp" & return & "   " & pDoes && "the hilitedText of me" & return & "end mouseUp"
end Ent.PickList

-- the properties with a control. Not opaque (the owner, 18 Dec: left out for now, objects of one color are drawn together in one
-- graphic); Entity.SetGraphic still takes it
function Ent.ObProps
   local tP, tOut
   set the itemDelimiter to comma
   repeat for each item tP in Graphic.Names()
      if tP is not "opaque" then put tP & comma after tOut
   end repeat
   return char 1 to -2 of tOut
end Ent.ObProps

-- the far end of a slider (a bigger number can be typed)
function Ent.ObMost pProp
   if pProp is "markerSize" then return 60
   return 20
end Ent.ObMost

-- a marker shape to click: a small button with the shape drawn on it
command Ent.ShapeButton pShape, pLeft, pTop
   local tG, tDoes, tPts, tLine, tOut
   Ent.Button "Ent.Shape_" & pShape, empty, pLeft & comma & pTop & comma & (pLeft + 22) & comma & (pTop + 22), "Ent.ShapePick", "Object"
   set the toolTip of field ("Ent.Shape_" & pShape) to pShape
   put "Ent.ShapeLine_" & pShape into tG
   Ent.Template "graphic", kBack, "255,255,255"
   create graphic tG in group "Ent.Page_Object"
   reset the templateGraphic
   set the style of graphic tG to "line"
   set the antialiased of graphic tG to true
   put "on mouseDown" & return & "end mouseDown" & return & "on mouseUp" & return & "   Ent.ShapePick " & quote & pShape & quote & return & "end mouseUp" into tDoes
   set the script of graphic tG to tDoes
   put Graphic.Marker(pShape, 10) into tPts
   set the itemDelimiter to comma
   repeat for each line tLine in tPts
      if tLine is not empty then put (item 1 of tLine + pLeft + 11) & comma & (item 2 of tLine + pTop + 11) into tLine
      put tLine & return after tOut
   end repeat
   set the points of graphic tG to tOut
end Ent.ShapeButton

-- a checkbox (drawn, so its tick shows on the dark page): a box, its tick, its word, and its x
command Ent.Check pKey, pLeft, pTop
   local tDoes, tTick
   put "on mouseDown" & return & "end mouseDown" & return & "on mouseUp" & return & "   Ent.CheckPick " & quote & pKey & quote & return & "end mouseUp" into tDoes
   Ent.Button "Ent.ObCheck_" & pKey, empty, pLeft & comma & (pTop + 3) & comma & (pLeft + 16) & comma & (pTop + 19), "Ent.CheckPick", "Object"
   Ent.Label "Ent.ObWord_" & pKey, (pLeft + 18) & comma & pTop & comma & (pLeft + 108) & comma & (pTop + 22), Ent.Words(pKey), kText, "left", "Object"
   set the script of field ("Ent.ObWord_" & pKey) to tDoes
   put "Ent.ObTick_" & pKey into tTick
   Ent.Template "graphic", kLit, "255,255,255"
   create graphic tTick in group "Ent.Page_Object"
   reset the templateGraphic
   set the style of graphic tTick to "line"
   set the lineSize of graphic tTick to 2
   set the antialiased of graphic tTick to true
   set the points of graphic tTick to (pLeft + 4) & comma & (pTop + 11) & return & (pLeft + 7) & comma & (pTop + 14) & return & (pLeft + 12) & comma & (pTop + 7)
   set the script of graphic tTick to tDoes
   Ent.Button "Ent.ObOff_" & pKey, "x", (pLeft + 110) & comma & (pTop + 2) & comma & (pLeft + 128) & comma & (pTop + 20), "Ent.ObOffPick", "Object"
end Ent.Check

-- a field for typing: what was typed goes to pDoes with pKey when it is left or Return is pressed; the game waits meanwhile
command Ent.TypedField pName, pDoes, pKey
   local tSend
   put "   " & pDoes && quote & pKey & quote & ", the text of me" & return into tSend
   set the script of field pName to "on openField" & return & "   Ent.Typing true" & return & "end openField" & return & \
         "on closeField" & return & tSend & "end closeField" & return & \
         "on exitField" & return & tSend & "end exitField" & return & \
         "on returnInField" & return & "   focus on nothing" & return & "end returnInField" & return & \
         "on enterInField" & return & "   focus on nothing" & return & "end enterInField"
end Ent.TypedField

-- every step is drawn (pDoes); it is kept (written to the disk) when the slider is let go (pKeeps)
command Ent.Slider pName, pRect, pMost, pPage, pDoes, pKeeps, pKey
   local tKeep
   put "   " & pKeeps && quote & pKey & quote & return into tKeep
   Ent.Template "scrollbar", kPage, kText
   create scrollbar pName in group ("Ent.Page_" & pPage)
   reset the templateScrollbar
   set the style of scrollbar pName to "scale"
   set the showValue of scrollbar pName to false
   set the rect of scrollbar pName to pRect
   set the startValue of scrollbar pName to 0
   set the endValue of scrollbar pName to pMost
   set the thumbPosition of scrollbar pName to 0
   set the traversalOn of scrollbar pName to false
   set the script of scrollbar pName to "on scrollbarDrag pNew" & return & "   " & pDoes && quote & pKey & quote & ", pNew" & return & "end scrollbarDrag" & return & \
         "on mouseUp" & return & tKeep & "end mouseUp" & return & "on mouseRelease" & return & tKeep & "end mouseRelease"
end Ent.Slider

-- colours go on the template before a control is made (the house rule), so nothing is ever grey on white
command Ent.Template pKind, pBack, pInk
   switch pKind
      case "field"
         reset the templateField
         set the backgroundColor of the templateField to pBack
         set the foregroundColor of the templateField to pInk
         set the borderColor of the templateField to "90,78,115"
         set the hiliteColor of the templateField to kLit
         set the threeD of the templateField to false
         set the showFocusBorder of the templateField to false
         break
      case "graphic"
         reset the templateGraphic
         set the foregroundColor of the templateGraphic to pInk
         set the backgroundColor of the templateGraphic to pBack
         break
      case "scrollbar"
         reset the templateScrollbar
         set the backgroundColor of the templateScrollbar to pBack
         set the foregroundColor of the templateScrollbar to pInk
         break
   end switch
end Ent.Template

command Ent.Line pName, pInk
   Ent.Template "graphic", "0,0,0", pInk
   create graphic pName
   reset the templateGraphic
   set the style of graphic pName to "polygon"
   set the filled of graphic pName to false
   set the lineSize of graphic pName to 1
   set the antialiased of graphic pName to true
end Ent.Line

command Ent.GlowYellow pG
   local tA
   put kGlowYellow into tA["color"]
   put "normal" into tA["blendMode"]
   put 255 into tA["opacity"]
   put "box3pass" into tA["filter"]
   put 3 into tA["size"]
   put 0 into tA["spread"]
   set the outerGlow of pG to tA
end Ent.GlowYellow

-- a drawn button: a locked field. A click sends pDoes to this window with the button's name after "_"
command Ent.Button pName, pText, pRect, pDoes, pPage
   Ent.Field pName, pRect, pPage
   set the lockText of field pName to true
   set the traversalOn of field pName to false
   set the dontWrap of field pName to true
   set the textAlign of field pName to "center"
   set the text of field pName to pText
   set the topMargin of field pName to 8
   set the script of field pName to "on mouseDown" & return & "end mouseDown" & return & "on mouseUp" & return & \
         "   " & pDoes && "char (offset(" & quote & "_" & quote & ", the short name of me) + 1) to -1 of the short name of me" & return & "end mouseUp"
end Ent.Button

command Ent.Field pName, pRect, pPage
   Ent.Template "field", kBack, kText
   if pPage is empty then
      create field pName
   else
      create field pName in group ("Ent.Page_" & pPage)
   end if
   reset the templateField
   set the rect of field pName to pRect
   set the borderWidth of field pName to 1
   set the textSize of field pName to 12
end Ent.Field

command Ent.Label pName, pRect, pText, pInk, pAlign, pPage
   Ent.Field pName, pRect, pPage
   set the lockText of field pName to true
   set the traversalOn of field pName to false
   set the opaque of field pName to false
   set the showBorder of field pName to false
   set the foregroundColor of field pName to pInk
   set the textAlign of field pName to pAlign
   set the dontWrap of field pName to true
   set the topMargin of field pName to 7
   set the text of field pName to pText
end Ent.Label

command Ent.List
   Ent.Field "Ent.List", "4,154,182,612", empty
   set the foregroundColor of field "Ent.List" to kPink
   set the hiliteColor of field "Ent.List" to kPink      -- the picked line: dark words on pink (dark on blue was hard to read)
   set the textStyle of field "Ent.List" to "bold"
   set the lockText of field "Ent.List" to true
   set the listBehavior of field "Ent.List" to true
   set the autoHilite of field "Ent.List" to true
   set the traversalOn of field "Ent.List" to false
   set the dontWrap of field "Ent.List" to true
   set the vScrollbar of field "Ent.List" to true
   set the script of field "Ent.List" to "on mouseUp" & return & "   Ent.ListPick the hilitedLine of me" & return & "end mouseUp"
end Ent.List

-- a page that only tells: Action, Shape, ?
command Ent.Facts pPage
   Ent.Field "Ent.Facts_" & pPage, "190,188,592,612", pPage
   set the lockText of field ("Ent.Facts_" & pPage) to true
   set the traversalOn of field ("Ent.Facts_" & pPage) to false
   set the tabStops of field ("Ent.Facts_" & pPage) to 130
end Ent.Facts

-- a row of settings: its name, then the swatches, the choices, or a number with its slider
command Ent.Row pKey, pTop
   local x, i, tItem, tName, tList
   Ent.Label "Ent.Word_" & pKey, "190," & pTop & ",268," & (pTop + 22), Ent.Words(pKey), kText, "right", "Effects"
   switch pKey
      case "color"
         put 274 into x
         put 0 into i
         repeat for each item tItem in kSwatches
            add 1 to i
            put "Ent.Swatch_" & i into tName
            Ent.Button tName, empty, x & comma & (pTop + 2) & comma & (x + 20) & comma & (pTop + 22), "Ent.SwatchPick", "Effects"
            replace ";" with comma in tItem
            set the uColor of field tName to tItem
            set the textSize of field tName to 10
            set the toolTip of field tName to "This color"
            if tItem is "own" then
               set the text of field tName to "="
               set the toolTip of field tName to "The line's own color"
            else if tItem is "half" then
               set the text of field tName to numToCodepoint(189)
               set the toolTip of field tName to "The line's own color at half light"
            else
               set the backgroundColor of field tName to tItem
            end if
            add 23 to x
         end repeat
         Ent.Button "Ent.More", "Other...", x + 2 & comma & (pTop + 1) & ",592," & (pTop + 23), "Ent.MorePick", "Effects"
         exit Ent.Row
      case "blendMode"
         put "normal,multiply,colorDodge" into tList
         break
      case "filter"
         put "gaussian,box1pass,box2pass,box3pass" into tList
         break
   end switch
   if tList is not empty then
      put 274 into x
      put 318 div the number of items of tList into i
      repeat for each item tItem in tList
         Ent.Button "Ent.Choice_" & tItem, tItem, x & comma & pTop & comma & (x + i - 3) & comma & (pTop + 22), "Ent.ChoicePick", "Effects"
         set the uKey of field ("Ent.Choice_" & tItem) to pKey
         add i to x
      end repeat
      exit Ent.Row
   end if
   put "Ent.Number_" & pKey into tName
   Ent.Field tName, "274," & pTop & ",322," & (pTop + 22), "Effects"
   set the dontWrap of field tName to true
   set the autoTab of field tName to false
   set the topMargin of field tName to 7
   Ent.TypedField tName, "Ent.Typed", pKey
   Ent.Slider "Ent.Slider_" & pKey, "328," & pTop & ",592," & (pTop + 22), Ent.Most(pKey), "Effects", "Ent.Slide", "Ent.Keep", pKey
end Ent.Row

-- the far end of a slider: where the eye still sees a difference (a bigger number can be typed, up to LiveCode's 255)
function Ent.Most pKey
   switch pKey
      case "opacity"
         return 255
      case "angle"
         return 360
      case "level"
         return 100
   end switch
   return 60
end Ent.Most

function Ent.Words pName
   switch pName
      case "outerGlow"
         return "Outer glow"
      case "innerGlow"
         return "Inner glow"
      case "colorOverlay"
         return "Color overlay"
      case "innerShadow"
         return "Inner shadow"
      case "dropShadow"
         return "Drop shadow"
      case "blendLevel"
      case "level"
         return "See-through"
      case "blendMode"
         return "Blend"
      case "showName"
         return "Show name"
      case "startArrow"
         return "Start arrow"
      case "endArrow"
         return "End arrow"
      case "markerDrawn"
         return "Marker drawn"
      case "markerFilled"
         return "Marker filled"
   end switch
   return toUpper(char 1 of pName) & char 2 to -1 of pName
end Ent.Words

-------------------------------------------------------------------- asking the game

function Ent.Ask pWhat, pParam
   if there is not a stack (Ent.PlayerName()) then return empty
   dispatch function pWhat to sPlayer with pParam
   return the result
end Ent.Ask

-- everything set anywhere, as one text (the list's marks and the settings are redrawn when it changes, e.g. from the console)
function Ent.EffectState
   global gEntityFxN
   return gEntityFxN
end Ent.EffectState

-- four times a second: objects come and go, the console or the game's script may change an effect
on Ent.Tick
   local tErr
   put empty into sTick
   if there is not a stack (Ent.PlayerName()) then
      close me
      exit Ent.Tick
   end if
   try
      if gEntTyping is not true and the mouse is up then Ent.Refresh
   catch tErr
      dispatch "Player.LogError" to sPlayer with tErr, "the Entity Editor"
   end try
   send "Ent.Tick" to me in 250 milliseconds
   put the result into sTick
end Ent.Tick

on Ent.Refresh
   local tKinds, tState
   put Ent.Ask("Player.FxKinds") into tKinds
   put sWho & return & the keys of sOpen & return & tKinds & return & Ent.EffectState() & return & Ent.OpenIds() & return & Ent.SwapState(tKinds) into tState
   if tState is not sSeen then
      put tState into sSeen
      Ent.FillList tKinds
      Ent.Show
   else if sTab is "Action" then
      Ent.ShowFacts
   else if sTab is "Object" then
      Ent.ShowPoints
   end if
   put "the game stands still" into tState
   if bPaused is true then
      Ent.Say "Ent.Play", "Play"
   else
      Ent.Say "Ent.Play", "Hold still"
      put "the game plays" into tState
   end if
   if the milliseconds > sTold + 0 then Ent.Say "Ent.State", tState
end Ent.Refresh

-- a message where the state shows, for three seconds
command Ent.Tell pText
   put the milliseconds + 3000 into sTold
   Ent.Say "Ent.State", pText
end Ent.Tell

command Ent.Say pField, pText
   if the text of field pField of me is not pText then set the text of field pField of me to pText
end Ent.Say

-- the objects of the opened kinds, so a new one shows in the list
function Ent.OpenIds
   local tKind, tOut
   repeat for each key tKind in sOpen
      put tKind & ":" & Ent.Ask("Player.FxObjects", tKind) & return after tOut
   end repeat
   return tOut
end Ent.OpenIds

-- the kinds the game swapped itself so far
function Ent.SwapState pKinds
   local tLine, tOut
   set the itemDelimiter to tab
   repeat for each line tLine in pKinds
      if Shape.Swaps(item 1 of tLine) then put item 1 of tLine & return after tOut
   end repeat
   return tOut
end Ent.SwapState

command Ent.FillList pKinds
   local tText, tLine, tKind, tId, tLit, tN, i, tScroll
   put empty into sLines
   put 0 into tN
   set the itemDelimiter to tab
   repeat for each line tLine in pKinds
      add item 2 of tLine to tN
   end repeat
   put Ent.Mark("all") & "ALL OBJECTS (" & tN & ")" & return into tText
   put "all" & return into sLines
   repeat for each line tLine in pKinds
      put item 1 of tLine into tKind
      put Ent.Mark("kind:" & tKind) & tKind && "(" & item 2 of tLine & ")" after tText
      if Shape.Swaps(tKind) then put " ~" after tText
      put return after tText
      put "kind:" & tKind & return after sLines
      if sOpen[tKind] is not true then next repeat
      repeat for each line tId in Ent.Ask("Player.FxObjects", tKind)
         put "    " & Ent.Mark("object:" & tId) & tId & return after tText
         put "object:" & tId & return after sLines
      end repeat
   end repeat
   put Ent.Mark("words") & "WORDS" & return & Ent.Mark("shots") & "SHOTS" & return & Ent.Mark("particles") & "PARTICLES" after tText
   put "words" & return & "shots" & return & "particles" after sLines
   -- the one picked is gone (shot down): its kind, else everyone
   put Ent.LineOf(sWho) into tLit
   if tLit is 0 then
      put "all" into sWho
      put 1 into tLit
   end if
   put the vScroll of field "Ent.List" of me into tScroll
   lock screen
   set the text of field "Ent.List" of me to tText
   set the hilitedLine of field "Ent.List" of me to tLit
   set the vScroll of field "Ent.List" of me to tScroll
   unlock screen
end Ent.FillList

function Ent.LineOf pWho
   local i, tLine
   put 0 into i
   repeat for each line tLine in sLines
      add 1 to i
      if tLine is pWho then return i
   end repeat
   return 0
end Ent.LineOf

-- "* " before the ones with something set on themselves
function Ent.Mark pWho
   local tE
   set the itemDelimiter to comma
   repeat for each item tE in Effect.Names()
      if Entity.GetEffect(pWho, tE) is not empty then return "* "
   end repeat
   repeat for each item tE in Graphic.Names()
      if Entity.GetGraphic(pWho, tE) is not empty then return "* "
   end repeat
   if Entity.GetShape(pWho) is not empty then return "* "
   return empty
end Ent.Mark

-------------------------------------------------------------------- showing

command Ent.Show
   lock screen
   Ent.ShowTop
   if sTab is "Effects" then
      Ent.ShowEffect
   else if sTab is "Object" then
      Ent.ShowObject
   else if sTab is "Shape" then
      Ent.ShowShape
   else
      Ent.ShowFacts
   end if
   unlock screen
end Ent.Show

function Ent.Title
   if sWho is "all" then return "ALL OBJECTS"
   if sWho begins with "kind:" then return char 6 to -1 of sWho
   if sWho begins with "object:" then return char 8 to -1 of sWho
   return toUpper(sWho)
end Ent.Title

-- the object that stands for the picked line in the preview: itself, or the first of its kind; empty: none
function Ent.Sample
   local tKinds
   if sWho begins with "object:" then return char 8 to -1 of sWho
   if sWho begins with "kind:" then return line 1 of Ent.Ask("Player.FxObjects", char 6 to -1 of sWho)
   if sWho is "all" then
      put Ent.Ask("Player.FxKinds") into tKinds
      set the itemDelimiter to tab
      if tKinds is not empty then return line 1 of Ent.Ask("Player.FxObjects", item 1 of line 1 of tKinds)
   end if
   return empty
end Ent.Sample

-- the name in the engine's vector letters, and the mesh with the very effects the game draws it with (the player's own styling)
command Ent.ShowTop
   local tPts, tId, tKey, tSize, tE, tV, tNow
   put min(18, 560 / (6 * max(1, the number of chars of Ent.Title())) * 6) into tSize
   put VectorText.Points(Ent.Title(), 300 - the number of chars of Ent.Title() * tSize / 2, 18 - tSize / 2, tSize) into tPts
   if the points of graphic "Ent.Name" of me is not tPts then set the points of graphic "Ent.Name" of me to tPts
   put Ent.Sample() into tId
   put Ent.Ask("Player.FxColor", tId) into tKey
   set the itemDelimiter to comma
   repeat for each item tE in Effect.Names()
      put Entity.ShownEffect(sWho, tE) into tV
      if tV is not empty then put "|" & tE & ":" & tV after tKey
   end repeat
   -- hidden in the game, it still shows here
   put Graphic.Sig(sWho, true) into tV
   if tV is not empty then put "|" & tV & "|id:" & Ent.NameShown(tId) after tKey
   put Vibe.Mesh(Entity.Get(tId, "mesh")) into tV
   put sWho & return & tId & return & tKey & return & tV["count"] && tV["edgeCount"] & return & Entity.GetShape("kind:" & Entity.Get(tId, "mesh")) into tNow
   if tNow is sPreviewed then exit Ent.ShowTop
   put tNow into sPreviewed
   dispatch "Player.FxStyle" to sPlayer with the long id of graphic "Ent.Preview" of me, tKey
   set the points of graphic "Ent.Preview" of me to Ent.PreviewPoints(tId)
end Ent.ShowTop

function Ent.PreviewPoints pId
   local tMesh, tS, tC, tSP, tCP, i, x, y, z, u, v, tX, tY, tOut, k, tL, tR, tT, tB
   if sWho is "words" then return VectorText.Points("SCORE 100", 246, 84, 20)
   if sWho is "shots" then return "200,128" & return & "392,62" & return & return & "208,134" & return & "400,68"
   if sWho is "particles" then
      repeat with i = 0 to 11
         put round(300 + cos(i * 0.5236) * 14) & comma & round(93 + sin(i * 0.5236) * 12) & return & round(300 + cos(i * 0.5236) * (26 + i mod 3 * 9)) & comma & round(93 + sin(i * 0.5236) * (22 + i mod 3 * 7)) & return & return after tOut
      end repeat
      return tOut
   end if
   if pId is empty then return empty
   put Vibe.Mesh(Entity.Get(pId, "mesh")) into tMesh
   if tMesh["count"] is not a number or tMesh["count"] < 2 then return empty
   -- turned a little and seen from a little above, made to fit
   put sin(0.6) into tS
   put cos(0.6) into tC
   put sin(0.35) into tSP
   put cos(0.35) into tCP
   repeat with i = 1 to tMesh["count"]
      put tMesh["vx"][i] into x
      put tMesh["vy"][i] into y
      put tMesh["vz"][i] into z
      put x * tC + z * tS into u
      put y * tCP + (z * tC - x * tS) * tSP * -1 into v
      put u into tX[i]
      put v into tY[i]
      if i > tMesh["shown"] and tMesh["shown"] is a number then next repeat      -- only there to be hit (Entity.SetShape)
      if i is 1 then
         put u into tL
         put u into tR
         put v into tT
         put v into tB
      end if
      put min(tL, u) into tL
      put max(tR, u) into tR
      put min(tT, v) into tT
      put max(tB, v) into tB
   end repeat
   put min(200 / max(0.001, tR - tL), 84 / max(0.001, tB - tT)) into k
   repeat with i = 1 to min(4000, tMesh["edgeCount"])
      put tMesh["ea"][i] into x
      put tMesh["eb"][i] into y
      put round(300 + (tX[x] - (tL + tR) / 2) * k) & comma & round(93 + (tY[x] - (tT + tB) / 2) * k) & return & \
            round(300 + (tX[y] - (tL + tR) / 2) * k) & comma & round(93 + (tY[y] - (tT + tB) / 2) * k) & return & return after tOut
   end repeat
   return tOut
end Ent.PreviewPoints

command Ent.Lit pField, pOn
   local tBack
   if pOn then
      put kLit into tBack
   else
      put kBack into tBack
   end if
   if the backgroundColor of field pField of me is not tBack then set the backgroundColor of field pField of me to tBack
end Ent.Lit

on Ent.ShowTab pTab
   local tT, tPage
   put pTab into sTab
   lock screen
   repeat for each item tT in "Action,Effects,Object,Shape,?"
      put tT into tPage
      if tT is "?" then put "Help" into tPage
      set the visible of group ("Ent.Page_" & tPage) of me to (tT is pTab)
      Ent.Lit "Ent.Tab_" & tT, (tT is pTab)
   end repeat
   Ent.Show
   unlock screen
end Ent.ShowTab

-- the Effects page: which effects count here, how the picked one stands, its settings
command Ent.ShowEffect
   local tE, tOwn, tShown, tA, tKey, tHas, i, tText, tStandard
   set the itemDelimiter to comma
   repeat for each item tE in Effect.Names()
      put Ent.Words(tE) into tText
      if Entity.ShownEffect(sWho, tE) is not empty then put tText && numToCodepoint(8226) into tText      -- a dot: it is on
      Ent.Say "Ent.Fx_" & tE, tText
      Ent.Lit "Ent.Fx_" & tE, (tE is sEffect)
   end repeat
   put Entity.GetEffect(sWho, sEffect) into tOwn
   put Entity.ShownEffect(sWho, sEffect) into tShown
   Ent.Lit "Ent.Set_on", (tOwn is not empty and tOwn is not "off")
   Ent.Lit "Ent.Set_off", (tOwn is "off")
   Ent.Lit "Ent.Set_as", (tOwn is empty)
   Ent.Say "Ent.Set_as", Ent.NotSetWords(tShown)
   -- the settings that count now; with none, the standard ones (what On would give)
   put tShown into tText
   if tText is empty then put Effect.Standard(sEffect) into tText
   put Effect.Array(tText) into tA
   put Effect.Array(Effect.Standard(sEffect)) into tStandard
   put true into sFilling
   repeat for each item tKey in kRows & ",level"
      put (tStandard[tKey] is not empty) into tHas
      Ent.RowVisible tKey, tHas
      if not tHas then next repeat
      switch tKey
         case "color"
            repeat with i = 1 to the number of items of kSwatches
               set the borderColor of field ("Ent.Swatch_" & i) of me to "90,78,115"
               set the borderWidth of field ("Ent.Swatch_" & i) of me to 1
               if the uColor of field ("Ent.Swatch_" & i) of me is not tA["color"] then next repeat
               set the borderColor of field ("Ent.Swatch_" & i) of me to "255,255,255"
               set the borderWidth of field ("Ent.Swatch_" & i) of me to 3
            end repeat
            break
         case "blendMode"
            repeat for each item tE in "normal,multiply,colorDodge"
               Ent.Lit "Ent.Choice_" & tE, (tE is tA["blendMode"])
            end repeat
            break
         case "filter"
            repeat for each item tE in "gaussian,box1pass,box2pass,box3pass"
               Ent.Lit "Ent.Choice_" & tE, (tE is tA["filter"])
            end repeat
            break
         default
            Ent.Say "Ent.Number_" & tKey, tA[tKey]
            lock messages
            if round(the thumbPosition of scrollbar ("Ent.Slider_" & tKey) of me) is not min(Ent.Most(tKey), tA[tKey]) then set the thumbPosition of scrollbar ("Ent.Slider_" & tKey) of me to min(Ent.Most(tKey), tA[tKey])
            unlock messages
            break
      end switch
   end repeat
   put false into sFilling
   Ent.Say "Ent.Script", Ent.ScriptLine()
end Ent.ShowEffect

-- where the effect comes from when it is not set on this one itself
function Ent.NotSetWords pShown
   local tKind
   if sWho begins with "object:" then
      put Entity.Get(char 8 to -1 of sWho, "mesh") into tKind
      if Entity.GetEffect("kind:" & tKind, sEffect) is not empty then return "As every" && tKind
      if Entity.GetEffect("all", sEffect) is not empty then return "As all objects"
   end if
   if sWho begins with "kind:" and Entity.GetEffect("all", sEffect) is not empty then return "As all objects"
   if sEffect is "outerGlow" then return "Not set (Screen page's Glow)"
   return "Not set"
end Ent.NotSetWords

command Ent.RowVisible pKey, pOn
   local i, tItem, tName
   put "Ent.Word_" & pKey into tName
   if the visible of field tName of me is pOn then exit Ent.RowVisible
   set the visible of field tName of me to pOn
   switch pKey
      case "color"
         repeat with i = 1 to the number of items of kSwatches
            set the visible of field ("Ent.Swatch_" & i) of me to pOn
         end repeat
         set the visible of field "Ent.More" of me to pOn
         break
      case "blendMode"
         repeat for each item tItem in "normal,multiply,colorDodge"
            set the visible of field ("Ent.Choice_" & tItem) of me to pOn
         end repeat
         break
      case "filter"
         repeat for each item tItem in "gaussian,box1pass,box2pass,box3pass"
            set the visible of field ("Ent.Choice_" & tItem) of me to pOn
         end repeat
         break
      default
         set the visible of field ("Ent.Number_" & pKey) of me to pOn
         set the visible of scrollbar ("Ent.Slider_" & pKey) of me to pOn
         break
   end switch
end Ent.RowVisible

-- the line a game's script would use for what is set here
function Ent.ScriptLine
   local tText, tWho
   put Entity.GetEffect(sWho, sEffect) into tText
   put sWho into tWho
   if tText is empty then return "-- nothing set here"
   if sEffect is "blendLevel" and tText begins with "level=" then
      put char 7 to -1 of tText into tText
   else
      put quote & Ent.Short(tText) & quote into tText
   end if
   return "Entity.SetEffect" && quote & tWho & quote & "," && quote & sEffect & quote & "," && tText
end Ent.ScriptLine

-- only the settings that are not the standard ones ("on": all are), so the line stays short; Entity.SetEffect fills in the rest
function Ent.Short pText
   local tOne, tOut, tStandard
   if pText is "off" then return pText
   put Effect.Standard(sEffect) into tStandard
   set the itemDelimiter to ";"
   repeat for each item tOne in pText
      if tOne is not among the items of tStandard then put tOne & ";" after tOut
   end repeat
   if tOut is empty then return "on"
   return char 1 to -2 of tOut
end Ent.Short

-- the name the game shows with Show name: the object's own id; words, shots and particles as the player writes them
function Ent.NameShown pId
   if sWho is among the items of "words,shots,particles" then return toUpper(sWho)
   return pId
end Ent.NameShown

-- the Object page: what counts for this one; an x where it is set on this one itself
command Ent.ShowObject
   local tP, tV, tOwn
   put true into sFilling
   set the itemDelimiter to comma
   Ent.Say "Ent.Ob_name", Entity.ShownGraphic(sWho, "name")
   repeat for each item tP in Ent.ObProps()
      put Entity.ShownGraphic(sWho, tP) into tV
      put (Entity.GetGraphic(sWho, tP) is not empty) into tOwn
      if the visible of field ("Ent.ObOff_" & tP) of me is not tOwn then set the visible of field ("Ent.ObOff_" & tP) of me to tOwn
      if there is a graphic ("Ent.ObTick_" & tP) of me then
         Ent.Lit "Ent.ObCheck_" & tP, tV
         if the visible of graphic ("Ent.ObTick_" & tP) of me is not tV then set the visible of graphic ("Ent.ObTick_" & tP) of me to tV
         next repeat
      end if
      Ent.SayExactly "Ent.Ob_" & tP, tV
      if there is a scrollbar ("Ent.ObSlider_" & tP) of me then
         lock messages
         if round(the thumbPosition of scrollbar ("Ent.ObSlider_" & tP) of me) is not min(Ent.ObMost(tP), tV) then set the thumbPosition of scrollbar ("Ent.ObSlider_" & tP) of me to min(Ent.ObMost(tP), tV)
         unlock messages
      end if
   end repeat
   repeat for each item tP in kShapes
      Ent.Lit "Ent.Shape_" & tP, (tP is Entity.ShownGraphic(sWho, "markerShape"))
   end repeat
   Ent.ShowPoints
   put false into sFilling
   Ent.SayExactly "Ent.Script_object", Ent.ObjectLines()
end Ent.ShowObject

-- as Ent.Say, but "rock" over "Rock" counts as a change
command Ent.SayExactly pField, pText
   set the caseSensitive to true
   if the text of field pField of me is not pText then set the text of field pField of me to pText
end Ent.SayExactly

-- the points of its graphic on the screen now, as the game draws it: the first 200 lines
command Ent.ShowPoints
   local tPts, tN, tScroll
   if sWho is among the items of "words,shots,particles" then
      put "(no object)" into tPts
   else
      put Ent.Ask("Player.FxPoints", Ent.Sample()) into tPts
      if tPts is empty then put "(out of sight)" into tPts
      if char 1 of tPts is return then delete char 1 of tPts
      put the number of lines of tPts into tN
      if tN > 200 then put line 1 to 200 of tPts & return & "..." && (tN - 200) && "more lines" into tPts
   end if
   if the text of field "Ent.Ob_points" of me is tPts then exit Ent.ShowPoints
   put the vScroll of field "Ent.Ob_points" of me into tScroll
   set the text of field "Ent.Ob_points" of me to tPts
   set the vScroll of field "Ent.Ob_points" of me to tScroll
end Ent.ShowPoints

-- a script line for each property set on this one
function Ent.ObjectLines
   local tP, tV, tOut
   set the itemDelimiter to comma
   repeat for each item tP in Graphic.Names()
      put Entity.GetGraphic(sWho, tP) into tV
      if tV is empty then next repeat
      if tV is not a number and tV is not among the items of "true,false" or tP is "label" then put quote & tV & quote into tV
      put "Entity.SetGraphic" && quote & sWho & quote & "," && quote & tP & quote & "," && tV & return after tOut
   end repeat
   if tOut is empty then return "-- nothing set here"
   return char 1 to -2 of tOut
end Ent.ObjectLines

-- Action tells what the engine knows; it changes nothing yet
command Ent.ShowFacts
   local tId, tOut, tProp, tV
   if sTab is "?" then
      Ent.Say "Ent.Facts_Help", Ent.HelpText()
      exit Ent.ShowFacts
   end if
   put Ent.Sample() into tId
   if sWho begins with "kind:" or sWho is "all" then put "(its first:" && tId & ")" & return & return into tOut
   if tId is empty then
      Ent.Say "Ent.Facts_" & sTab, "Nothing in the game for this one now."
      exit Ent.ShowFacts
   end if
      put "Position" & tab & Ent.Round(Entity.GetPosition(tId)) & return after tOut
      put "Turned" & tab & Ent.Round(Entity.GetRotation(tId)) & return after tOut
      put "Turning" & tab & Ent.Round(Entity.GetRotationSpeed(tId)) & return after tOut
      put "Moving" & tab & Ent.Round(Entity.GetVelocity(tId)) & return after tOut
      repeat for each item tProp in "hp,ttl,group"
         put Entity.Get(tId, tProp) into tV
         if tV is empty then put "-" into tV
         put tProp & tab & tV & return after tOut
      end repeat
   put return & "Only shown for now; nothing here can be changed yet." after tOut
   Ent.Say "Ent.Facts_" & sTab, tOut
end Ent.ShowFacts

-------------------------------------------------------------------- the Shape page (Entity.SetShape)

-- the kind it is about: the picked one, or the picked object's; empty: none
function Ent.ShapeKind
   if sWho begins with "kind:" then return char 6 to -1 of sWho
   if sWho begins with "object:" then return Entity.Get(char 8 to -1 of sWho, "mesh")
   return empty
end Ent.ShapeKind

command Ent.ShowShape
   local tKind, tShape, tText, tMesh, tV, i, tChanged
   put Ent.ShapeKind() into tKind
   put Entity.GetShape("kind:" & tKind) into tShape
   -- what was being written stays with its kind
   if sShapeOf is not empty then put the text of field "Ent.ShapeScript" of me into sDraft[sShapeOf]
   put (tKind is not sShapeOf) into tChanged
   put tKind into sShapeOf
   if tKind is empty then
      Ent.Say "Ent.ShapeNow", "Pick a kind on the left, or click an object in the game."
   else
      put Vibe.Mesh(tKind) into tMesh
      put "Every" && tKind & ":" && Ent.ShapeWords(tShape) & "," && tMesh["edgeCount"] && "lines, radius" && round(tMesh["radius"], 1) into tText
      Ent.Say "Ent.ShapeNow", tText
   end if
   put empty into tText
   if tKind is not empty then
      if sSource is "script" then
         if not (tShape contains return) then
            put "Change it and click Use this script. Then ... > Save game, in the game's window, keeps it." into tText
         else if Ent.Ask("Player.DrawingSaved", tKind) is true then
            put "Your script is saved with this game: it is used at every start." into tText
         else
            put "Not saved yet: ... > Save game, in the game's window, keeps it. Else it is gone at a new level, Reset or the next start." into tText
         end if
      end if
      if Shape.Swaps(tKind) then
         put "~ Locked: this game swaps this shape itself while it plays." into tText
         -- many small things as one drawing with a point each (Dot Maze's dots): a model here would be one for all of them
         if Entity.GetGraphic("kind:" & tKind, "markerDrawn") is true then put "~ Locked: all of these are one drawing, a marker on each point. Change the marker's shape on the Object tab." into tText
         if tShape is not empty then
            put " The game's own shape (below) takes yours off." after tText
         end if
      else if tText is empty and Ent.Ask("Player.SwapsShapes") is true then
         put "This game swaps some shapes itself while it plays. They get a ~ in the list, and are locked, once it has." into tText
      end if
   end if
   Ent.Say "Ent.ShapeNote", tText
   set the toolTip of field "Ent.ShapeNote" of me to empty
   -- another kind: the source its shape is from, its own numbers
   if tChanged and tShape is not empty then
      if tShape contains return then
         put "script" into sSource
      else
         set the itemDelimiter to ":"
         if item 1 of tShape is "gen" then
            put "made" into sSource
            put item 2 of tShape into tV
            set the itemDelimiter to "/"
            put item 1 of tV into sGroup
         else
            put "simple" into sSource
            put item 1 of tShape into sSimple
         end if
      end if
   end if
   Ent.Lit "Ent.Source_made", (sSource is "made")
   Ent.Lit "Ent.Source_simple", (sSource is "simple")
   Ent.Lit "Ent.Source_script", (sSource is "script")
   Ent.ShapeParts "made", "Ent.ShapeGroups,Ent.ShapeNames"
   Ent.ShapeParts "simple", "Ent.ShapeSimple,Ent.ShapeWord_1,Ent.ShapeWord_2,Ent.ShapeWord_3,Ent.ShapeNumber_1,Ent.ShapeNumber_2,Ent.ShapeNumber_3,Ent.ShapeHint"
   Ent.ShapeParts "script", "Ent.ShapeScript,Ent.ShapeUse,Ent.ShapeScriptHint"
   switch sSource
      case "made"
         put Ent.Ask("Player.ShapeTools") into tText
         if tText is true then
            put Shape.Groups() into tText
            replace comma with return in tText
            Ent.Say "Ent.ShapeGroups", tText
            put Shape.Names(sGroup) into tText
            replace comma with return in tText
            Ent.Say "Ent.ShapeNames", tText
         else
            Ent.Say "Ent.ShapeGroups", "(the makers are not here)"
            Ent.Say "Ent.ShapeNames", empty
         end if
         Ent.HiliteText "Ent.ShapeGroups", sGroup
         put empty into tV
         if tShape begins with "gen:" & sGroup & "/" then put char (the number of chars of sGroup + 6) to -1 of tShape into tV
         Ent.HiliteText "Ent.ShapeNames", tV
         break
      case "simple"
         Ent.HiliteText "Ent.ShapeSimple", sSimple
         put Ent.SimpleNumbers(tShape) into tV
         set the itemDelimiter to comma
         repeat with i = 1 to 3
            Ent.Say "Ent.ShapeWord_" & i, toUpper(char 1 of item i of Shape.Numbers(sSimple)) & char 2 to -1 of item i of Shape.Numbers(sSimple)
            Ent.Say "Ent.ShapeNumber_" & i, item i of tV
         end repeat
         break
   end switch
   -- the script field: what was written for this kind, else its shape now as a script
   if tKind is not empty then
      if sDraft[tKind] is empty or sDraft[tKind] is sAuto[tKind] then
         -- nothing set: the user's last script for this kind, or the game's own drawing script, to change
         if tShape is empty then
            put Ent.Ask("Player.DrawingText", tKind) into sAuto[tKind]
         else
            put empty into sAuto[tKind]
         end if
         if sAuto[tKind] is empty then put Ent.AsScript(tShape) into sAuto[tKind]
         put sAuto[tKind] into sDraft[tKind]
      end if
      Ent.SayExactly "Ent.ShapeScript", sDraft[tKind]
   else
      Ent.SayExactly "Ent.ShapeScript", empty
   end if
   Ent.SayExactly "Ent.Script_shape", Ent.ShapeLines()
   Ent.ShowLock Ent.ShapeLocked()
end Ent.ShowShape

-- true: the game swaps this kind's mesh itself, so a shape of the user's would come and go
function Ent.ShapeLocked
   local tKind
   put Ent.ShapeKind() into tKind
   return tKind is not empty and Shape.Swaps(tKind)
end Ent.ShapeLocked

-- dimmed, and nothing to type in or pick; only "The game's own shape", Copy and Reset still work
command Ent.ShowLock pOn
   local tName, tInk
   put kText into tInk
   if pOn then put kDim into tInk
   set the itemDelimiter to comma
   repeat for each item tName in "Ent.Source_made,Ent.Source_simple,Ent.Source_script,Ent.ShapeUse,Ent.ShapeGroups,Ent.ShapeNames,Ent.ShapeSimple,Ent.ShapeNumber_1,Ent.ShapeNumber_2,Ent.ShapeNumber_3,Ent.ShapeScript"
      if the foregroundColor of field tName of me is not tInk then set the foregroundColor of field tName of me to tInk
      if tName is among the items of "Ent.ShapeGroups,Ent.ShapeNames,Ent.ShapeSimple" then
         if the autoHilite of field tName of me is pOn then
            set the autoHilite of field tName of me to not pOn
         end if
      else if tName begins with "Ent.ShapeNumber" or tName is "Ent.ShapeScript" then
         if the lockText of field tName of me is not pOn then
            set the lockText of field tName of me to pOn
            set the traversalOn of field tName of me to not pOn
         end if
      end if
   end repeat
   -- the source shown stays lit only while it can be used
   if pOn then
      repeat for each item tName in "made,simple,script"
         Ent.Lit "Ent.Source_" & tName, false
      end repeat
   end if
end Ent.ShowLock

command Ent.ShapeParts pSource, pFields
   local tName
   set the itemDelimiter to comma
   repeat for each item tName in pFields
      if the visible of field tName of me is not (pSource is sSource) then set the visible of field tName of me to (pSource is sSource)
   end repeat
end Ent.ShapeParts

command Ent.HiliteText pField, pText
   local tN
   put 0 into tN
   if pText is not empty then put lineOffset(return & pText & return, return & the text of field pField of me & return) into tN
   if the hilitedLine of field pField of me is not tN then set the hilitedLine of field pField of me to tN
end Ent.HiliteText

-- a shape in a few words
function Ent.ShapeWords pShape
   if pShape is empty then return "the game's own shape"
   if pShape contains return then return "your own script"
   if pShape begins with "gen:" then return char 5 to -1 of pShape
   return pShape
end Ent.ShapeWords

-- the numbers of the simple shape shown: those set, else to begin with
function Ent.SimpleNumbers pShape
   if pShape begins with sSimple & ":" then return char (the number of chars of sSimple + 2) to -1 of pShape
   switch sSimple
      case "prism"
         return "6,1,2"
      case "pyramid"
         return "4,1,2"
      case "sphere"
         return "1,5,8"
   end switch
   return "1,1,1"
end Ent.SimpleNumbers

-- a shape as a script that makes it: to read, copy and change
function Ent.AsScript pShape
   local tMakes, tName, tV
   if pShape contains return then return pShape
   set the itemDelimiter to ":"
   put item 1 of pShape into tName
   put item 2 of pShape into tV
   if tName is "gen" then
      set the itemDelimiter to "/"
      put quote & item 2 of tV & quote into tMakes
      switch item 1 of tV
         case "Buildings"
         case "Houses"
            return "function Shape.Make pKind" & return & "   local tB" & return & "   put Bld.Make(" & tMakes & ") into tB" & return & "   return tB[" & quote & "mesh" & quote & "]" & return & "end Shape.Make"
         case "Characters"
            put "Fig.Make(" & tMakes & ")" into tMakes
            break
         default
            put "Prop.Make(" & tMakes & ")" into tMakes
      end switch
      return "function Shape.Make pKind" & return & "   return" && tMakes & return & "end Shape.Make"
   end if
   if tName is not empty then
      replace comma with ", " in tV
      return "function Shape.Make pKind" & return & "   return Mesh." & toUpper(char 1 of tName) & char 2 to -1 of tName & "(" & tV & ")" & return & "end Shape.Make"
   end if
   return "-- gives back a mesh: y is down, the size does not matter" & return & "function Shape.Make pKind" & return & "   local tMesh, tTop" & return & \
         "   put Mesh.Box(2, 1, 3) into tMesh" & return & "   put Mesh.Pyramid(4, 1, 1) into tTop" & return & \
         "   -- turned 0,0,0 and moved up 1" & return & "   put Mesh.Transform(tTop, 0, 0, 0, 0, -1, 0) into tTop" & return & \
         "   return Mesh.Merge(tMesh, tTop)" & return & "end Shape.Make"
end Ent.AsScript

-- the line for a game's script. A script of one's own is too long for a line: it goes in as a variable
function Ent.ShapeLines
   local tKind, tShape, tOut, tLine, tOne
   put Ent.ShapeKind() into tKind
   put Entity.GetShape("kind:" & tKind) into tShape
   if tKind is empty or tShape is empty then return "-- nothing set here"
   if tShape contains return then
      put "local tShape" & return into tOut
      repeat for each line tLine in tShape
         put quote & tLine & quote into tOne
         if tLine contains quote then
            put tLine into tOne
            replace quote with (quote && "& quote &" && quote) in tOne
            put quote & tOne & quote into tOne
         end if
         put "put" && tOne && "& return after tShape" & return after tOut
      end repeat
      return tOut & "Entity.SetShape" && quote & "kind:" & tKind & quote & ", tShape"
   end if
   return "Entity.SetShape" && quote & "kind:" & tKind & quote & "," && quote & tShape & quote
end Ent.ShapeLines

-- a new shape for the kind; empty: the game's own
command Ent.ShapeChange pShape
   local tKind, tWhy
   put Ent.ShapeKind() into tKind
   if tKind is empty then
      Ent.Tell "pick a kind first"
      exit Ent.ShapeChange
   end if
   if pShape is not empty and Ent.ShapeLocked() then
      Ent.Tell "locked: the game swaps it"
      Ent.Show
      exit Ent.ShapeChange
   end if
   Entity.SetShape "kind:" & tKind, pShape
   put the result into tWhy
   if tWhy is empty then
      dispatch "Player.ShapeKeep" to sPlayer with "kind:" & tKind
      dispatch "Player.Redraw" to sPlayer
      put empty into sSeen
   end if
   Ent.Refresh
   Ent.Show
   -- after the showing: a script's fault can be long, so it takes the note's place until the next change
   if tWhy is not empty then
      Ent.Say "Ent.ShapeNote", "Not changed:" && char (offset(":", tWhy) + 2) to -1 of tWhy
      set the toolTip of field "Ent.ShapeNote" of me to the text of field "Ent.ShapeNote" of me      -- two lines fit
   end if
end Ent.ShapeChange

on Ent.SourcePick pSource
   if Ent.ShapeLocked() then exit Ent.SourcePick
   put pSource into sSource
   Ent.Show
end Ent.SourcePick

on Ent.GroupPick pGroup
   if pGroup is empty or pGroup begins with "(" or Ent.ShapeLocked() then exit Ent.GroupPick
   put pGroup into sGroup
   set the vScroll of field "Ent.ShapeNames" of me to 0
   Ent.Show
end Ent.GroupPick

on Ent.NamePick pName
   if pName is not empty then Ent.ShapeChange "gen:" & sGroup & "/" & pName
end Ent.NamePick

on Ent.SimplePick pName
   if pName is empty or Ent.ShapeLocked() then exit Ent.SimplePick
   put pName into sSimple
   Ent.ShapeChange sSimple & ":" & Ent.SimpleNumbers(empty)
end Ent.SimplePick

on Ent.NumberTyped pN, pText
   local tV
   put false into gEntTyping
   set the itemDelimiter to comma
   put Ent.SimpleNumbers(Entity.GetShape("kind:" & Ent.ShapeKind())) into tV
   put word 1 of pText into pText
   if pText is item pN of tV then exit Ent.NumberTyped
   put pText into item pN of tV
   Ent.ShapeChange sSimple & ":" & tV
end Ent.NumberTyped

on Ent.ScriptPick
   local tText
   put the text of field "Ent.ShapeScript" of me into tText
   focus on nothing
   put false into gEntTyping
   if tText is empty then
      Ent.Say "Ent.ShapeNote", "Not changed: there is no script"
      exit Ent.ScriptPick
   end if
   if not (tText contains return) then put return after tText
   Ent.ShapeChange tText
end Ent.ScriptPick

function Ent.Round pNumbers
   local i
   set the itemDelimiter to comma
   repeat with i = 1 to the number of items of pNumbers
      if item i of pNumbers is a number then put round(item i of pNumbers, 2) into item i of pNumbers
   end repeat
   replace comma with ",  " in pNumbers
   return pNumbers
end Ent.Round

function Ent.HelpText
   return "The list: all objects, then each kind (its mesh). A click on a kind lists its objects, a second click folds them up again." & return & return & \
         "Or click an object in the game while it stands still. The same place again: the next one there." & return & return & \
         "* before a name: something is set on it. ~ after a name: the game swaps that shape itself, so its Shape tab is locked." & return & return & \
         "One object wins over its kind, a kind over all objects. WORDS, SHOTS and PARTICLES are on their own." & return & return & \
         "On, Off, or Not set: not set takes what its kind or all objects have." & return & return & \
         "Everything is seen in the game at once and kept for this game. An object's own effects are kept by its id: in a game that makes its objects at random the same id may be another one next time." & return & return & \
         "The lines at the bottom are the same thing for the game's script: put them in Game.OnStart." & return & return & \
         "Object: an x beside a property means it is set on this one; a click on the x takes it off. Visible only hides: the object still moves and is still hit. Disabled changes only how a shown name looks. Show name shows the label, or the name when there is none. Markers show when Marker drawn is on; with Line size 0 only they are left. Marker shape takes a name or points of your own, such as -1,0 0,-1 1,0 (0,0 is the corner; / lifts the pen; each stroke is closed)." & return & return & \
         "Shape: every object of the kind is drawn with another shape, as big as the game's own; it moves and is hit as before. A made model, a simple shape, or a script of your own that gives back a mesh. More lines, slower: 60 cars take three times as long to draw as 60 boxes. Models and simple shapes are kept for this game at once; your own script when you pick Save game in the game's ... menu. Save game as... makes a game of your own with all that is set, and leaves this one's files as they are." & return & return & \
         "Effects cost speed. Play shows it: the game window has its frames a second." & return & return & \
         "Escape closes this window."
end Ent.HelpText

-------------------------------------------------------------------- picking and changing

on Ent.ListPick pLine
   local tWho, tKind
   if pLine is not an integer then exit Ent.ListPick
   put line pLine of sLines into tWho
   if tWho is empty then exit Ent.ListPick
   if tWho begins with "kind:" then
      put char 6 to -1 of tWho into tKind
      -- the first click lists its objects; on the one already picked it folds and unfolds
      if sOpen[tKind] is not true then
         put true into sOpen[tKind]
      else if tWho is sWho then
         delete variable sOpen[tKind]
      end if
   end if
   put tWho into sWho
   Ent.Refresh
end Ent.ListPick

-- a click on the game while it stands still. pIds: the objects there, a line each, as Scene.ObjectsAt
-- orders them. The same place again: the next one, after the last the first again
on Ent.PickFrom pIds, pX, pY
   local n, i, tSame
   if pIds is empty then
      Ent.Tell "no object there"
      exit Ent.PickFrom
   end if
   put (sPickX is a number and abs(pX - sPickX) <= 6 and abs(pY - sPickY) <= 6) into tSame
   put pX into sPickX
   put pY into sPickY
   put 1 into n
   if tSame then
      repeat with i = 1 to the number of lines of pIds - 1
         if sWho is "object:" & line i of pIds then put i + 1 into n
      end repeat
   end if
   put "object:" & line n of pIds into sWho
   put true into sOpen[Entity.Get(line n of pIds, "mesh")]
   Ent.Refresh
   Ent.ScrollTo Ent.LineOf(sWho)
   if the number of lines of pIds > 1 then Ent.Tell n && "of" && the number of lines of pIds & ", click again"
end Ent.PickFrom

-- the list's line in sight
command Ent.ScrollTo pLine
   local tHigh, tTop, tSees
   put the effective textHeight of field "Ent.List" of me into tHigh
   put (pLine - 1) * tHigh into tTop
   put the height of field "Ent.List" of me - 8 into tSees
   if tTop < the vScroll of field "Ent.List" of me or tTop + tHigh > the vScroll of field "Ent.List" of me + tSees then
      set the vScroll of field "Ent.List" of me to max(0, round(tTop - tSees / 2))
   end if
end Ent.ScrollTo

on Ent.TabPick pTab
   Ent.ShowTab pTab
end Ent.TabPick

on Ent.EffectPick pEffect
   put pEffect into sEffect
   Ent.Show
end Ent.EffectPick

on Ent.StatePick pState
   switch pState
      case "on"
         -- what it takes from its kind or all objects now, else the standard
         if Entity.ShownEffect(sWho, sEffect) is not empty then
            Ent.Change Entity.ShownEffect(sWho, sEffect)
         else
            Ent.Change "on"
         end if
         break
      case "off"
         Ent.Change "off"
         break
      case "as"
         Ent.Change empty
         break
   end switch
   Ent.Keep
end Ent.StatePick

-- one setting; the effect goes on here with it
on Ent.SetKey pKey, pValue
   local tText
   put Entity.ShownEffect(sWho, sEffect) into tText
   if tText is empty then put Effect.Standard(sEffect) into tText
   put ";" & pKey & "=" & pValue after tText      -- a setting named twice: the last one counts
   Ent.Change tText
end Ent.SetKey

command Ent.Change pSettings
   local tWhy
   Entity.SetEffect sWho, sEffect, pSettings
   put the result into tWhy
   if tWhy is not empty then
      Ent.Tell tWhy
      exit Ent.Change
   end if
   dispatch "Player.Redraw" to sPlayer
   put empty into sSeen          -- the list's marks too
   Ent.Show
end Ent.Change

command Ent.Keep
   dispatch "Player.FxKeep" to sPlayer with sWho, sEffect
   Ent.Refresh
end Ent.Keep

-- one property of the Object page; empty: not set here any more
command Ent.ObChange pProp, pValue
   local tWhy
   Entity.SetGraphic sWho, pProp, pValue
   put the result into tWhy
   if tWhy is empty then
      dispatch "Player.Redraw" to sPlayer
      put empty into sSeen
   else
      Ent.Tell char (offset(":", tWhy) + 2) to -1 of tWhy
   end if
   Ent.Show
end Ent.ObChange

command Ent.ObKeep pProp
   dispatch "Player.GfxKeep" to sPlayer with sWho, pProp
   Ent.Refresh
end Ent.ObKeep

on Ent.CheckPick pProp
   Ent.ObChange pProp, not Entity.ShownGraphic(sWho, pProp)
   Ent.ObKeep pProp
end Ent.CheckPick

on Ent.ShapePick pShape
   Ent.ObChange "markerShape", pShape
   Ent.ObKeep "markerShape"
end Ent.ShapePick

on Ent.ObOffPick pProp
   Ent.ObChange pProp, empty
   Ent.ObKeep pProp
end Ent.ObOffPick

on Ent.ObSlide pProp, pNew
   if sFilling is true then exit Ent.ObSlide
   Ent.ObChange pProp, round(pNew)
end Ent.ObSlide

-- an empty label or number: not set here; empty dashes: a whole line
on Ent.ObTyped pProp, pText
   local tNow
   put false into gEntTyping
   put Entity.ShownGraphic(sWho, pProp) into tNow
   put word 1 to -1 of pText into pText
   if pProp is "dashes" and pText is empty then put "none" into pText
   set the caseSensitive to true
   if (pText & "|") is not (tNow & "|") then
      Ent.ObChange pProp, pText
      Ent.ObKeep pProp
   end if
   Ent.Show
end Ent.ObTyped

on Ent.Slide pKey, pNew
   if sFilling is true then exit Ent.Slide
   Ent.SetKey pKey, round(pNew)
end Ent.Slide

on Ent.Typing pOn
   put pOn into gEntTyping
end Ent.Typing

on Ent.Typed pKey, pText
   local tNow
   put false into gEntTyping
   put Effect.Array(Entity.ShownEffect(sWho, sEffect)) into tNow
   if tNow is empty then put Effect.Array(Effect.Standard(sEffect)) into tNow
   if word 1 of pText is a number and word 1 of pText is not tNow[pKey] then
      Ent.SetKey pKey, word 1 of pText
      Ent.Keep
   end if
   Ent.Show
end Ent.Typed

on Ent.SwatchPick pN
   Ent.SetKey "color", the uColor of field ("Ent.Swatch_" & pN) of me
   Ent.Keep
end Ent.SwatchPick

on Ent.MorePick
   local tNow
   put Effect.Array(Entity.ShownEffect(sWho, sEffect)) into tNow
   if the number of items of tNow["color"] is 3 then
      answer color with tNow["color"]
   else
      answer color
   end if
   if it is empty then exit Ent.MorePick
   Ent.SetKey "color", it
   Ent.Keep
end Ent.MorePick

on Ent.ChoicePick pValue
   Ent.SetKey the uKey of field ("Ent.Choice_" & pValue) of me, pValue
   Ent.Keep
end Ent.ChoicePick

-- pPage: "object" from the Object page's buttons ("Ent.Copy_object"), else the Effects page's
on Ent.CopyPick pPage
   if pPage is "object" then
      set the clipboardData["text"] to Ent.ObjectLines()
   else if pPage is "shape" then
      set the clipboardData["text"] to Ent.ShapeLines()
   else
      set the clipboardData["text"] to Ent.ScriptLine()
   end if
   Ent.Tell "copied"
end Ent.CopyPick

on Ent.ClearPick pPage
   if pPage is "shape" then
      Ent.ShapeChange empty
      exit Ent.ClearPick
   end if
   if pPage is "object" then
      Entity.ClearGraphic sWho
      dispatch "Player.GfxKeep" to sPlayer with sWho
   else
      Entity.ClearEffects sWho
      dispatch "Player.FxKeep" to sPlayer with sWho
   end if
   dispatch "Player.Redraw" to sPlayer
   Ent.Refresh
end Ent.ClearPick

-- asks first: it is every one of this game's
on Ent.ResetPick pPage
   local tName
   put "Ent.Reset" into tName
   if pPage is among the items of "object,shape" then put "Ent.Reset_" & pPage into tName      -- the Effects page's sends its whole name
   if the text of field tName of me is not "Sure? Click again" then
      Ent.Say tName, "Sure? Click again"
      send "Ent.ResetCalm" to me in 4 seconds
      exit Ent.ResetPick
   end if
   Ent.ResetCalm
   if pPage is "object" then
      dispatch "Player.GfxReset" to sPlayer
   else if pPage is "shape" then
      dispatch "Player.ShapeReset" to sPlayer
   else
      dispatch "Player.FxReset" to sPlayer
   end if
   put empty into sSeen
   Ent.Refresh
end Ent.ResetPick

on Ent.ResetCalm
   Ent.Say "Ent.Reset", "Reset this game's effects"
   Ent.Say "Ent.Reset_object", "Reset all Object settings"
   Ent.Say "Ent.Reset_shape", "Reset all shapes"
end Ent.ResetCalm

on Ent.PlayPick
   dispatch "Player.EditorPlay" to sPlayer
   Ent.Refresh
end Ent.PlayPick

-- for the tests: who, which effect, the list, the tab
function Ent.Now pWhat
   switch pWhat
      case "who"
         return sWho
      case "effect"
         return sEffect
      case "list"
         return the text of field "Ent.List" of me
      case "tab"
         return sTab
   end switch
end Ent.Now

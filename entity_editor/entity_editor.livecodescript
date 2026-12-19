######################################################################################
## STACK SCRIPT: "Entity_Editor"  (LIB_EDITOR/entity_editor, 12 18 2026)
## Every visual element of a running game, controlled by scripts: a window beside the game. Pick all objects, a kind (its mesh), one
## object, or the words / shots / particles on the left; change it on the right; the game behind shows it at once.
## The layout is the owner's Entity_Property_Inspector_Template (18 Dec 2026): the name in vector letters, a preview, the list,
## the tabs Action, Effects, Shape, ?.
##
## Nothing here is a second way of doing things: every change is one Entity.SetEffect line (LIB_ig3d contract_calls), the line a
## game's script would use. The window shows that line and copies it.
##
## SOURCE OF TRUTH: this file. The window is built by code each time (the Game Player's Player.EntityEditor does this):
##   create invisible stack "Entity_Editor"; set its script to this file; dispatch "Ent.Build" to it with <the player's long id>
## It is never "start using"d. It asks the player: Player.FxKinds, Player.FxObjects, Player.FxColor, Player.FxStyle,
## Player.FxKeep, Player.FxReset, Player.Redraw, Player.EditorPlay, Player.EntityEditorGone.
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
constant kSwatches = "own,half,255;60;60,255;150;40,255;240;80,80;255;110,70;235;255,80;120;255,190;90;255,255;255;255,0;0;0"

local sPlayer                 -- the long id of the game's window
local sWho                    -- who is edited: all, words, shots, particles, kind:<mesh>, object:<id>
local sEffect                 -- which effect's settings show
local sOpen                   -- the kinds whose objects are listed: sOpen[kind] = true
local sLines                  -- who each line of the list stands for
local sSeen, sPreviewed       -- what the list / the preview was made from (nothing is redrawn without a change)
local sTick, sFilling, sTab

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
   set the title of me to "FOR OWNER | Entities | pick one on the left, change it on the right"
   dispatch "Users.TitleStack" with the short name of me, "Entities | pick one on the left, change it on the right"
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
   repeat for each item tKey in "Action,Effects,Shape,?"
      Ent.Button "Ent.Tab_" & tKey, tKey, x & ",154," & (x + 98) & ",178", "Ent.TabPick", empty
      add 102 to x
   end repeat
   repeat for each item tKey in "Action,Effects,Shape,Help"
      create group ("Ent.Page_" & tKey)
      set the visible of group ("Ent.Page_" & tKey) to false
   end repeat
   Ent.Facts "Action"
   Ent.Facts "Shape"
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
   Ent.Label "Ent.ScriptTitle", "190,512,400,530", "The same from a script:", kDim, "left", "Effects"
   Ent.Field "Ent.Script", "190,530,520,578", "Effects"
   set the lockText of field "Ent.Script" to true
   set the textFont of field "Ent.Script" to "Courier New"
   set the textSize of field "Ent.Script" to 11
   Ent.Button "Ent.Copy", "Copy", "526,530,592,554", "Ent.CopyPick", "Effects"
   Ent.Button "Ent.Clear", "Take all off this one", "190,588,386,612", "Ent.ClearPick", "Effects"
   Ent.Button "Ent.Reset", "Reset this game's effects", "394,588,592,612", "Ent.ResetPick", "Effects"
   unlock screen
   unlock messages
   if tWas is not empty and there is a stack tWas then set the defaultStack to tWas
   Ent.ShowTab "Effects"
   Ent.Refresh
   Ent.Tick
end Ent.Build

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
   set the script of field tName to "on openField" & return & "   Ent.Typing true" & return & "end openField" & return & \
         "on closeField" & return & "   Ent.Typed " & quote & pKey & quote & ", the text of me" & return & "end closeField" & return & \
         "on exitField" & return & "   Ent.Typed " & quote & pKey & quote & ", the text of me" & return & "end exitField" & return & \
         "on returnInField" & return & "   focus on nothing" & return & "end returnInField" & return & \
         "on enterInField" & return & "   focus on nothing" & return & "end enterInField"
   put "Ent.Slider_" & pKey into tName
   Ent.Template "scrollbar", kPage, kText
   create scrollbar tName in group "Ent.Page_Effects"
   reset the templateScrollbar
   set the style of scrollbar tName to "scale"
   set the showValue of scrollbar tName to false
   set the rect of scrollbar tName to "328," & pTop & ",592," & (pTop + 22)
   set the startValue of scrollbar tName to 0
   set the endValue of scrollbar tName to Ent.Most(pKey)
   set the thumbPosition of scrollbar tName to 0
   set the traversalOn of scrollbar tName to false
   -- every step is drawn; it is kept (written to the disk) when the slider is let go
   set the script of scrollbar tName to "on scrollbarDrag pNew" & return & "   Ent.Slide " & quote & pKey & quote & ", pNew" & return & "end scrollbarDrag" & return & \
         "on mouseUp" & return & "   Ent.Keep" & return & "end mouseUp" & return & "on mouseRelease" & return & "   Ent.Keep" & return & "end mouseRelease"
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
   put sWho & return & the keys of sOpen & return & tKinds & return & Ent.EffectState() & return & Ent.OpenIds() into tState
   if tState is not sSeen then
      put tState into sSeen
      Ent.FillList tKinds
      Ent.Show
   else if sTab is "Action" or sTab is "Shape" then
      Ent.ShowFacts
   end if
   if bPaused is true then
      Ent.Say "Ent.Play", "Play"
      Ent.Say "Ent.State", "the game stands still"
   else
      Ent.Say "Ent.Play", "Hold still"
      Ent.Say "Ent.State", "the game plays"
   end if
end Ent.Refresh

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
      put Ent.Mark("kind:" & tKind) & tKind && "(" & item 2 of tLine & ")" & return after tText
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
   return empty
end Ent.Mark

-------------------------------------------------------------------- showing

command Ent.Show
   lock screen
   Ent.ShowTop
   if sTab is "Effects" then
      Ent.ShowEffect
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
   put sWho & return & tId & return & tKey into tNow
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
   repeat for each item tT in "Action,Effects,Shape,?"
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

-- Action and Shape tell what the engine knows; they change nothing yet
command Ent.ShowFacts
   local tId, tOut, tMesh, tProp, tV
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
   if sTab is "Action" then
      put "Position" & tab & Ent.Round(Entity.GetPosition(tId)) & return after tOut
      put "Turned" & tab & Ent.Round(Entity.GetRotation(tId)) & return after tOut
      put "Turning" & tab & Ent.Round(Entity.GetRotationSpeed(tId)) & return after tOut
      put "Moving" & tab & Ent.Round(Entity.GetVelocity(tId)) & return after tOut
      repeat for each item tProp in "hp,ttl,group"
         put Entity.Get(tId, tProp) into tV
         if tV is empty then put "-" into tV
         put tProp & tab & tV & return after tOut
      end repeat
   else
      put Vibe.Mesh(Entity.Get(tId, "mesh")) into tMesh
      put "Mesh" & tab & Entity.Get(tId, "mesh") & return after tOut
      put "Color" & tab & Entity.Get(tId, "color") & return after tOut
      put "Radius" & tab & Ent.Round(Entity.Get(tId, "radius")) & return after tOut
      put "Points" & tab & tMesh["count"] & return after tOut
      put "Lines" & tab & tMesh["edgeCount"] & return after tOut
   end if
   put return & "Only shown for now; nothing here can be changed yet." after tOut
   Ent.Say "Ent.Facts_" & sTab, tOut
end Ent.ShowFacts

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
         "* before a name: something is set on it." & return & return & \
         "One object wins over its kind, a kind over all objects. WORDS, SHOTS and PARTICLES are on their own." & return & return & \
         "On, Off, or Not set: not set takes what its kind or all objects have." & return & return & \
         "Everything is seen in the game at once and kept for this game. An object's own effects are kept by its id: in a game that makes its objects at random the same id may be another one next time." & return & return & \
         "The line at the bottom is the same thing for the game's script: put it in Game.OnStart." & return & return & \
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
      Ent.Say "Ent.State", tWhy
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

on Ent.CopyPick
   set the clipboardData["text"] to Ent.ScriptLine()
   Ent.Say "Ent.State", "copied"
end Ent.CopyPick

on Ent.ClearPick
   Entity.ClearEffects sWho
   dispatch "Player.FxKeep" to sPlayer with sWho
   dispatch "Player.Redraw" to sPlayer
   Ent.Refresh
end Ent.ClearPick

-- asks first: it is every one of this game's
on Ent.ResetPick
   if the text of field "Ent.Reset" of me is not "Sure? Click again" then
      Ent.Say "Ent.Reset", "Sure? Click again"
      send "Ent.ResetCalm" to me in 4 seconds
      exit Ent.ResetPick
   end if
   Ent.ResetCalm
   dispatch "Player.FxReset" to sPlayer
   put empty into sSeen
   Ent.Refresh
end Ent.ResetPick

on Ent.ResetCalm
   Ent.Say "Ent.Reset", "Reset this game's effects"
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

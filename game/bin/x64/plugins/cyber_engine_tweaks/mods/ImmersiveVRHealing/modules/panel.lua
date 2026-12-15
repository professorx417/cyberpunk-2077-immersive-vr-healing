-- STEP 6 (2026-12-06): a panel of ours while a heal is out. First try (tested 12:30): the item's name and the charges.
-- Second pass: the time to the next charge, how much it heals, and a hint for the next step with the game's own
-- trigger icon. Third pass (2026-12-06, after capture 21:28:57 showed the right third empty): two columns, a
-- third less tall.
--   LEFT (top to bottom)                RIGHT (right-aligned)
--   BOUNCE BACK MK.3  (name, red)       3 /3       (charges: big cyan, red at 0; the most)
--   +80 HEALTH        (instant, red)    CHARGES
--   +17/S FOR 10 S    (over time)       NEXT 0:18  (the time to the next charge; not full, not empty)
--   [LT] HOLD TO PRIME (the next step, cyan; "EMPTY   NEXT IN 0:18" in red at 0 charges)
-- The right column ends above the notched bottom-right corner.
-- THE HEAL AMOUNTS (RESEARCH.md "The item card for heal items"): the instant heal is exactly the player's stat
-- InhalerBaseHealing (MaxDoc, Blood Pump) or InjectorBaseHealing (Bounce Back), perks included (TweakDB walk:
-- 1.0 x the stat on Self). Over time is a BEST GUESS: InjectorBaseOverTheTimeHealing per second (matched the measured
-- rate) for 10 s (Bounce Back, Items.BonesMcCoy70Duration) or 6 s x CyberwareDurationBuff (Blood Pump,
-- Items.BloodPumpBuffDuration; how that modifier combines is not confirmed).
-- THE ICONS: the game's own controller icons, icons_durango.inkatlas (parts left_trigger, left_trigger_hold, ...;
-- listed from C:\wkr\dialogui\json\icons_durango.inkatlas.json). The game has no grip icon.
--
-- HOW IT IS DRAWN (the vr-world-ui way, knowledge\vr-port.md "How to draw a HUD widget at a point in the world"):
--   1. A layer of ours (an inkCanvas, anchor Fill) in the HUD WINDOW, beside the HUD's own root: the VR port only
--      lifts widgets under the HUD layer. The window is found like vr-world-ui does (System.reds: from the nameplate
--      controller's root, walk up to the top), or else through Codeware (inkSystem:GetLayer('inkHUDLayer')).
--   2. Every frame: p = VRWorldMarkerScreenPoint(world point); x, y in -1..1 (y down), w 0 = can't draw now.
--   3. The grid is window:GetChildSize(layer); the panel's margin = ((p.x+1)/2 * grid.X, (p.y+1)/2 * grid.Y).
--   4. VRWorldMarkerAnchor(panel, world point with w 1) lifts it to that point's depth; w -1 hides it.
-- WHY LUA, NOT REDSCRIPT: vr-world-ui declares the port's two world-marker natives in redscript, and two declarations
-- of one native break the compile for every script mod. From Lua they are called without any declaration (Game.X).
--
-- WHERE: the off hand's palm (VRPalmWorldPos, which sits at the wrist), moved GAP sideways along the view's level
-- right, on the OUTSIDE of the hand (left of a left hand), as vr-world-ui's launcher readout (Guns.reds Beside).
--
-- THE LOOK (Samurai Tablet's design system, docs\ui-overhaul\design-system.md): the game's own panel shape
-- tooltip_side (atlas_shapes_sync.inkatlas, _bg fill + _fg outline, nine-slice), Rajdhani. Colours, the user's rule
-- (2026-12-06): names and actions cyan (the item's name, the next step), information red or white (outline, heal
-- numbers, "CHARGES", the timer); the big charge count stays cyan by the user's choice (red at 0 charges). Built with plain rectangles if the shape can't be loaded.

local Log = require('modules/log')
local VRPort = require('modules/vrport')

local P = {}

local FONT = 'base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily'
local ATLAS = 'base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas'
local ICONS = 'base\\gameplay\\gui\\common\\input\\icons_durango.inkatlas'
local LAYER_NAME = 'ImmersiveVRHealing_layer'

local W, H = 540, 196          -- panel size, HUD canvas units, before SCALE (was 270 before the two columns)
local RIGHT_W = 200            -- the right column's width (charges)
local RIGHT_PAD = 36           -- its gap from the right edge (PAD + 10: capture 21:53:54 had the "/2" hugging it)
-- The left column's rows (top of each). Spacing pass, 2026-12-06 (capture 21:53:54): the name and heal were tight
-- and a big gap followed; now evenly spaced. The MaxDoc has no over-time line, so its second row stays empty: a
-- shorter panel for it was tried (164 tall, the next step moved up) and dropped, because the notched bottom-right
-- corner is about 45 units tall (captures 21:53:54 and 22:09:49) and the timer ran into it. The right column
-- (charges, "CHARGES", the timer) must end above H - 45.
local ROW_NAME, ROW_HEAL, ROW_HEAL2 = 20, 62, 96
local ROW_HINT = 136
local INJECTOR_SECONDS = 10    -- Items.BonesMcCoy70Duration (MaxDuration 10)
local PUMP_SECONDS = 6         -- Items.BloodPumpBuffDuration (MaxDuration 6, then x CyberwareDurationBuff)
local PAD = 26
local SCALE = 0.5              -- vr-world-ui's readouts use 0.45 at the hand
local SHAPE_SCALE = 2.0        -- the shape drawn at 1/2 size and scaled up: thicker line, bigger notch
local GAP = 0.12               -- m beside the palm (vr-world-ui gunGapCm 12)
local UP = 0.0                 -- m above it
-- The Blood Pump is held AT THE CHEST, below the view unless you look down (run 2026-12-06 12:30: its panel was
-- "out of view" every time). Run 12:48 had it 0.18 m above the hand: "too close to me, small and close to my
-- vision". Now it floats IN FRONT OF THE CHEST: PUMP_AHEAD forward of the hand along your heading and PUMP_UP above
-- it, centred, and bigger (PUMP_SCALE), so it reads at arm's length.
local PUMP_AHEAD = 0.35
local PUMP_UP = 0.10
local PUMP_SCALE = 0.7
-- Which side of the hand (vr-world-ui's gunSide, Inside / Outside): 'inside' = toward the other hand (right of a
-- left hand), 'outside' = away from it. First run 2026-12-06 used outside; the user wants to try inside.
local SIDE = 'inside'
-- SCALE, GAP, PUMP_AHEAD, PUMP_UP, PUMP_SCALE and SIDE are the defaults; since 2026-12-06 they come from the Mod
-- Settings menu (modules\settings.lua: handScale, handGap, pumpAhead, pumpUp, pumpScale, handInside), copied in at
-- the start of every update(). "Show the panel" (panelOn) off hides it.
local Settings = require('modules/settings')
local SHOW_WITHIN, HIDE_BEYOND = 1.1, 1.2   -- screen units (1 = the view's edge), as vr-world-ui's readouts

-- The colours are made when the panel is built, not when this file loads: the game's types (HDRColor, Vector2, ...)
-- don't exist yet while CET loads the mods (first run 2026-12-06 12:22: "attempt to index global 'HDRColor'").
local function rgba(r, g, b, a) return HDRColor.new({ Red = r, Green = g, Blue = b, Alpha = a }) end
local RED, CYAN, FILL, DIMRED
local function makeColours()
    RED = rgba(1.0, 0.38, 0.33, 1.0)     -- Label: information, headers, outlines
    CYAN = rgba(0.37, 0.96, 1.0, 1.0)    -- Accent
    FILL = rgba(0.03, 0.10, 0.12, 0.85)  -- Bar: panel fill
    DIMRED = rgba(1.0, 0.38, 0.33, 0.55)
end

local function v2(x, y) return Vector2.new({ X = x, Y = y }) end
local function margin(l, t) return inkMargin.new({ left = l, top = t, right = 0.0, bottom = 0.0 }) end

local s = {
    captured = nil, capturedFrom = nil,      -- the HUD window (from the nameplate controller)
    window = nil, layer = nil, from = nil,
    root = nil, name = nil, count = nil, most = nil, label = nil, nextText = nil,
    heal = nil, heal2 = nil, icon = nil, hint = nil,
    hidden = true, shownItem = nil, lastWhy = nil, failed = false, lastHint = nil,
}

local function try(fn, ...)
    local ok, v = pcall(fn, ...)
    if ok then return v end
    return nil, v
end

-- The HUD window, captured as vr-world-ui does it: the nameplate controller always lives on the HUD layer.
function P.init()
    local ok, err = pcall(function()
        local watch = ObserveAfter or Observe
        watch('NpcNameplateGameController', 'OnInitialize', function(self)
            local top = self:GetRootWidget()
            local i = 0
            while top and i < 32 do
                local parent = top:GetParentWidget()
                if not parent then break end
                top = parent
                i = i + 1
            end
            if top then
                s.captured, s.capturedFrom = top, 'nameplate controller, ' .. i .. ' levels up'
                s.window, s.layer, s.root = nil, nil, nil   -- a new HUD: build again in it
                Log.info('panel', 'HUD window captured (%s): %s', s.capturedFrom, tostring(try(function() return NameToString(top:GetName()) end)))
            end
        end)
    end)
    if not ok then Log.info('panel', 'could not watch the nameplate controller: %s', tostring(err)) end
end

local function findWindow()
    if s.captured then return s.captured, s.capturedFrom end
    local w = try(function()
        return Game.GetInkSystem():GetLayer(CName.new('inkHUDLayer')):GetVirtualWindow()
    end)
    if w then return w, 'Codeware inkHUDLayer virtual window' end
    return nil
end

local function text(parent, size, color, style)
    local t = inkText.new()
    t:SetFontFamily(FONT, CName.new(style or 'Medium'))
    t:SetFontSize(size)
    t:SetTintColor(color)
    t:SetText('')
    t:SetInteractive(false)
    t:Reparent(parent, -1)
    return t
end

local function shape(parent, part, color)
    local img = inkImage.new()
    img:SetAtlasResource(ResRef.FromString(ATLAS))
    img:SetTexturePart(CName.new(part))
    img:SetNineSliceScale(true)
    img:SetFitToContent(false)
    img:SetAnchor(inkEAnchor.TopLeft)
    img:SetAnchorPoint(v2(0.0, 0.0))
    img:SetSize(v2(W / SHAPE_SCALE, H / SHAPE_SCALE))
    img:SetRenderTransformPivot(v2(0.0, 0.0))
    img:SetScale(v2(SHAPE_SCALE, SHAPE_SCALE))
    img:SetTintColor(color)
    img:SetInteractive(false)
    img:Reparent(parent, -1)
    return img
end

local function rect(parent, x, y, w, h, color)
    local r = inkRectangle.new()
    r:SetAnchor(inkEAnchor.TopLeft)
    r:SetMargin(margin(x, y))
    r:SetSize(v2(w, h))
    r:SetTintColor(color)
    r:SetInteractive(false)
    r:Reparent(parent, -1)
    return r
end

local function build()
    if not RED then makeColours() end
    local window, from = findWindow()
    if not window then
        Log.once('panel-nowindow', 'panel', 'no HUD window yet (nameplate not seen, Codeware layer not found)')
        return false
    end
    -- A layer of ours left in this window from before goes first.
    local n = try(function() return window:GetNumChildren() end) or 0
    for k = n - 1, 0, -1 do
        local old = try(function() return window:GetWidgetByIndex(k) end)
        if old and try(function() return NameToString(old:GetName()) end) == LAYER_NAME then
            window:RemoveChild(old)
        end
    end
    local layer = inkCanvas.new()
    layer:SetName(CName.new(LAYER_NAME))
    layer:SetAnchor(inkEAnchor.Fill)
    layer:SetInteractive(false)
    layer:Reparent(window, -1)

    local root = inkCanvas.new()
    root:SetName(CName.new('ImmersiveVRHealing_panel'))
    root:SetAnchor(inkEAnchor.TopLeft)
    root:SetSize(v2(W, H))
    root:SetScale(v2(SCALE, SCALE))
    root:SetInteractive(false)
    root:SetVisible(false)
    root:Reparent(layer, -1)

    local okShape, err = pcall(function()
        shape(root, 'tooltip_side_bg', FILL)
        shape(root, 'tooltip_side_fg', RED)
    end)
    if not okShape then
        Log.info('panel', 'the game panel shape did not load (%s): plain frame instead', tostring(err))
        rect(root, 0, 0, W, H, FILL)
        rect(root, 0, 0, W, 2, RED); rect(root, 0, H - 2, W, 2, RED)
        rect(root, 0, 0, 2, H, RED); rect(root, W - 2, 0, 2, H, RED)
    end

    -- LEFT COLUMN: the name, the heal (instant, then over time), the next step.
    local name = text(root, 34, CYAN, 'Semi-Bold')   -- cyan: the user's rule (2026-12-06), names and actions cyan
    name:SetAnchor(inkEAnchor.TopLeft)
    name:SetMargin(margin(PAD, ROW_NAME))

    local heal = text(root, 30, RED, 'Medium')
    heal:SetAnchor(inkEAnchor.TopLeft)
    heal:SetMargin(margin(PAD, ROW_HEAL))
    local heal2 = text(root, 30, RED, 'Medium')
    heal2:SetAnchor(inkEAnchor.TopLeft)
    heal2:SetMargin(margin(PAD, ROW_HEAL2))

    -- RIGHT COLUMN: a fixed-width vertical panel whose rows are right-aligned in it, packed tight (negative top
    -- margins: the font's line boxes are taller than the letters) so the timer ends above the notched corner.
    local column = inkVerticalPanel.new()
    column:SetAnchor(inkEAnchor.TopLeft)
    column:SetMargin(margin(W - RIGHT_PAD - RIGHT_W, 10))
    column:SetFitToContent(false)
    column:SetSize(v2(RIGHT_W, H - 20))
    column:SetInteractive(false)
    column:Reparent(root, -1)
    local row = inkHorizontalPanel.new()
    row:SetFitToContent(true)
    row:SetHAlign(inkEHorizontalAlign.Right)
    row:SetInteractive(false)
    row:Reparent(column, -1)
    local count = text(row, 72, CYAN, 'Semi-Bold')
    -- "/3" on the count's baseline, so it reads "3/3" (bottom-aligned; the margin lifts it by the difference in the
    -- two sizes' space below the letters).
    local most = text(row, 40, RED, 'Medium')
    most:SetVAlign(inkEVerticalAlign.Bottom)
    most:SetMargin(inkMargin.new({ left = 6, top = 0, right = 0, bottom = 7 }))
    local label = text(column, 24, DIMRED, 'Medium')
    label:SetHAlign(inkEHorizontalAlign.Right)
    label:SetMargin(margin(0, -8))
    label:SetText('CHARGES')
    local nextText = text(column, 26, RED, 'Medium')
    nextText:SetHAlign(inkEHorizontalAlign.Right)
    nextText:SetMargin(margin(0, -4))

    -- The next step (left column, bottom): the game's trigger icon (when the step is a trigger) and a word or two.
    local hintRow = inkHorizontalPanel.new()
    hintRow:SetAnchor(inkEAnchor.TopLeft)
    hintRow:SetMargin(margin(PAD, ROW_HINT))
    hintRow:SetFitToContent(true)
    hintRow:SetInteractive(false)
    hintRow:Reparent(root, -1)
    local icon = nil
    local okIcon, iconErr = pcall(function()
        icon = inkImage.new()
        icon:SetAtlasResource(ResRef.FromString(ICONS))
        icon:SetTexturePart(CName.new('left_trigger'))
        icon:SetFitToContent(false)
        icon:SetSize(v2(40, 40))
        icon:SetVAlign(inkEVerticalAlign.Center)
        icon:SetMargin(margin(0, 0))
        icon:SetTintColor(CYAN)
        icon:SetInteractive(false)
        icon:Reparent(hintRow, -1)
    end)
    if not okIcon then
        Log.info('panel', 'the trigger icon did not load (%s): words only', tostring(iconErr))
        icon = nil
    end
    local hint = text(hintRow, 30, CYAN, 'Semi-Bold')
    hint:SetVAlign(inkEVerticalAlign.Center)
    hint:SetMargin(margin(10, 0))

    s.window, s.layer, s.from = window, layer, from
    s.root, s.name, s.count, s.most = root, name, count, most
    s.label, s.nextText, s.heal, s.heal2, s.icon, s.hint = label, nextText, heal, heal2, icon, hint
    s.hidden, s.shownItem, s.lastHint = true, nil, nil
    Log.info('panel', 'built in the HUD window (%s), panel shape %s', from, okShape and 'tooltip_side' or 'plain')
    return true
end

-- why: the reason (logged when it changes); detail: extra text for that one line (it may change every frame).
local function hide(why, detail)
    if s.root and not s.hidden then
        s.root:SetVisible(false)
        pcall(VRPort.VRWorldMarkerAnchor, s.root, Vector4.new(0, 0, 0, -1))
    end
    s.hidden = true
    if why ~= s.lastWhy then
        s.lastWhy = why
        Log.info('panel', 'hidden: %s%s', why, detail or '')
    end
end

-- The palm moved GAP along the view's level right (side +1) or left (-1), and up by UP (vr-world-ui Beside).
local function beside(base, side, up)
    local eye = VRPort.point(VRPort.VRViewWorldPos())
    local dx, dy = 0, 0
    if eye then dx, dy = base[1] - eye[1], base[2] - eye[2] end
    local flat = math.sqrt(dx * dx + dy * dy)
    if not eye or flat < 0.05 then return { base[1], base[2], base[3] + up } end
    local m = GAP * side
    return { base[1] + dy / flat * m, base[2] - dx / flat * m, base[3] + up }
end

-- The palm moved AHEAD along the view's level heading (where you face) and up by UP.
local function ahead(base, dist, up)
    local ok, q = pcall(VRPort.VRViewWorldRot)
    if not ok or not q then return { base[1], base[2], base[3] + up } end
    -- the view's forward (+Y rotated by the quaternion), made level
    local x, y, z, w = q.i, q.j, q.k, q.r
    local fx, fy = 2 * (x * y - w * z), 1 - 2 * (x * x + z * z)
    local flat = math.sqrt(fx * fx + fy * fy)
    if flat < 0.05 then return { base[1], base[2], base[3] + up } end
    return { base[1] + fx / flat * dist, base[2] + fy / flat * dist, base[3] + up }
end

local function displayName(itemName)
    local rec = try(function() return TweakDB:GetRecord(itemName) end)
    local n = rec and try(function() return Game.GetLocalizedTextByKey(rec:DisplayName()) end)
    if not n or n == '' then n = itemName end
    return string.upper(n)
end

-- Seconds as m:ss.
local function clock(sec)
    sec = math.max(0, math.ceil(sec))
    return string.format('%d:%02d', math.floor(sec / 60), sec % 60)
end

-- How much the equipped item heals, from the player's live stats (see the top of this file): two lines, the instant
-- heal and the heal over time ('' when there is none).
local function healText(kind, stats)
    if not stats then return '', '' end
    local function n(x) return math.floor((tonumber(x) or 0) + 0.5) end
    if kind == 'inhaler' then
        return string.format('+%d HEALTH', n(stats.InhalerBaseHealing)), ''
    end
    local perSec = n(stats.InjectorBaseOverTheTimeHealing)
    local instant, seconds
    if kind == 'injector' then
        instant, seconds = n(stats.InjectorBaseHealing), INJECTOR_SECONDS
    else
        local buff = tonumber(stats.CyberwareDurationBuff) or 0
        instant, seconds = n(stats.InhalerBaseHealing), PUMP_SECONDS * (buff > 0 and buff or 1)
    end
    if perSec <= 0 then return string.format('+%d HEALTH', instant), '' end
    return string.format('+%d HEALTH', instant), string.format('+%d/S FOR %d S', perSec, n(seconds))
end

-- The next step: text, the trigger icon's part (nil = no icon), and whether it is the red "empty" line.
local function hintFor(stage, charges, toNext, off)
    if charges ~= nil and charges <= 0 then
        return toNext and ('EMPTY   NEXT IN ' .. clock(toNext)) or 'EMPTY', nil, true
    end
    local trigger = off == 1 and 'right_trigger' or 'left_trigger'
    local kind = stage and stage.kind
    if kind == 'inhaler' then
        if stage.primed then return 'INHALE', trigger end
        return 'BRING IT TO YOUR MOUTH', nil
    elseif kind == 'injector' then
        if not stage.primed then return 'HOLD TO PRIME', trigger .. '_hold' end
        if stage.away then return 'JAB INTO YOUR CHEST', nil end
        return 'PULL AWAY, THEN JAB', nil
    elseif kind == 'pump' then
        return 'PUMP', trigger
    end
    return '', nil
end

-- Every frame. off: the off hand while a heal is out (0 left, 1 right), nil otherwise; snap: HealData.snapshot();
-- stage: Gestures.stage().
function P.update(player, off, snap, stage)
    if off == nil then
        hide('nothing out')
        return
    end
    local cfg = Settings.get()
    if not cfg.panelOn then
        hide('off in the settings')
        return
    end
    SCALE, GAP, SIDE = cfg.handScale, cfg.handGap, cfg.handInside and 'inside' or 'outside'
    PUMP_AHEAD, PUMP_UP, PUMP_SCALE = cfg.pumpAhead, cfg.pumpUp, cfg.pumpScale
    if s.failed then return end
    if not s.root then
        local ok, built = pcall(build)
        if not ok then
            s.failed = true
            Log.info('panel', 'BUILD FAILED (no more tries this session): %s', tostring(built))
            return
        end
        if not built then return end
    end

    local item = snap and snap.item and snap.item.name
    if item and item ~= s.shownItem then
        s.shownItem = item
        s.name:SetText(displayName(item))
    end
    local charges = snap and snap.charges
    local most = (snap and snap.max and snap.cost and snap.cost > 0) and math.floor(snap.max / snap.cost + 0.5) or nil
    local empty0 = charges ~= nil and charges <= 0
    s.count:SetText(charges and tostring(charges) or '?')
    s.count:SetTintColor(empty0 and RED or CYAN)
    s.most:SetText(most and ('/' .. most) or '')
    local toNext = snap and snap.toNext
    -- At 0 charges the red hint line says "EMPTY   NEXT IN m:ss", so the column doesn't repeat it.
    s.nextText:SetText((toNext and not empty0) and ('NEXT ' .. clock(toNext)) or '')
    local instant, overTime = healText(stage and stage.kind, snap and snap.stats)
    s.heal:SetText(instant)
    s.heal2:SetText(overTime)

    local hintText, part, empty = hintFor(stage, charges, toNext, off)
    s.hint:SetText(hintText)
    s.hint:SetTintColor(empty and RED or CYAN)
    if s.icon then
        if part then pcall(function() s.icon:SetTexturePart(CName.new(part)) end) end
        s.icon:SetVisible(part ~= nil)
    end
    local hintKey = hintText:gsub('%d', '#') .. tostring(part)   -- the clock ticking isn't a new hint
    if hintKey ~= s.lastHint then
        s.lastHint = hintKey
        Log.info('panel', 'hint: %s%s | %s %s', part and ('[' .. part .. '] ') or '', hintText, instant, overTime)
    end

    local palm = VRPort.point(VRPort.VRPalmWorldPos(off))
    if not palm then hide('no palm position'); return end
    local outside = off == 0 and -1 or 1       -- the outside of the hand: left of a left hand
    local side = SIDE == 'inside' and -outside or outside
    local pump = snap and snap.item and snap.item.bloodPump
    local w = pump and ahead(palm, PUMP_AHEAD, PUMP_UP) or beside(palm, side, UP)
    local world = Vector4.new(w[1], w[2], w[3], 1)
    local p = try(function() return VRPort.VRWorldMarkerScreenPoint(world) end)
    local limit = s.hidden and SHOW_WITHIN or HIDE_BEYOND
    if not p or p.w < 0.5 or math.abs(p.x) > limit or math.abs(p.y) > limit then
        hide('out of view', p and string.format(' (screen %.2f, %.2f, w %.0f)', p.x, p.y, p.w) or ' (no screen point)')
        return
    end
    local grid = try(function() return s.window:GetChildSize(s.layer) end)
    if not grid or grid.X < 1 then hide('no grid size yet'); return end

    local edge = side > 0 and 0.0 or 1.0          -- the panel grows away from the hand
    if pump then edge = 0.5 end                    -- in front of the chest: centred on the point
    local scale = pump and PUMP_SCALE or SCALE
    s.root:SetAnchorPoint(v2(edge, 0.5))
    s.root:SetRenderTransformPivot(v2(edge, 0.5))
    s.root:SetScale(v2(scale, scale))
    s.root:SetMargin(margin((p.x + 1) * 0.5 * grid.X, (p.y + 1) * 0.5 * grid.Y))
    s.root:SetVisible(true)
    VRPort.VRWorldMarkerAnchor(s.root, world)
    if s.hidden then
        s.hidden = false
        s.lastWhy = nil
        Log.info('panel', 'SHOWN beside the %s hand (%s%s): %s, %s%s (screen %.2f, %.2f; grid %.0f x %.0f)',
            off == 0 and 'left' or 'right', pump and 'Blood Pump: in front of the chest' or SIDE, '', s.name:GetText(),
            s.count:GetText(), s.most:GetText(), p.x, p.y, grid.X, grid.Y)
    end
end

-- A new player (a save loaded): the old HUD went with it. The window comes again from the nameplate controller.
function P.reset()
    s.window, s.layer, s.root = nil, nil, nil
    s.hidden, s.shownItem, s.lastWhy, s.failed = true, nil, nil, false
end

return P

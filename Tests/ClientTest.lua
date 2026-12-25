-- Execute the complete add-on in TOC order against a small WoW API double.
-- Simulate only scene changes and calls that matter for input/HUD behavior.
local realPrint, ns, frames, timers, log = print, {}, {}, {}, {}
local now, keyboard, targeting, cargo, buttons, meta, held, facing = 0
local starts, stops, refuse, ignoreStart, soft, loot, bags, combat = 0, 0
local menuOpen, uipanel
local bindings = {
    OPENALLBAGS = {"SHIFT-B"}, TOGGLEBACKPACK = {"B"}, TOGGLEPROFESSIONBOOK = {"PAD1", "PAD2", "K"},
    TOGGLEWORLDMAP = {"M"}, TOGGLEQUESTLOG = {"L"}, TOGGLESPELLBOOK = {"P"},
    TOUCHWOW_TOGGLE = {"G"}, TOUCHWOW_HOLD = {"V"}, INTERACTTARGET = {"F"},
    TOGGLEAUTORUN = {"T"},
}
function print(message) log[#log + 1] = message end
function GetTime() return now end
function GetBindingKey(action) return unpack(bindings[action] or {}) end
function GetBindingText(key) return key end
function IsBindingForGamePad(key) return key:match("^PAD") end
function IsKeyDown(key) return held == key end
function IsMouseButtonDown() return buttons end
function IsMetaKeyDown() return meta end
function GetCurrentKeyBoardFocus() return keyboard end
function SpellIsTargeting() return targeting end
function GetCursorInfo() return cargo end
function GetCursorMoney() return 0 end
function IsAnyBagOpen() return bags end
function IsMouselooking() return facing end
function InCombatLockdown() return combat end
function GetUIPanel(slot) if slot == "left" then return uipanel end end
function MouselookStart()
    starts = starts + 1
    if refuse then error("client refused look") end
    facing = not ignoreStart
end
function MouselookStop() stops = stops + 1 facing = false end
function UnitExists(unit) return unit == "softinteract" and soft end
function UnitIsInInteractRange() return soft end
function UnitHasLootInteraction() return loot end
-- Never allow the addon to modify the game's menu dispatch path.
function RegisterGameMenuEscHandler() error("modified native escape handlers") end
function hooksecurefunc() error("hooked a native function") end
GameMenuEscPriority = { AddOn = 8 }
Menu = { GetManager = function() return { IsAnyMenuOpen = function() return menuOpen end } end }
C_Timer = { After = function(delay, cb) timers[cb] = now + delay end }
local openedBinds
Settings = { KEYBINDINGS_CATEGORY_ID = 101, OpenToCategory = function(id, section)
    assert(id == 101 and section == "TouchWOW")
    openedBinds = true
end }
UISpecialFrames, SlashCmdList = {}, {}
local Widget = {}
Widget.__index = Widget
local function widget(parent)
    return setmetatable({parent=parent, shown=true, handlers={}, events={}, scale=1}, Widget)
end
for method in string.gmatch([[
    SetShadowColor SetShadowOffset SetWordWrap SetColorTexture SetMovable SetClampedToScreen
    RegisterForDrag SetAllPoints SetFrameStrata SetBackdrop SetBackdropColor SetBackdropBorderColor
    StartMoving StopMovingOrSizing SetAlpha SetTextColor SetPoint ClearAllPoints
]], "%S+") do Widget[method] = function() end end
function Widget:GetCenter() return 500, 320 end
function Widget:SetText(s) self.value = s end
function Widget:GetStringWidth() return #(self.value or "") * 6 end
function Widget:SetSize(w,h) self.w, self.h = w,h end
function Widget:GetWidth() return self.w end
function Widget:GetHeight() return self.h end
function Widget:SetScale(s) self.scale = s end
function Widget:GetScale() return self.scale end
function Widget:CreateTexture() return widget(self) end
function Widget:CreateFontString() return widget(self) end
function Widget:EnableMouse(value) self.clicks = value end
function Widget:SetScript(event, cb) self.handlers[event] = cb end
function Widget:RegisterEvent(name) self.events[name] = true end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:Show() self:SetShown(true) end
function Widget:Hide() self:SetShown(false) end
function Widget:SetShown(value)
    if not not value == self.shown then return end
    self.shown = not not value
    local cb = self.handlers[value and "OnShow" or "OnHide"]
    if cb then cb(self) end
end
function CreateFrame(_, name, parent)
    local w = widget(parent)
    if name then _G[name] = w end
    frames[#frames+1] = w
    return w
end
UIParent = widget()
UIParent:SetSize(1440,900)
MerchantFrame = widget(UIParent)
MerchantFrame:Hide()
GameMenuFrame = widget(UIParent)
GameMenuFrame:Hide()
local function event(name, ...)
    for _, f in ipairs(frames) do
        if f.events[name] then f.handlers.OnEvent(f, name, ...) end
    end
end
local function tick(dt)
    now = now + (dt or .05)
    for _, f in ipairs(frames) do
        if f.handlers.OnUpdate then f.handlers.OnUpdate(f, dt or .05) end
    end
    for cb, t in pairs(timers) do if now >= t then timers[cb] = nil cb() end end
end

for line in io.lines("TouchWOW/TouchWOW.toc") do
    if line:match("%.lua$") then assert(loadfile("TouchWOW/" .. line))("TouchWOW", ns) end
end
local checks = 0
local function check(cond, desc)
    assert(cond, "Check failed: " .. desc .. " / " .. tostring(log[#log]))
    checks = checks + 1
end
event("ADDON_LOADED", "TouchWOW")
event("PLAYER_LOGIN")
event("PLAYER_ENTERING_WORLD")
tick()
local command, bind, hud = SlashCmdList.TOUCHWOW, TouchWOW_Binding, ns.HUD
GameMenuFrame:Show()
tick()
check(GameMenuFrame:IsShown() and not facing and not ns.panel, "native menu immediately after login")
GameMenuFrame:Hide()
tick()
-- Run the XML text as the client would, including key-down and key-up.
local xml = assert(io.open("TouchWOW/Bindings.xml"))
local handlers = {}
for name, body in xml:read("*a"):gmatch('<Binding name="TOUCHWOW_(%u+)"[^>]*>(.-)</Binding>') do
    handlers[name:lower()] = assert(loadstring("local keystate = ... " .. body))
end
xml:close()
bind = function(action, down) handlers[action](down and "down" or "up") end
local menu = hud.menu.items
check(not facing and not hud.cross:IsVisible() and hud.menu:IsVisible(), "safe login")
check(menu[1].key.value == "B" and menu[2].key.value == "K", "bag and keyboard profession")
check(menu[6].key.value == "—", "unbound talent")
check(not hud.controls.clicks and not hud.menu.clicks, "HUD passes clicks through")
bindings.TOGGLEBACKPACK = nil
bindings.TOGGLEPROFESSIONBOOK = {"CTRL-3"}
event("UPDATE_BINDINGS")
check(menu[1].key.value == "SHIFT-B" and menu[2].key.value == "CTRL-3", "binding change")
command("")
check(ns.panel:IsShown() and ns.BlockReason(), "panel takes precedence")
check(next(UISpecialFrames) == nil and not TouchWOWOptions, "panel leaves special frame list untouched")
command("keys")
check(openedBinds and not ns.panel:IsShown(), "jump to bindings")
command("look")
tick(.23)
check(facing and hud.cross:IsVisible(), "look by slash")
local count = starts
for i = 1, 40 do tick() end
check(starts == count, "no camera spam")
soft = true
tick(.25)
check(hud.interact:IsVisible() and hud.interact.item.key.value == "F", "interact")
loot = true
tick(.25)
check(hud.interact.item.text.value == "拾取", "loot")
MerchantFrame:Show()
bags = true
tick()
check(not facing and not hud.cross:IsVisible() and not hud.interact:IsVisible(), "shop")
check(not hud.controls:IsVisible(), "no use-item hint at a merchant")
MerchantFrame:Hide()
tick(.3)
check(not facing and ns.mode.preferLook, "bags retain preference")
check(hud.controls:IsVisible() and hud.context == "bag", "bag hints")
bags = false
tick()
check(not facing, "window close grace")
tick(.24)
check(facing, "resume after grace")
for _, scene in ipairs({"typing","ground-target","drag","menu","panel"}) do
    keyboard = scene == "typing" and {} or nil
    targeting = scene == "ground-target"
    cargo = scene == "drag" and "item" or nil
    menuOpen = scene == "menu"
    uipanel = scene == "panel" and widget() or nil
    tick()
    check(not facing, scene)
    if targeting then check(hud.context == "target" and hud.controls:IsVisible(), "ground spell hints") end
    keyboard, targeting, cargo, menuOpen, uipanel = nil, nil, nil, nil, nil
    tick()
    tick(.25)
    check(facing, scene .. " recovery")
end
held = "V"
bind("hold", true)
check(not facing, "temporary cursor")
tick(.5)
check(not facing, "still held")
held = nil
tick()
check(facing, "missing key-up recovered")
bind("hold", false)
GameMenuFrame:Show()
tick()
check(GameMenuFrame:IsShown() and not facing and not ns.mode.preferLook, "leave menu open and release")
GameMenuFrame:Hide()
tick()
tick(.25)
check(not facing, "menu close leaves cursor available")
held = "V"
bind("hold", true)
check(facing, "healer temporary look")
keyboard = {}
tick()
held, keyboard = nil, nil
tick(.24)
tick(.3)
check(not facing, "no look after chat consumed release")
event("PLAYER_REGEN_DISABLED")
check(not hud.menu:IsVisible() and not facing, "healer combat")
command("combat")
check(hud.menu:IsVisible(), "opt in to combat HUD")
event("PLAYER_REGEN_ENABLED")
bind("toggle")
check(facing, "toggle look")
command("unlock")
check(hud.controls.clicks and not facing, "unlocked")
hud.menu.handlers.OnDragStart(hud.menu)
hud.menu.handlers.OnDragStop(hud.menu)
check(ns.db.menuPosition.x > 0, "saved position")
command("lock")
check(not hud.controls.clicks, "lock by command")
command("larger")
check(hud.menu:GetScale() > 1, "scale")
command("reset")
check(not ns.db.menuPosition and hud.menu:GetScale() == 1, "restore")
tick(.28)
check(facing, "look after unlock")
meta = true
tick()
meta = false
check(not facing and not ns.mode.preferLook, "command shortcut releases")
bind("toggle")
command("off")
check(not facing and not hud.menu:IsVisible(), "pause")
bind("toggle")
check(not facing, "disabled binding")
command("on")
facing = true
local oldStops = stops
command("cursor")
tick()
check(facing and oldStops == stops, "do not steal native drag")
facing = false
refuse = true
bind("toggle")
refuse = false
check(not facing and not ns.mode.preferLook, "failure is safe")
ignoreStart = true
command("look")
tick(.3)
ignoreStart = false
check(not ns.mode.preferLook, "silent refusal")
command("look")
event("PLAYER_LEAVING_WORLD")
event("PLAYER_ENTERING_WORLD")
check(not facing and not ns.mode.preferLook, "loading safe")
command("look")
tick(2)
check(not facing, "long frame gap")
command("look")
bind("release")
check(not facing and not ns.mode.preferLook, "dedicated recovery action")
buttons = true
bind("toggle")
check(not facing, "wait for pointer button release")
buttons = false
tick()
check(facing, "resume after mouse drag")
event("PLAYER_DEAD")
check(not facing, "death releases")
local start = MouselookStart
MouselookStart = nil
bind("toggle")
check(not facing and not ns.mode.preferLook and hud.menu:IsVisible(), "missing camera API")
MouselookStart = start
held = "V"
bind("hold", true)
event("UPDATE_BINDINGS")
check(not facing, "rebind during hold returns control")
held = nil
command("hud")
check(not hud.root:IsVisible(), "hide HUD")
command("hud")
check(hud.root:IsVisible(), "show HUD")
command("look")
command("")
check(not facing and ns.panel:IsVisible(), "settings window releases")
command("cursor")
check(not ns.panel:IsVisible() and not ns.mode.preferLook, "cursor from settings")
command("")
GameMenuFrame:Show()
tick()
check(not ns.panel:IsShown() and GameMenuFrame:IsShown(), "our panel yields to menu")
GameMenuFrame:Hide()
tick()
command("unlock")
GameMenuFrame:Show()
tick()
check(not hud.unlocked and GameMenuFrame:IsShown(), "menu locks layout")
GameMenuFrame:Hide()
tick()
command("off")
command("")
GameMenuFrame:Show()
tick()
check(not ns.panel:IsShown() and GameMenuFrame:IsShown(), "disabled panel yields to menu")
GameMenuFrame:Hide()
command("on")
tick()
local before = #log
event("ADDON_ACTION_FORBIDDEN", "AnotherAddon", "OtherFunction")
check(not ns.db.lastRestriction, "ignore unrelated events")
event("ADDON_ACTION_BLOCKED", "TouchWOW", "ExampleBlocked")
check(ns.db.lastRestriction.func == "ExampleBlocked", "record own blocked action")
event("ADDON_ACTION_FORBIDDEN", "TouchWOW", "ExampleForbidden")
check(ns.db.lastRestriction.func == "ExampleForbidden" and #log == before, "keep only latest without inline message")
command("status")
check(log[#log]:find("ExampleForbidden") and log[#log]:find("ADDON_ACTION_FORBIDDEN"), "status displays latest")
local any = IsAnyBagOpen
IsAnyBagOpen = nil
ContainerFrame1 = widget()
check(ns.BagsOpen(), "legacy bag window")
ContainerFrame1:Hide()
IsAnyBagOpen = any
command("look")
tick(.25)
event("PLAYER_LOGOUT")
check(not facing and not hud.root:IsVisible(), "logout")
for _, msg in ipairs(log) do assert(not msg:find("界面检测出现异常"), msg) end
realPrint(("ClientTest OK (%d checks)"):format(checks))

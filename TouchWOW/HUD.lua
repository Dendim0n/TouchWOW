local _, ns = ...
local HUD = {}
ns.HUD = HUD

-- All frames are visual only. The two strips receive mouse events only while
-- the user is arranging them. No Blizzard widget is resized or reparented.
local function fill(parent, layer, inset, r, g, b, a)
    local t = parent:CreateTexture(nil, layer)
    t:SetPoint("TOPLEFT", inset, -inset)
    t:SetPoint("BOTTOMRIGHT", -inset, inset)
    t:SetColorTexture(r, g, b, a)
    return t
end

local function panel(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.rim = fill(f, "BACKGROUND", 0, .70, .55, .29, .58)
    fill(f, "BORDER", 1, .032, .027, .020, .78)
    return f
end

local function label(parent, font)
    local s = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    s:SetTextColor(1, .97, .88)
    s:SetShadowColor(0, 0, 0, 1)
    s:SetShadowOffset(1, -1)
    s:SetWordWrap(false)
    return s
end

local function badge(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.cap = panel(f)
    f.cap:SetPoint("LEFT")
    f.key = label(f.cap)
    f.key:SetPoint("CENTER")
    f.text = label(f)
    f.text:SetPoint("LEFT", f.cap, "RIGHT", 5, 0)
    return f
end

local function setBadge(f, key, caption)
    f.key:SetText(key)
    if key == "—" then f.key:SetTextColor(.6, .58, .56)
    else f.key:SetTextColor(1, .84, .43) end
    f.text:SetText(caption)
    local width = math.max(21, math.ceil(f.key:GetStringWidth()) + 10)
    f.cap:SetSize(width, 21)
    f:SetSize(width + 5 + math.ceil(f.text:GetStringWidth()), 23)
end

-- Save the center as a screen fraction so scaling and resolution changes
-- don't strand a strip beyond an edge.
local function place(f)
    local pos = HUD.db[f.slot]
    f:ClearAllPoints()
    if pos then
        f:SetPoint("CENTER", UIParent, "BOTTOMLEFT",
            pos.x * UIParent:GetWidth() / f:GetScale(), pos.y * UIParent:GetHeight() / f:GetScale())
    elseif f == HUD.menu then
        f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -16, 88)
    else
        f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 122)
    end
end

local function endDrag(f)
    if not f.dragging then return end
    f.dragging = false
    f:StopMovingOrSizing()
    local x, y = f:GetCenter()
    if x and y then
        HUD.db[f.slot] = { x = x * f:GetScale() / UIParent:GetWidth(),
                           y = y * f:GetScale() / UIParent:GetHeight() }
    end
    place(f)
end

local function strip(parent, slot, count)
    local f = panel(parent)
    f.slot = slot
    f.items = {}
    for i = 1, count do f.items[i] = badge(f) end
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(frame)
        if HUD.unlocked then
            frame.dragging = true
            frame:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", endDrag)
    f:SetScript("OnHide", endDrag)
    f:EnableMouse(false)
    return f
end

local function reticle(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(16, 16)
    f:SetPoint("CENTER", UIParent)
    local function mark(x, y, w, h)
        local t = f:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(1, .92, .64, .95)
        t:SetSize(w, h)
        t:SetPoint("CENTER", x, y)
    end
    mark(0, 0, 2, 2)
    mark(-6, 0, 3, 1.5)
    mark(6, 0, 3, 1.5)
    mark(0, -6, 1.5, 3)
    mark(0, 6, 1.5, 3)
    return f
end

function HUD:Init(db)
    self.db = db
    self.root = CreateFrame("Frame", nil, UIParent)
    self.root:SetAllPoints(UIParent)
    self.root:SetFrameStrata("LOW")
    self.root:Hide()
    self.menu = strip(self.root, "menuPosition", 6)
    self.controls = strip(self.root, "controlsPosition", 3)
    self.cross = reticle(self.root)
    self.interact = panel(self.root)
    self.interact:SetPoint("LEFT", UIParent, "CENTER", 65, 0)
    self.interact.item = badge(self.interact)
    self.interact.item:SetPoint("CENTER")
    self.interact:Hide()
    self.toast = panel(self.root)
    self.toast:SetPoint("CENTER", UIParent, "CENTER", 0, 85)
    self.toast.text = label(self.toast, "GameFontNormalLarge")
    self.toast.text:SetPoint("CENTER")
    self.toast:Hide()
    self:RefreshBindings()
end

local function layout(stripFrame, menu)
    local x = 10
    for i = 1, 3 do
        local first = stripFrame.items[i]
        local width = first:GetWidth()
        first:ClearAllPoints()
        first:SetPoint("TOPLEFT", x, -6)
        if menu then
            local second = stripFrame.items[i+3]
            second:ClearAllPoints()
            second:SetPoint("TOPLEFT", x, -34)
            width = math.max(width, second:GetWidth())
        end
        x = x + width + 14
    end
    stripFrame:SetSize(x - 4, menu and 63 or 35)
    place(stripFrame)
end

local function layoutControls(self)
    local controls = self.controls.items
    if self.context == "target" then
        setBadge(controls[1], "单指", "移动光标")
        setBadge(controls[2], "左键", "选定目标")
        setBadge(controls[3], "右键", "取消")
    elseif self.context == "bag" then
        setBadge(controls[1], "左键", "选择")
        setBadge(controls[2], "右键", "使用物品")
        setBadge(controls[3], ns.KeyLabel(ns.ActionForBags()), "背包")
    else
        setBadge(controls[1], ns.KeyLabel("TOGGLEAUTORUN"), "自动跑")
        setBadge(controls[2], ns.KeyLabel("TOUCHWOW_HOLD"), self.preferLook and "按住显示光标" or "按住转身")
        setBadge(controls[3], ns.KeyLabel("TOUCHWOW_TOGGLE"), "切换模式")
    end
    layout(self.controls, false)
end

function HUD:RefreshBindings()
    if not self.root then return end
    local menu = self.menu.items
    setBadge(menu[1], ns.KeyLabel(ns.ActionForBags()), "背包")
    setBadge(menu[2], ns.KeyLabel("TOGGLEPROFESSIONBOOK"), "专业")
    setBadge(menu[3], ns.KeyLabel("TOGGLEWORLDMAP"), "地图")
    setBadge(menu[4], ns.KeyLabel("TOGGLEQUESTLOG"), "任务")
    setBadge(menu[5], ns.KeyLabel("TOGGLESPELLBOOK"), "法术")
    setBadge(menu[6], ns.KeyLabel("TOGGLETALENTS"), "天赋")
    layout(self.menu, true)
    layoutControls(self)
    self.interactKey = ns.KeyLabel("INTERACTTARGET")
    self.interactText = nil
    self:UpdateInteract()
end

function HUD:UpdateInteract()
    if not self.root then return end
    local unit = "softinteract"
    if not self.canInteract or self.interactKey == "—"
        or not (UnitExists(unit) or (UnitIsGameObject and UnitIsGameObject(unit)))
        or not UnitIsInInteractRange or not UnitIsInInteractRange(unit) then
        self.interact:Hide()
        return
    end
    -- The action may refer to a person or an object. Avoid guessing the verb.
    local text = UnitHasLootInteraction and UnitHasLootInteraction(unit) and "拾取" or "交互"
    if self.interactText ~= text then
        self.interactText = text
        setBadge(self.interact.item, self.interactKey, text)
        self.interact:SetSize(self.interact.item:GetWidth() + 18, 35)
    end
    self.interact:Show()
end

local function isOpen(frame)
    return frame and frame:IsVisible()
end

local function highlight(item, active)
    if item.active == active then return end
    item.active = active
    if active then item.text:SetTextColor(1, .82, .35)
    else item.text:SetTextColor(1, .97, .88) end
end

local function updateHighlights(items)
    highlight(items[1], ns.BagsOpen())
    highlight(items[2], isOpen(ProfessionsBookFrame) or isOpen(ProfessionsFrame))
    highlight(items[3], isOpen(WorldMapFrame))
    highlight(items[4], isOpen(QuestLogFrame) or isOpen(QuestMapFrame))
    highlight(items[5], isOpen(SpellBookFrame) or isOpen(PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame))
    highlight(items[6], isOpen(PlayerTalentFrame) or isOpen(PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame))
end

local function showStrips(self)
    local visible = self.unlocked or (self.enabled and self.db.hud ~= false)
    self.root:SetShown(visible)
    local strips = self.unlocked or not (self.inCombat and self.db.combatFade ~= false)
    self.menu:SetShown(strips)
    self.controls:SetShown(self.unlocked or (strips and self.context ~= "hidden"))
end

function HUD:Update(looking, enabled, preferLook, holding, reason, inCombat)
    if not self.root then return end
    self.enabled, self.inCombat = enabled, inCombat
    if self.scale ~= self.db.scale then
        self.scale = self.db.scale
        for _, f in ipairs({ self.menu, self.controls, self.interact, self.toast }) do
            f:SetScale(self.scale or 1)
        end
        place(self.menu)
        place(self.controls)
    end
    local context = "world"
    if reason and not self.unlocked then
        if reason == "正在选择技能目标" then context = "target"
        elseif reason == "背包" and not isOpen(MerchantFrame) and not isOpen(BankFrame)
                and not isOpen(TradeFrame) and not isOpen(MailFrame) then context = "bag"
        else context = "hidden" end
    end
    if self.preferLook ~= preferLook or context ~= self.context then
        self.preferLook, self.context = preferLook, context
        layoutControls(self)
    end
    showStrips(self)
    self.cross:SetShown(looking and not reason)
    highlight(self.controls.items[2], holding and not reason)
    local canInteract = enabled and self.db.hud ~= false and not reason and not inCombat
    local now = GetTime()
    if self.root:IsShown() and self.menu:IsShown() and now >= (self.nextHighlight or 0) then
        self.nextHighlight = now + .2
        updateHighlights(self.menu.items)
    end
    if self.canInteract ~= canInteract or (canInteract and now >= (self.nextInteract or 0)) then
        self.canInteract = canInteract
        self.nextInteract = now + .2
        self:UpdateInteract()
    end
end

function HUD:Toast(text)
    if not self.root or not self.root:IsShown() then return end
    local toast = self.toast
    toast.text:SetText(text)
    toast:SetSize(math.ceil(toast.text:GetStringWidth()) + 28, 36)
    toast:Show()
    self.toastId = (self.toastId or 0) + 1
    local id = self.toastId
    C_Timer.After(1.2, function()
        if self.toastId == id then toast:Hide() end
    end)
end

function HUD:Unlock(unlocked)
    self.unlocked = unlocked
    for _, f in ipairs({ self.menu, self.controls }) do
        if not unlocked then endDrag(f) end
        f:EnableMouse(unlocked)
        f.rim:SetAlpha(unlocked and 1 or .7)
    end
    showStrips(self)
end

function HUD:Reset()
    for _, f in ipairs({ self.menu, self.controls }) do
        endDrag(f)
        self.db[f.slot] = nil
        place(f)
    end
end

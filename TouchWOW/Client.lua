local _, ns = ...

-- Blizzard discovers Bindings.xml automatically. No SetBinding / SaveBindings.
BINDING_HEADER_TOUCHWOW = "TouchWOW"
BINDING_NAME_TOUCHWOW_TOGGLE = "TouchWOW · 切换转身与光标"
BINDING_NAME_TOUCHWOW_HOLD = "TouchWOW · 按住临时切换"
BINDING_NAME_TOUCHWOW_RELEASE = "TouchWOW · 恢复光标"

local function validKey(key)
    if not key or key == "" then return false end
    if IsBindingForGamePad then return not IsBindingForGamePad(key) end
    return not key:match("^PAD") and not key:match("%-PAD")
end

local function firstKey(...)
    for i = 1, select("#", ...) do
        local key = select(i, ...)
        if validKey(key) then return key end
    end
end

function ns.KeyLabel(action)
    local key = firstKey(GetBindingKey(action))
    if not key then return "—" end
    local label = GetBindingText and GetBindingText(key, 1)
    if not label or label == "" then return key end
    return label
end

function ns.ActionForBags()
    local single = firstKey(GetBindingKey("TOGGLEBACKPACK"))
    local all = firstKey(GetBindingKey("OPENALLBAGS"))
    if single == "B" or not all then return "TOGGLEBACKPACK" end
    return "OPENALLBAGS"
end

-- Some profiles have more than two keys. nil means the input state is unknown.
local function anyPressed(...)
    if not IsKeyDown then return nil end
    local known
    for i = 1, select("#", ...) do
        local key = select(i, ...)
        if validKey(key) then
            local down = IsKeyDown(key)
            if down then return true end
            if down == false then known = false end
        end
    end
    return known
end

function ns.HoldPressed()
    return anyPressed(GetBindingKey("TOUCHWOW_HOLD"))
end

local panelSlots = { "left", "right", "center", "doublewide", "fullscreen" }
-- Includes standalone, lazily loaded and non-UIPanel windows. Check actual
-- visibility rather than counting show/hide events, which can be unpaired.
local windows = {
    "GameMenuFrame", "SettingsPanel", "EditModeManagerFrame", "KeyBindingFrame",
    "WorldMapFrame", "QuestLogFrame", "CharacterFrame", "FriendsFrame",
    "ProfessionsBookFrame", "ProfessionsFrame", "PlayerSpellsFrame", "SpellBookFrame",
    "PlayerTalentFrame", "TradeSkillFrame", "ClassTrainerFrame", "PVEFrame",
    "GossipFrame", "QuestFrame", "MerchantFrame", "LootFrame", "BankFrame",
    "AuctionHouseFrame", "AuctionFrame", "MailFrame", "OpenMailFrame", "TradeFrame",
    "TaxiFrame", "ItemTextFrame", "StackSplitFrame", "DropDownList1", "SpellFlyout",
    "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "CinematicFrame", "MovieFrame",
}

local function visible(f)
    return f and f.IsVisible and f:IsVisible()
end

function ns.BagsOpen()
    if visible(ContainerFrameCombinedBags) or (IsAnyBagOpen and IsAnyBagOpen()) then return true end
    if not IsAnyBagOpen then
        for i = 1, NUM_CONTAINER_FRAMES or 13 do
            if visible(_G["ContainerFrame" .. i]) then return true end
        end
    end
    return false
end

function ns.BlockReason()
    if ns.HUD.unlocked then return "正在调整提示栏" end
    if visible(ns.panel) then return "TouchWOW 设置" end
    if GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() then return "文字输入" end
    if SpellIsTargeting and SpellIsTargeting() then return "正在选择技能目标" end
    if (GetCursorInfo and GetCursorInfo()) or (GetCursorMoney and GetCursorMoney() > 0) then
        return "正在拖放"
    end
    if ns.BagsOpen() then return "背包" end
    if StaticPopup_IsAnyDialogShown and StaticPopup_IsAnyDialogShown() then return "确认窗口" end
    if GetUIPanel then
        for i = 1, #panelSlots do
            if visible(GetUIPanel(panelSlots[i])) then return "游戏面板" end
        end
    end
    for i = 1, #windows do
        if visible(_G[windows[i]]) then return windows[i] end
    end
    if Menu and Menu.GetManager then
        local manager = Menu.GetManager()
        if manager and manager.IsAnyMenuOpen and manager:IsAnyMenuOpen() then return "菜单" end
    end
end

function ns.OpenBindings()
    if InCombatLockdown() then return ns.Print("战斗结束后再修改按键。") end
    if ns.panel then ns.panel:Hide() end
    if Settings and Settings.KEYBINDINGS_CATEGORY_ID and Settings.OpenToCategory then
        local ok = pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID, BINDING_HEADER_TOUCHWOW)
        if ok then return end
    end
    ns.Print("请打开选项 → 快捷键，搜索 TouchWOW。")
end

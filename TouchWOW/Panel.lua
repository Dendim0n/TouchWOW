local _, ns = ...

local function text(parent, font, x, y, value)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint("TOPLEFT", x, -y)
    t:SetText(value)
    return t
end

local function button(parent, title, x, y, width, action)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, 27)
    b:SetText(title)
    b:SetScript("OnClick", action)
    return b
end

local function rule(parent, y)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(.72, .56, .25, .44)
    line:SetPoint("TOPLEFT", 24, -y)
    line:SetSize(432, 1)
end

-- One small, lazily created window. Opening it always suspends camera control.
local function createPanel()
    -- Keep the panel local. Forever's native close routine reads shared
    -- special-frame names before performing protected game actions.
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    ns.panel = f
    f:Hide()
    f:SetSize(480, 412)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14, insets = { left = 3, top = 3, right = 3, bottom = 3 },
    })
    f:SetBackdropColor(.045, .04, .03, .97)
    f:SetBackdropBorderColor(.85, .68, .39)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() f:Hide() end)

    text(f, "GameFontNormalLarge", 24, 22, "TouchWOW")
    local modeText = text(f, "GameFontHighlight", 175, 25, "")
    text(f, "GameFontHighlight", 24, 55, "单指滑动即可转身。打开背包、地图或聊天时会显示光标。")
    button(f, "单指转身", 24, 80, 137, function() ns.Command("look") end)
    button(f, "光标优先", 171, 80, 137, function() ns.Command("cursor") end)
    local power = button(f, "", 318, 80, 138, function()
        ns.Command(ns.db.enabled and "off" or "on")
    end)
    rule(f, 123)
    text(f, "GameFontNormal", 24, 141, "当前按键")
    local toggle = text(f, "GameFontHighlight", 24, 167, "")
    local hold = text(f, "GameFontHighlight", 24, 191, "")
    local interact = text(f, "GameFontHighlight", 24, 215, "")
    button(f, "打开快捷键设置", 318, 161, 138, ns.OpenBindings)
    text(f, "GameFontHighlightSmall", 24, 243, "建议用 G 切换、V 临时反转、F 交互。请先检查这些键的原有功能。")
    rule(f, 267)
    local hints = button(f, "", 24, 285, 137, function() ns.Command("hud") end)
    local combat = button(f, "", 171, 285, 137, function() ns.Command("combat") end)
    button(f, "移动提示栏", 318, 285, 138, function() ns.Command("unlock") end)
    local scaleText = text(f, "GameFontHighlight", 24, 336, "")
    button(f, "−", 171, 327, 62, function() ns.Command("smaller") end)
    button(f, "+", 246, 327, 62, function() ns.Command("larger") end)
    button(f, "还原布局", 318, 327, 138, function() ns.Command("reset") end)
    text(f, "GameFontNormalSmall", 24, 377, "用 /tw cursor 恢复光标，/tw off 暂停插件。")

    function f:Refresh()
        local db = ns.db
        local mode = ns.mode.preferLook and "转身优先" or "光标优先"
        modeText:SetText(db.enabled and mode or "已暂停")
        power:SetText(db.enabled and "暂停插件" or "启用插件")
        local function binding(action)
            local key = ns.KeyLabel(action)
            if key == "—" then return "|cff999999未绑定|r" end
            return "|cffffd36a" .. key .. "|r"
        end
        toggle:SetText("切换模式      " .. binding("TOUCHWOW_TOGGLE"))
        hold:SetText("按住反转      " .. binding("TOUCHWOW_HOLD"))
        local flag = C_CVar and C_CVar.GetCVar and tonumber(C_CVar.GetCVar("softTargetInteract"))
        local note = (flag == 0 or flag == 1) and "  |cffffbc72请在选项开启交互键|r" or ""
        interact:SetText("游戏交互      " .. binding("INTERACTTARGET") .. note)
        hints:SetText(db.hud and "隐藏提示" or "显示提示")
        combat:SetText(db.combatFade and "战斗时显示" or "战斗时收起")
        scaleText:SetText(("提示大小   %d%%"):format(math.floor(db.scale * 100 + .5)))
    end
    f:SetScript("OnShow", f.Refresh)
    return f
end

function ns.TogglePanel()
    local panel = ns.panel or createPanel()
    panel:SetShown(not panel:IsShown())
end

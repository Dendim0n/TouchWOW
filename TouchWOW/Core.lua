local addon, ns = ...
-- The client can cache TOC metadata across /reload. Report the Lua version.
local version = "0.1.1"
local frame = CreateFrame("Frame")
local mode, hud = ns.NewMode(), ns.HUD
ns.mode = mode
local db, active, ownsLook, startedAt, holdSince, reason, inCombat
local repaintAt, lastFrame = 0, nil
local lastError, lastFault

function ns.Print(message)
    print("|cffe3b65cTouchWOW|r  " .. message)
end

local function warn(message)
    lastError = message
    ns.Print(message)
end

-- Never interrupt the player's right-button drag or another addon's camera.
-- A refusal or an unexpected cancellation goes back to manual control.
local function stopLook()
    if not ownsLook then return end
    ownsLook = false
    if not pcall(MouselookStop) then
        warn("客户端未能退出视角。请按鼠标右键后松开，或输入 /reload。")
    end
end

local function release()
    mode:Release()
    holdSince = nil
    stopLook()
end

local function syncLook(want, now)
    if not want then return stopLook() end
    if not (MouselookStart and MouselookStop and IsMouselooking) then
        release()
        return warn("当前客户端缺少鼠标视角接口。按键提示仍可使用。")
    end
    if ownsLook then
        if not IsMouselooking() and now - startedAt >= .18 then
            ownsLook = false
            release()
            warn("视角已被游戏或其他操作中断。已保留光标，请重新切换。")
        end
        return
    end
    if IsMouselooking() or (IsMouseButtonDown and IsMouseButtonDown()) then return end
    if not pcall(MouselookStart) then
        release()
        return warn("客户端拒绝了视角请求。请关闭窗口后用绑定键重试。")
    end
    ownsLook, startedAt, lastFrame = true, now, now
    lastError = nil
end

-- Observe the menu after the game opens it. Do not join or change the native
-- Escape handler list: Forever uses it for protected targeting and casting.
local function menuShown()
    return GameMenuFrame and GameMenuFrame:IsShown()
end

local function update(now)
    if not db then return end
    if menuShown() then
        if ns.panel and ns.panel:IsShown() then ns.panel:Hide() end
        if hud.unlocked then hud:Unlock(false) end
        if mode.preferLook or mode.holding or ownsLook or holdSince then release() end
    end
    if holdSince and now - holdSince > .16 and ns.HoldPressed() == false then
        holdSince = nil
        mode:Hold(false)
    end
    if active and db.enabled then
        reason = ns.BlockReason()
        local want = mode:WantsLook(now, reason ~= nil, .2)
        syncLook(want, now)
    else
        reason = nil
        release()
    end
    hud:Update(ownsLook, db.enabled and active, mode.preferLook, mode.holding, reason, inCombat)
end

-- A misbehaving optional UI/API must not strand the user in mouse look.
local function refresh()
    local now = GetTime()
    repaintAt = now + 1/30
    local ok, err = pcall(update, now)
    if not ok then
        release()
        if lastFault ~= tostring(err) then
            lastFault = tostring(err)
            warn("界面检测出现异常，已退出转身。 " .. lastFault)
        end
        repaintAt = now + 1
    end
end

local function showMode()
    refresh()
    if not db.enabled then return end
    if mode.preferLook then
        hud:Toast(reason and "关闭界面后转身" or "单指转身")
    else
        hud:Toast("光标优先")
    end
end

function TouchWOW_Binding(action, down)
    if not db or not db.enabled or not active then return end
    if action == "release" then
        release()
        showMode()
        return
    end
    if action == "hold" and not down then
        holdSince = nil
        mode:Hold(false)
        refresh()
        return
    end
    if GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() then return end
    if action == "toggle" then
        holdSince = nil
        mode:Toggle()
        showMode()
    elseif action == "hold" and not holdSince then
        -- Sample blockers before acting, including a panel opened this frame.
        refresh()
        if not mode.blocked then
            holdSince = GetTime()
            mode:Hold(true)
            refresh()
        end
    end
end

-- These events are synchronous. Only record the latest restriction for this
-- addon. Never call UI functions from this path or suppress Blizzard's popup.
local function recordRestriction(event, owner, func)
    if not db or owner ~= addon then return end
    db.lastRestriction = {
        version = version, event = event,
        func = type(func) == "string" and func:sub(1, 150) or "未知函数",
    }
end

local function status()
    ns.Print("v" .. version .. "  ·  " .. (not db.enabled and "已暂停" or (mode.preferLook and "转身优先" or "光标优先"))
        .. "  ·  " .. (ownsLook and "转身中" or "光标可用")
        .. (reason and ("  ·  " .. reason) or ""))
    ns.Print(("切换 %s  ·  按住 %s  ·  恢复 %s  ·  交互 %s"):format(
        ns.KeyLabel("TOUCHWOW_TOGGLE"), ns.KeyLabel("TOUCHWOW_HOLD"),
        ns.KeyLabel("TOUCHWOW_RELEASE"), ns.KeyLabel("INTERACTTARGET")))
    if lastError then ns.Print(lastError) end
    local issue = db.lastRestriction
    if type(issue) == "table" then
        ns.Print(("最近一次拦截  v%s  %s  %s"):format(
            tostring(issue.version), tostring(issue.event), tostring(issue.func)))
    end
end

local function closePanel()
    if ns.panel then ns.panel:Hide() end
end

function ns.Command(input)
    if not db then return end
    local cmd = (input or ""):lower():match("^%s*(.-)%s*$")
    if cmd == "" then
        if hud.unlocked then hud:Unlock(false) end
        ns.TogglePanel()
    elseif cmd == "look" or cmd == "cursor" then
        closePanel()
        hud:Unlock(false)
        db.enabled, holdSince = true, nil
        mode:SetLook(cmd == "look")
        return showMode()
    elseif cmd == "off" or cmd == "on" then
        release()
        hud:Unlock(false)
        db.enabled = cmd == "on"
        ns.Print(db.enabled and "已启用，当前为光标优先。" or "已暂停。用 /tw on 重新启用。")
    elseif cmd == "keys" then
        ns.OpenBindings()
    elseif cmd == "status" then
        return status()
    elseif cmd == "hud" then
        db.hud = not db.hud
    elseif cmd == "combat" then
        db.combatFade = not db.combatFade
    elseif cmd == "unlock" then
        closePanel()
        db.enabled, db.hud = true, true
        hud:Unlock(true)
        ns.Print("拖动两条提示栏调整位置。输入 /tw lock 锁定。")
    elseif cmd == "lock" then
        hud:Unlock(false)
    elseif cmd == "reset" then
        db.scale = 1
        hud:Unlock(false)
        hud:Reset()
    elseif cmd == "larger" or cmd == "smaller" then
        db.scale = math.max(.7, math.min(1.5, db.scale + (cmd == "larger" and .1 or -.1)))
    else
        ns.Print("/tw 设置  ·  /tw keys 按键  ·  /tw look 转身  ·  /tw cursor 光标")
        ns.Print("/tw unlock 移动提示栏  ·  /tw lock 锁定  ·  /tw reset 还原布局")
        ns.Print("/tw status 查看状态  ·  /tw off 暂停  ·  /tw on 启用")
        return
    end
    refresh()
    if ns.panel and ns.panel:IsShown() then ns.panel:Refresh() end
end

local function init()
    if type(TouchWOWDB) ~= "table" then TouchWOWDB = {} end
    db, ns.db = TouchWOWDB, TouchWOWDB
    for _, key in ipairs({ "enabled", "hud", "combatFade" }) do
        if db[key] == nil then db[key] = true end
    end
    for _, key in ipairs({ "menuPosition", "controlsPosition" }) do
        local pos = db[key]
        if type(pos) ~= "table" or type(pos.x) ~= "number" or type(pos.y) ~= "number" then
            db[key] = nil
        end
    end
    db.scale = math.max(.7, math.min(1.5, tonumber(db.scale) or 1))
    SLASH_TOUCHWOW1, SLASH_TOUCHWOW2 = "/tw", "/touchwow"
    SlashCmdList.TOUCHWOW = ns.Command
    hud:Init(db)
end

frame:SetScript("OnEvent", function(_, event, arg, func)
    if event == "ADDON_ACTION_FORBIDDEN" or event == "ADDON_ACTION_BLOCKED" then
        recordRestriction(event, arg, func)
        return
    end
    if event == "ADDON_LOADED" then
        if arg == addon then init() end
        return
    end
    if not db then return end
    if event == "PLAYER_LOGIN" then
        if db.enabled and not db.welcomed then
            db.welcomed = true
            ns.Print("输入 /tw 打开设置，或用 /tw look 试单指转身。输入 /tw cursor 恢复光标。")
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        active, inCombat, lastFrame = true, InCombatLockdown(), GetTime()
        hud:RefreshBindings()
    elseif event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_LOGOUT" then
        active = false
        hud:Unlock(false)
        release()
    elseif event == "PLAYER_DEAD" then
        release()
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        inCombat = event == "PLAYER_REGEN_DISABLED"
        if inCombat and hud.unlocked then hud:Unlock(false) end
    elseif event == "UPDATE_BINDINGS" or event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        if event == "UPDATE_BINDINGS" and holdSince then release() end
        hud:RefreshBindings()
        if ns.panel and ns.panel:IsShown() then ns.panel:Refresh() end
    end
    refresh()
end)

frame:SetScript("OnUpdate", function()
    if not active or (not db.enabled and not (ns.panel and ns.panel:IsShown())) then return end
    local now = GetTime()
    -- Avoid reclaiming the pointer after a long frame gap or Command-Tab.
    if (mode.preferLook or mode.holding) and
            ((lastFrame and now - lastFrame > 1.5) or (IsMetaKeyDown and IsMetaKeyDown())) then
        release()
    end
    lastFrame = now
    if now >= repaintAt then refresh() end
end)

for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD",
    "PLAYER_LOGOUT", "PLAYER_DEAD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "UPDATE_BINDINGS", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED",
    "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED",
}) do
    frame:RegisterEvent(event)
end

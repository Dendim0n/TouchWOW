local _, ns = ...
local Mode = {}
Mode.__index = Mode

-- Keep the user's resting preference separate from the current camera state.
-- The caller combines all visible panels, targeting cursors and text inputs
-- into one blocker so closing one window cannot hide another's pointer.
function ns.NewMode()
    return setmetatable({
        preferLook = false,
        holding = false,
        blocked = false,
        resumeAt = 0,
    }, Mode)
end

function Mode:SetLook(look)
    self.preferLook = not not look
    self.holding = false
    self.resumeAt = 0
end

function Mode:Toggle()
    self:SetLook(not self.preferLook)
end

function Mode:Release()
    self:SetLook(false)
end

function Mode:Hold(down)
    down = not not down
    if down == self.holding or (down and self.blocked) then return end
    self.holding = down
    -- Pressing for a temporary look is deliberate. A late key-up from
    -- clicking on a panel should still respect the window-close delay.
    if down then self.resumeAt = 0 end
end

function Mode:WantsLook(now, blocked, delay)
    if blocked then
        self.blocked = true
        -- A release can be swallowed by an edit box. Never re-arm a
        -- temporary look after that edit box loses keyboard focus.
        if not self.preferLook then self.holding = false end
        return false
    end
    if self.blocked then
        self.blocked = false
        self.resumeAt = now + (delay or .2)
    end
    return now >= self.resumeAt and self.preferLook ~= self.holding
end

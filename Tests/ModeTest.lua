-- Run from the project root with Lua 5.1.
local ns = {}
assert(loadfile("TouchWOW/Mode.lua"))("TouchWOW", ns)
local mode = ns.NewMode()
local checks = 0

local function check(time, blocked, expected, name, delay)
    checks = checks + 1
    assert(mode:WantsLook(time, blocked, delay) == expected, name)
end

check(0, false, false, "login leaves cursor visible")
mode:Toggle()
check(.1, false, true, "toggle enters free look")
mode:Hold(true)
mode:Hold(true)
check(.2, false, false, "repeat key-down does not toggle twice")
mode:Hold(false)
check(.21, false, true, "release restores free look")

check(1, true, false, "shop and bags open")
check(2, true, false, "bags still open after shop closes")
check(3, false, false, "last window starts grace period")
check(3.1, true, false, "another window opened during grace period")
check(3.2, false, false, "restart grace period")
mode:Hold(false)
check(3.3, false, false, "stray release never ends grace period")
check(3.41, false, true, "ready to resume")

mode:Hold(true)
check(4, true, false, "open panel during temporary cursor")
check(4.1, false, false, "close while still holding")
check(5, false, false, "keep temporary cursor past grace period")
mode:Hold(false)
check(5.01, false, true, "restore after explicit key-up")

mode:Toggle()
check(6, false, false, "cursor priority")
mode:Hold(true)
check(6.1, false, true, "temporary look for a healer")
check(6.2, true, false, "chat box cancels temporary look")
mode:Hold(true)
check(6.3, false, false, "ignore repeated press while typing")
check(7, false, false, "lost key-up cannot re-arm temporary look")
mode:Hold(false)
mode:Hold(true)
check(7.1, false, true, "new temporary look")
mode:Release()
mode:Hold(false)
check(7.2, false, false, "explicit release cancels a temporary look")

mode:SetLook(true)
check(8, true, false, "terrain targeting")
check(8.1, false, true, "optional zero delay", 0)
check(8.2, true, false, "dragging")
check(8.3, false, false, "resume pending")
mode:Release()
check(9, false, false, "release cancels pending restoration")
print("ModeTest OK (" .. checks .. " checks)")

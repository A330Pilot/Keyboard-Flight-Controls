
-- Keyboard Flight Controls V1.0
-- X-Plane 12 / FlyWithLua NG+

local override =
    "sim/operation/override/override_joystick"

local refs = {
    "sim/joystick/yoke_pitch_ratio",
    "sim/joystick/yoke_roll_ratio",
    "sim/joystick/yoke_heading_ratio"
}

-- 操纵速度及回中速度
local rate = {0.85, 1.0, 0.8}
local return_rate = {1.8, 2.0, 2.0}

local enabled = false
local owns = false
local held = {}
local axis = {0, 0, 0}

local profiles = {
    C172 = "ENHANCED",

    A318 = "NATIVE",
    A319 = "NATIVE",
    A320 = "NATIVE",
    A321 = "NATIVE",
    A20N = "NATIVE",
    A21N = "NATIVE",

    A332 = "NATIVE",
    A333 = "NATIVE",
    A338 = "NATIVE",
    A339 = "NATIVE",

    A342 = "NATIVE",
    A343 = "NATIVE",
    A345 = "NATIVE",
    A346 = "NATIVE",

    A359 = "NATIVE",
    A35K = "NATIVE",
    A388 = "NATIVE",

    B737 = "DIRECT",
    B738 = "DIRECT",
    B739 = "DIRECT",
    B744 = "DIRECT"
}

local selected_mode = "AUTO"

local function get_mode()
    if selected_mode ~= "AUTO" then
        return selected_mode
    end

    return profiles[PLANE_ICAO] or "DIRECT"
end

function KFC_set_mode(mode)
    KFC_center()
    selected_mode = mode
end

local function clear()
    held = {}
    axis = {0, 0, 0}
end

local function release()
    if owns then
        for i = 1, 3 do
            set(refs[i], 0)
        end
        set(override, 0)
        owns = false
    end
end

function KFC_enable()
    clear()
    enabled = true
end

function KFC_disable()
    enabled = false
    clear()
    release()
end

function KFC_center()
    clear()
    release()
end

function KFC_key(key, down)
    if enabled then
        held[key] = down
    end
end

local function approach(x, target, step)
    if x < target then
        return math.min(x + step, target)
    end
    return math.max(x - step, target)
end

function KFC_frame()
    if not enabled then return end

    local dt = math.max(0, math.min(0.1,
        get("sim/operation/misc/frame_rate_period")))

    local function b(k)
        return held[k] and 1 or 0
    end

    local target = {
        b("up") - b("down"),
        b("right") - b("left"),
        b("yaw_right") - b("yaw_left")
    }

    local active = false

    for i = 1, 3 do
        local speed = target[i] == 0
            and return_rate[i] or rate[i]

        axis[i] = approach(
            axis[i], target[i], speed * dt)

        if target[i] ~= 0 or axis[i] ~= 0 then
            active = true
        end
    end

    if not active then
        release()
        return
    end

    if not owns then
        -- 避免抢占其他插件的控制权
        if get(override) ~= 0 then
            clear()
            return
        end

        set(override, 1)
        owns = true
    end

    for i = 1, 3 do
        set(refs[i], axis[i])
    end
end

local commands = {
    {"down", "Pitch down"},
    {"up", "Pitch up"},
    {"left", "Roll left"},
    {"right", "Roll right"},
    {"yaw_left", "Rudder left"},
    {"yaw_right", "Rudder right"}
}

for _, c in ipairs(commands) do
    local on = string.format(
        'KFC_key("%s", true)', c[1])

    local off = string.format(
        'KFC_key("%s", false)', c[1])

    create_command(
        "KeyboardFlight/" .. c[1],
        "KFC: " .. c[2],
        on, on, off
    )
end

create_command(
    "KeyboardFlight/center",
    "KFC: Center all controls",
    "KFC_center()", "", ""
)

add_macro(
    "KFC: Enable keyboard flight controls",
    "KFC_enable()",
    "KFC_disable()",
    "deactivate"
)

do_every_frame("KFC_frame()")

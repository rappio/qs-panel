-- display_policy.lua: screen layout for Hyprland's Lua config, driven by the
-- panel's Displays popup.
--
-- Install: copy this file to ~/.config/hypr/display_policy.lua and add
-- `require("display_policy")` to hyprland.lua. Don't symlink it into a git
-- checkout: Hyprland reloads on config changes, and a reload while git has the
-- file removed (pull, checkout, rebase) leaves the module unloaded.
--
-- Lays out the internal (laptop) screen and the external monitors from
-- ~/.config/hypr/display_prefs.lua, which the Displays popup writes (hand
-- edits are overwritten). Re-applied at config load and whenever an external
-- monitor is added or removed.
--
-- display_prefs.lua returns:
--   {
--     laptop = "off" | "left" | "right" | "mirror",  -- with an external monitor
--     monitors = {                                    -- keyed by description
--       ["Example Corp. Monitor 27 SERIAL"] = {
--         mode = "2560x1440@144", scale = 1, transform = 0, vrr = 0,
--         disabled = false,
--       },
--     },
--   }
--   laptop: off    = external monitors only (default)
--           left   = extend, internal screen left of the external monitors
--           right  = extend, internal screen right of them
--           mirror = the external monitors mirror the internal screen
--   A monitor with disabled = true stays off. With every external monitor
--   disabled (or none connected) the internal screen is on. Screens without
--   saved settings use Hyprland's "preferred" mode and "auto" scale.
--
-- Globals (call them with `hyprctl eval`, or bind them to keys):
--   display_reload()        re-read display_prefs.lua and apply it
--   display_preview(prefs)  apply a prefs table without saving it
--   laptop_screen_toggle()  internal screen on/off until the next monitor
--                           change; refuses to turn off the only screen
--
-- Example binds for hyprland.lua (the module binds no keys itself):
--   hl.bind("XF86Display", laptop_screen_toggle, { locked = true })
--
-- Layout: external monitors go left to right from x=0 (sorted by name), so
-- they never move when the internal screen comes or goes; the internal screen
-- goes at a negative x when it is on the left. The virtual "FALLBACK" output
-- Hyprland adds when no real output is left and HEADLESS-* outputs are
-- ignored. Errors are logged to ~/.cache/display_policy.log, because Hyprland
-- drops errors raised inside timers and event handlers.

local PREFS_FILE = os.getenv("HOME") .. "/.config/hypr/display_prefs.lua"
local LOG = os.getenv("HOME") .. "/.cache/display_policy.log"

local prefs = { laptop = "off", monitors = {} }

local function load_prefs()
	local ok, p = pcall(dofile, PREFS_FILE)
	if ok and type(p) == "table" then
		prefs = p
	else
		prefs = {}
	end
	prefs.laptop = prefs.laptop or "off"
	prefs.monitors = prefs.monitors or {}
end

local function is_virtual(name)
	return name == "FALLBACK" or name:match("^HEADLESS") ~= nil
end

local function is_internal(name)
	return name:match("^eDP") ~= nil or name:match("^LVDS") ~= nil or name:match("^DSI") ~= nil
end

-- The internal screen (first by name) and the real external monitors.
local function split_monitors()
	local internal, externals = nil, {}
	local all = hl.get_monitors({ all = true }) or {}
	for _, m in ipairs(all) do
		if is_internal(m.name) and (internal == nil or m.name < internal.name) then
			internal = m
		end
	end
	for _, m in ipairs(all) do
		if m ~= internal and not is_virtual(m.name) and (internal == nil or m.name ~= internal.name) then
			externals[#externals + 1] = m
		end
	end
	table.sort(externals, function(a, b)
		return a.name < b.name
	end)
	return internal, externals
end

local function saved(m)
	return prefs.monitors[m.description] or {}
end

local function parse_mode(mode)
	if type(mode) ~= "string" then
		return nil
	end
	local w, h, r = mode:match("^(%d+)x(%d+)@?([%d.]*)")
	if not w then
		return nil
	end
	return tonumber(w), tonumber(h), tonumber(r)
end

-- Logical size of a monitor once spec (mode/scale/transform) is applied.
local function logical_size(m, spec)
	local w, h = parse_mode(spec.mode)
	w, h = w or m.width, h or m.height
	local s = tonumber(spec.scale) or m.scale
	if (tonumber(spec.transform) or m.transform or 0) % 2 == 1 then
		w, h = h, w
	end
	return math.floor(w / s + 0.5), math.floor(h / s + 0.5)
end

-- Does monitor m need spec applied? Yes when the spec differs from the one
-- last applied to that output (needed for "preferred"/"auto" and VRR, which
-- cannot be compared with the live state), or when the live state drifted
-- from it. The record is reset when the output is added or removed.
local applied = {}
local function spec_key(spec)
	local keys = {}
	for k in pairs(spec) do
		keys[#keys + 1] = k
	end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do
		out[#out + 1] = k .. "=" .. tostring(spec[k])
	end
	return table.concat(out, ",")
end
local function needs(m, spec)
	-- first sight after a config load: live state only, no extra modeset
	if applied[m.name] ~= nil and applied[m.name] ~= spec_key(spec) then
		return true
	end
	if spec.disabled then
		return m.enabled
	end
	if not m.enabled then
		return true
	end
	if spec.mirror then
		return not m.is_mirror
	end
	if m.is_mirror then
		return true
	end
	local w, h, r = parse_mode(spec.mode)
	if w and (w ~= m.width or h ~= m.height) then
		return true
	end
	if r and math.abs(r - m.refresh_rate) > 0.5 then
		return true
	end
	local s = tonumber(spec.scale) -- nil for "auto"
	if s and math.abs(s - m.scale) > 0.01 then
		return true
	end
	if (tonumber(spec.transform) or 0) ~= (m.transform or 0) then
		return true
	end
	local x, y = spec.position:match("^(-?%d+)x(-?%d+)$")
	if tonumber(x) ~= m.x or tonumber(y) ~= m.y then
		return true
	end
	return false
end

local function apply_spec(m, spec)
	if not needs(m, spec) then
		return
	end
	local rule = { output = m.name }
	for k, v in pairs(spec) do
		rule[k] = v
	end
	-- a rule without `mirror` leaves an active mirror in place; "" ends it
	if not spec.disabled and not spec.mirror then
		rule.mirror = ""
	end
	hl.monitor(rule)
	applied[m.name] = spec_key(spec)
end

-- The spec (without position) a monitor gets when it is on.
local function on_spec(m)
	local s = saved(m)
	return {
		disabled = false,
		mode = s.mode or "preferred",
		scale = s.scale or "auto",
		transform = s.transform or 0,
		vrr = s.vrr,
	}
end

local function apply_layout()
	local internal, externals = split_monitors()

	-- external monitors that should be on
	local active = {}
	for _, m in ipairs(externals) do
		if saved(m).disabled then
			apply_spec(m, { disabled = true })
		else
			active[#active + 1] = m
		end
	end

	local mode = #active > 0 and prefs.laptop or "alone"

	-- internal screen first when it is mirrored, so the mirrors have a source
	if internal and (mode == "alone" or mode == "mirror") then
		local spec = on_spec(internal)
		spec.position = "0x0"
		apply_spec(internal, spec)
	end

	-- a mirror of an output enabled in this same pass does not take: set the
	-- mirrors up in a second pass
	if mode == "mirror" and internal and not internal.enabled then
		hl.timer(apply_layout, { timeout = 500, type = "oneshot" })
		return
	end

	local x = 0
	for _, m in ipairs(active) do
		local spec = on_spec(m)
		if mode == "mirror" and internal then
			spec.mirror = internal.name
		else
			spec.position = x .. "x0"
			x = x + logical_size(m, spec)
		end
		apply_spec(m, spec)
	end

	if internal and mode ~= "alone" and mode ~= "mirror" then
		if mode == "left" or mode == "right" then
			local spec = on_spec(internal)
			local w = logical_size(internal, spec)
			spec.position = (mode == "left" and -w or x) .. "x0"
			apply_spec(internal, spec)
		else -- "off"
			apply_spec(internal, { disabled = true })
		end
	end
end

local function guarded(fn)
	return function(...)
		local ok, err = xpcall(fn, (debug and debug.traceback) or tostring, ...)
		if not ok then
			local f = io.open(LOG, "a")
			if f then
				f:write(os.date("%F %T "), tostring(err), "\n")
				f:close()
			end
		end
	end
end
apply_layout = guarded(apply_layout)

local function on_monitor_event(mon)
	local ok, name = pcall(function()
		return mon and mon.name
	end)
	if ok and name then
		applied[name] = nil
	end
	-- the internal screen's own events are ignored, so a manual toggle sticks
	-- until the next external change; FALLBACK appearing ("no real output
	-- left") does trigger the policy
	if ok and name and is_internal(name) then
		return
	end
	-- let Hyprland finish adding/removing the output before reading the list
	hl.timer(apply_layout, { timeout = 500, type = "oneshot" })
end

function display_reload()
	load_prefs()
	apply_layout()
end

function display_preview(p)
	prefs = p or {}
	prefs.laptop = prefs.laptop or "off"
	prefs.monitors = prefs.monitors or {}
	apply_layout()
end

local function toggle_internal()
	local internal, externals = split_monitors()
	if not internal then
		return
	end
	local external_on, min_x = false, nil
	for _, m in ipairs(externals) do
		if m.enabled then
			external_on = true
			min_x = math.min(min_x or m.x, m.x)
		end
	end
	if internal.enabled then
		if not external_on then
			hl.exec_cmd("notify-send -a Display 'Laptop screen' 'It is the only screen, keeping it on'")
			return
		end
		hl.monitor({ output = internal.name, disabled = true })
	else
		local spec = on_spec(internal)
		local w = logical_size(internal, spec)
		spec.output = internal.name
		spec.position = (min_x and (min_x - w) or 0) .. "x0"
		spec.mirror = ""
		hl.monitor(spec)
	end
end
laptop_screen_toggle = guarded(toggle_internal)

load_prefs()
hl.on("monitor.added", on_monitor_event)
hl.on("monitor.removed", on_monitor_event)
hl.timer(apply_layout, { timeout = 500, type = "oneshot" })

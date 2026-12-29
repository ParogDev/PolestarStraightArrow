-- Addon entry: SavedVariables, the selftest contract, the link to Polestar and /psa.
-- Polestar is someone else's addon: this file replaces one function in its namespace table (Polestar.Nav.Sample, what
-- the arrow asks 20 times a second) with one that calls the original first. The original still follows the walking
-- route, so the lines on the maps, the yards and the arrival work as before. Only the angle it returns changes.
local ADDON, ns = ...

PolestarStraightArrow = ns

local Logic = ns.Logic

ns.VERSION = "0.1.0"

-- The Polestar settings the route on the minimap needs, and their names in its options.
local ROUTE_SETTINGS = {
	{ "nav.navRouting", "Walk real paths" },
	{ "nav.routeLines", "Route lines" },
	{ "nav.minimapPins", "On the minimap" },
	{ "nav.minimapRoute", "Route on the minimap" },
}

local function print(line)
	DEFAULT_CHAT_FRAME:AddMessage("|cff33bbffPolestar Straight Arrow|r " .. line)
end

local selftest = {}
ns.selftest = selftest
ns.counters = { samples = 0, turned = 0 }

local function version()
	local ok, v = pcall(C_AddOns.GetAddOnMetadata, ADDON, "Version")
	if not ok or type(v) ~= "string" or v:find("@", 1, true) then
		return ns.VERSION
	end
	return v
end

function ns.initDB(saved)
	local db = type(saved) == "table" and saved or {}
	if db.enabled == nil then
		db.enabled = true
	end
	ns.db = db
	PolestarStraightArrowDB = db
	return db
end

local function failed(where, err)
	selftest.lastError = { where = where, error = tostring(err), at = date("%Y-%m-%d %H:%M:%S") }
	ns.status = where .. " failed: " .. tostring(err)
end

local function guard(where, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		failed(where, err)
	end
	return ok
end

-- ---------------------------------------------------------------------------------------------------------
-- The link to Polestar. Returns nil when it holds, or the sentence that names where it broke.
-- ---------------------------------------------------------------------------------------------------------
function ns.brokenLink()
	local p = _G.Polestar
	if type(p) ~= "table" then
		return "Polestar global absent: Polestar is not loaded"
	end
	if type(p.Get) ~= "function" or type(p.Set) ~= "function" then
		return "Polestar.Get or .Set absent: Polestar changed how it keeps settings"
	end
	if type(p.Nav) ~= "table" then
		return "Polestar.Nav absent: Polestar changed its navigation"
	end
	for _, fn in ipairs({ "Sample", "TargetOffset", "GetRoute" }) do
		if type(p.Nav[fn]) ~= "function" then
			return "Polestar.Nav." .. fn .. " absent: Polestar changed its navigation"
		end
	end
	if type(p.Compat) ~= "table" or type(p.Compat.GetPlayerWorldPosition) ~= "function" then
		return "Polestar.Compat.GetPlayerWorldPosition absent: Polestar changed how it reads your position"
	end
	return nil
end

-- ---------------------------------------------------------------------------------------------------------
-- The arrow
-- ---------------------------------------------------------------------------------------------------------
local function readable(v)
	return type(v) == "number" and not (issecretvalue and issecretvalue(v))
end

-- North and west yards from the player to what the arrow should point at; nil leaves Polestar's own aim.
local function wanted()
	local Nav = _G.Polestar.Nav
	local legs, index = Nav.GetRoute()
	if legs then
		local to, last = Logic.walkEnd(legs, index)
		if not to then
			return nil
		end
		if not last then
			local c, x, y = _G.Polestar.Compat.GetPlayerWorldPosition()
			if readable(c) and readable(x) and readable(y) and c == to.c then
				return to.wx - x, to.wy - y
			end
			return nil
		end
	end
	return Nav.TargetOffset()
end

-- Nav.Sample's returns, with the angle and offsets of a walk ("travel", or "routing" while its path is searched)
-- turned to the straight way. Every other state (arrived, a ride to take, a taxi, an instance) passes untouched.
local function straighten(state, dist, angle, dn, dw, ...)
	ns.counters.samples = ns.counters.samples + 1
	if not (ns.db.enabled and (state == "travel" or state == "routing")) then
		return state, dist, angle, dn, dw, ...
	end
	if not (readable(angle) and readable(dn) and readable(dw)) then
		return state, dist, angle, dn, dw, ...
	end
	local ok, toN, toW = pcall(wanted)
	if not ok then
		failed("wanted", toN)
	elseif readable(toN) and readable(toW) then
		ns.counters.turned = ns.counters.turned + 1
		return state, dist, Logic.turn(angle, dn, dw, toN, toW), toN, toW, ...
	end
	return state, dist, angle, dn, dw, ...
end

function ns.hook()
	if ns.hooked then
		return true
	end
	local broken = ns.brokenLink()
	if broken then
		ns.status = broken
		return false
	end
	local Nav = _G.Polestar.Nav
	local original = Nav.Sample
	Nav.Sample = function(...)
		return straighten(original(...))
	end
	ns.hooked = true
	return true
end

-- Without "Walk real paths" there is no route to draw. Turned on once; a player who turns it off later keeps it off.
function ns.routeOn()
	if not ns.hooked or ns.db.routeSet or not ns.db.enabled then
		return
	end
	ns.db.routeSet = true
	if _G.Polestar.Get("nav.navRouting") == false then
		_G.Polestar.Set("nav.navRouting", true)
		print('turned on "Walk real paths" in Polestar, so the route shows on the minimap.')
	end
end

-- The names of the Polestar settings that are off and hide the route on the minimap.
function ns.routeHiddenBy()
	local off = {}
	if not ns.hooked then
		return off
	end
	for _, s in ipairs(ROUTE_SETTINGS) do
		if not _G.Polestar.Get(s[1]) then
			off[#off + 1] = s[2]
		end
	end
	return off
end

-- ---------------------------------------------------------------------------------------------------------
-- Selftest (docs: the SavedVariables read-back after a reload)
-- ---------------------------------------------------------------------------------------------------------
function selftest.snapshot(phase)
	local okB, buildVersion, buildNumber, _, interface = pcall(GetBuildInfo)
	local okV, polestarVersion = pcall(C_AddOns.GetAddOnMetadata, "Polestar", "Version")
	ns.db.selftest = {
		phase = phase,
		version = version(),
		build = okB and (tostring(buildVersion) .. "." .. tostring(buildNumber)) or "GetBuildInfo failed",
		interface = okB and interface or nil,
		project = WOW_PROJECT_ID,
		loadedAt = selftest.loadedAt,
		savedAt = date("%Y-%m-%d %H:%M:%S"),
		status = ns.status,
		polestarVersion = okV and polestarVersion or nil,
		hooked = ns.hooked or false,
		enabled = ns.db.enabled,
		routeHiddenBy = ns.routeHiddenBy(),
		counters = { samples = ns.counters.samples, turned = ns.counters.turned },
		lastError = selftest.lastError,
	}
	return ns.db.selftest
end

-- ---------------------------------------------------------------------------------------------------------
-- /psa
-- ---------------------------------------------------------------------------------------------------------
function ns.statusLines()
	local out = {
		("%s: %s"):format(version(), ns.db.enabled and "on, the arrow points straight" or "off, Polestar's own arrow"),
	}
	if ns.status then
		out[#out + 1] = "  " .. ns.status
	end
	local off = ns.routeHiddenBy()
	if #off > 0 then
		out[#out + 1] = "  No route on the minimap: turned off in Polestar: " .. table.concat(off, ", ")
	end
	out[#out + 1] = "  /psa on | off"
	return out
end

SLASH_POLESTARSTRAIGHTARROW1 = "/psa"
SlashCmdList.POLESTARSTRAIGHTARROW = function(msg)
	local cmd = (type(msg) == "string" and msg or ""):match("^%s*(%S*)"):lower()
	if cmd == "on" or cmd == "off" then
		ns.db.enabled = cmd == "on"
		guard("routeOn", ns.routeOn)
	end
	for _, line in ipairs(ns.statusLines()) do
		print(line)
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- Wiring
-- ---------------------------------------------------------------------------------------------------------
local frame = CreateFrame("Frame")
ns.frame = frame
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "ADDON_LOADED" then
		if ... == ADDON then
			ns.initDB(PolestarStraightArrowDB)
		end
	elseif event == "PLAYER_LOGIN" then
		selftest.loadedAt = date("%Y-%m-%d %H:%M:%S")
		guard("hook", ns.hook)
		guard("routeOn", ns.routeOn)
		guard("snapshot", selftest.snapshot, "login")
	elseif event == "PLAYER_LOGOUT" then
		guard("snapshot", selftest.snapshot, "logout")
	end
end)

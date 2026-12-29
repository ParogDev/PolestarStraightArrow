-- Minimal WoW client globals so the addon loads under busted, plus a stand-in for Polestar's navigation.
-- Dumb tables, not a client; the real check is the in-game reload.
local M = {}

local function newFrame()
	local f = { _events = {} }
	function f:RegisterEvent(e)
		self._events[e] = true
	end
	function f:SetScript(k, fn)
		self["_" .. k] = fn
	end
	M.frames[#M.frames + 1] = f
	return f
end

-- The player stands at (0, 0) on continent 1 facing north, so an angle is the bearing itself (west = +pi/2).
local function newPolestar()
	local p = { settings = {} }
	function p.Get(path)
		local v = p.settings[path]
		if v == nil then
			return true
		end
		return v
	end
	function p.Set(path, value)
		p.settings[path] = value
	end
	p.Compat = {
		GetPlayerWorldPosition = function()
			return 1, 0, 0
		end,
	}
	p.Nav = {
		Sample = function(...)
			M.sampleArgs = { ... }
			return unpack(M.sample, 1, 7)
		end,
		TargetOffset = function()
			return M.offset[1], M.offset[2]
		end,
		GetRoute = function()
			return M.legs, M.index
		end,
	}
	return p
end

function M.install(withPolestar)
	M.frames, M.chat = {}, {}
	M.sample, M.offset, M.legs, M.index = { "none" }, {}, nil, nil
	_G.CreateFrame = newFrame
	_G.DEFAULT_CHAT_FRAME = {
		AddMessage = function(_, line)
			M.chat[#M.chat + 1] = line
		end,
	}
	_G.SlashCmdList = {}
	_G.WOW_PROJECT_ID = 18
	_G.issecretvalue = function(v)
		return v == M.secret and v ~= nil
	end
	M.secret = nil
	_G.GetBuildInfo = function()
		return "1.60.1", "70938", "Dec 1 2026", 16001
	end
	_G.C_AddOns = {
		GetAddOnMetadata = function(name)
			return name == "Polestar" and "0.5.1" or "@project-version@"
		end,
	}
	_G.date = os.date
	_G.Polestar = withPolestar ~= false and newPolestar() or nil
	_G.PolestarStraightArrow = nil
	_G.PolestarStraightArrowDB = nil
	return M
end

function M.fire(event, ...)
	for _, f in ipairs(M.frames) do
		if f._OnEvent and f._events[event] then
			f._OnEvent(f, event, ...)
		end
	end
end

-- Loads the addon in TOC order with (ADDON_NAME, namespace) as varargs, then logs in the way the client does.
function M.login(saved)
	local ns = {}
	for _, f in ipairs({ "Logic.lua", "Core.lua" }) do
		assert(loadfile(f))("PolestarStraightArrow", ns)
	end
	_G.PolestarStraightArrowDB = saved
	M.fire("ADDON_LOADED", "PolestarStraightArrow")
	M.fire("PLAYER_LOGIN")
	return ns
end

return M

local mock = require("tests.wow_mock")

local pi = math.pi

-- Polestar aims along the path: 10 yd west of the player (+pi/2), 300 yd of path left.
local function onPath(state)
	return { state or "travel", 300, pi / 2, 0, 10, true, "extra" }
end

local function sample(...)
	return { _G.Polestar.Nav.Sample(...) }
end

describe("the arrow", function()
	before_each(function()
		mock.install()
	end)

	it("points straight at the target and keeps the yards of the path", function()
		mock.login()
		mock.sample, mock.offset = onPath(), { 100, 0 }
		local r = sample(1, 2, 3, false)
		assert.are.equal("travel", r[1])
		assert.are.equal(300, r[2])
		assert.is_near(0, r[3], 1e-9)
		assert.are.same({ 100, 0, true, "extra" }, { r[4], r[5], r[6], r[7] })
		assert.are.same({ 1, 2, 3, false }, mock.sampleArgs)
	end)

	it("keeps the player's facing in the angle", function()
		mock.login()
		-- facing west: the path's aim is dead ahead, the target to the north is a quarter turn right
		mock.sample, mock.offset = { "travel", 300, 0, 0, 10, true }, { 100, 0 }
		assert.is_near(-pi / 2, sample()[3], 1e-9)
	end)

	it("points at the end of a walk cut into pieces, before the next ride", function()
		mock.login()
		mock.legs = {
			{ kind = "walk", to = { c = 1, wx = 0, wy = 10 } },
			{ kind = "walk", to = { c = 1, wx = -50, wy = 0 } },
			{ kind = "fly", to = { c = 1, wx = 900, wy = 900 } },
			{ kind = "walk", to = { c = 1, wx = 999, wy = 999 } },
		}
		mock.index, mock.sample, mock.offset = 1, onPath(), { 999, 999 }
		local r = sample()
		assert.is_near(pi, math.abs(r[3]), 1e-9)
		assert.are.same({ -50, 0 }, { r[4], r[5] })
	end)

	it("points at the target itself on the route's last walk", function()
		mock.login()
		mock.legs = { { kind = "fly", to = {} }, { kind = "walk", to = { c = 1, wx = 5, wy = 5 } } }
		mock.index, mock.sample, mock.offset = 2, onPath(), { 100, 0 }
		assert.is_near(0, sample()[3], 1e-9)
	end)

	it("leaves every state but a walk alone", function()
		mock.login()
		mock.offset = { 100, 0 }
		for _, state in ipairs({ "arrived", "instruction", "search", "far" }) do
			mock.sample = onPath(state)
			assert.are.same(onPath(state), sample())
		end
	end)

	it("leaves the aim alone while the way to a ride waits, on another continent, or with a secret angle", function()
		mock.login()
		mock.sample, mock.offset = onPath("routing"), { 100, 0 }
		mock.legs, mock.index = { { kind = "fly", to = {} } }, 1
		assert.are.same(onPath("routing"), sample())
		mock.legs = { { kind = "walk", to = { c = 0, wx = 1, wy = 1 } }, { kind = "fly", to = {} } }
		assert.are.same(onPath("routing"), sample())
		mock.legs, mock.secret = nil, pi / 2
		assert.are.same(onPath("routing"), sample())
	end)

	it("falls back to Polestar's aim and records the error when Polestar breaks", function()
		local ns = mock.login()
		mock.sample = onPath()
		_G.Polestar.Nav.TargetOffset = function()
			error("boom")
		end
		assert.are.same(onPath(), sample())
		assert.is_truthy(ns.selftest.lastError.error:find("boom"))
	end)

	it("goes back to Polestar's own with /psa off", function()
		mock.login()
		mock.sample, mock.offset = onPath(), { 100, 0 }
		_G.SlashCmdList.POLESTARSTRAIGHTARROW("off")
		assert.are.same(onPath(), sample())
		_G.SlashCmdList.POLESTARSTRAIGHTARROW("on")
		assert.is_near(0, sample()[3], 1e-9)
	end)
end)

describe("Walk real paths", function()
	it("is turned on once, and stays off when the player turns it off later", function()
		mock.install()
		_G.Polestar.settings["nav.navRouting"] = false
		mock.login()
		assert.is_true(_G.Polestar.settings["nav.navRouting"])
		assert.are.equal(1, #mock.chat)
		local saved = _G.PolestarStraightArrowDB

		mock.install()
		_G.Polestar.settings["nav.navRouting"] = false
		local ns = mock.login(saved)
		assert.is_false(_G.Polestar.settings["nav.navRouting"])
		assert.are.same({ "Walk real paths" }, ns.routeHiddenBy())
	end)
end)

describe("without Polestar", function()
	it("names the broken link in the selftest", function()
		mock.install(false)
		local ns = mock.login()
		assert.is_false(ns.db.selftest.hooked)
		assert.is_truthy(ns.db.selftest.status:find("Polestar is not loaded"))
	end)
end)

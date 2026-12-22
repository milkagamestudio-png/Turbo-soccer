local _AUTH_TOKEN = "191c499d7208ace44a1d49e1"
if getgenv then
	getgenv()._TS_AUTH = _AUTH_TOKEN
end
local b = {
	["selected"] = "xebec_ssl",
	["slots"] = { "xebec_ssl", "mech", "eagle_multi" },
	["setting"] = false,
	["closed"] = false,
}
b["catalog"] = game:GetService("HttpService"):JSONDecode(
	'[{"id": "xebec_ssl", "name": "Xebec SSL (1s/2s/3s)", "slot": "xebec"}, {"id": "mech", "name": "Mech (SSL 1v1)", "slot": "mech"}, {"id": "nexto", "name": "Nexto (GC All)", "slot": "nexto"}, {"id": "tiramisu_new", "name": "Tiramisu (1s New)", "slot": "xebec"}, {"id": "tiramisu_bump", "name": "Tiramisu Bump (1s)", "slot": "xebec"}, {"id": "sissy_1s", "name": "Sissy (1s)", "slot": "xebec"}, {"id": "sissy_2s", "name": "Sissy (2s)", "slot": "xebec"}, {"id": "eagle_multi", "name": "Eagle (1s Multi Reset)", "slot": "xebec"}, {"id": "eagle_musty", "name": "Eagle (1s Musty)", "slot": "xebec"}, {"id": "eagle_latest", "name": "Eagle (1s Latest)", "slot": "xebec"}, {"id": "kiss_2s", "name": "Kiss (2s SSL)", "slot": "xebec"}, {"id": "kiss_3s", "name": "Kiss (3s)", "slot": "xebec"}, {"id": "tiramisu_preflip", "name": "Tiramisu Preflip (SSL 1s)", "slot": "xebec"}, {"id": "kiss_v2", "name": "Kiss V2 (SSL 2s)", "slot": "xebec"}, {"id": "galactus", "name": "amustycow (1s/2s/3s)", "slot": "xebec"}]'
)
b["byId"] = {}
b["byLabel"] = {}
b["labels"] = {}
for c, d in ipairs(b["catalog"]) do
	b["byId"][d["id"]] = d
	b["byLabel"][d["name"]] = d["id"]
	b["labels"][#b["labels"] + 1] = d["name"]
end
function b.label()
	return b["byId"][b.selected]["name"]
end
function b.snapshot()
	return { ["schema"] = 1, ["selected"] = b.selected, ["slots"] = { b["slots"][1], b["slots"][2], b["slots"][3] } }
end
function b.restore(c)
	if type(c) ~= "table" or c["schema"] ~= 1 then
		return
	end
	if b["byId"][c["selected"]] then
		b["selected"] = c["selected"]
	end
	if type(c.slots) == "table" then
		for d = 1, 3 do
			if b["byId"][c["slots"][d]] then
				b["slots"][d] = c["slots"][d]
			end
		end
	end
end
function b.save()
	if not b["path"] then
		return
	end
	local c = b["snapshot"]()
	if getgenv then
		getgenv()[b["cacheKey"]] = c
	end
	if type(writefile) ~= "function" then
		return
	end
	pcall(function()
		if type(makefolder) == "function" then
			pcall(makefolder, "BLASHEY")
		end
		local d = game:GetService("HttpService"):JSONEncode(c)
		if b["lastGood"] then
			writefile(b["path"] .. ".backup", b["lastGood"])
		end
		writefile(b["path"], d)
		if not b.lastGood then
			writefile(b["path"] .. ".backup", d)
		end
		b["lastGood"] = d
	end)
end
function b.load()
	local c = game:GetService("Players")["LocalPlayer"]
	b.cacheKey = "BLASHEYBotSlots_" .. tostring(game["GameId"]) .. "_" .. tostring(c["UserId"])
	b["path"] = "BLASHEY/bots-" .. tostring(game["GameId"]) .. "-" .. tostring(c["UserId"]) .. ".json"
	if type(readfile) == "function" then
		for d, e in ipairs({ b["path"], b["path"] .. ".backup" }) do
			local f, g = pcall(readfile, e)
			if f and type(g) == "string" and #g < 32768 then
				local h, i = pcall(function()
					return game:GetService("HttpService"):JSONDecode(g)
				end)
				if h and type(i) == "table" and i["schema"] == 1 then
					b["restore"](i)
					b["lastGood"] = g
					return
				end
			end
		end
	end
	if getgenv then
		b["restore"](getgenv()[b["cacheKey"]])
	end
end
function b.close()
	b["save"]()
	b["closed"] = true
end
function b.select(c, d, e)
	if b["closed"] or not b["byId"][c] then
		return false
	end
	local f = c ~= b["selected"]
	b["selected"] = c
	b["choose"](b["byId"][c]["slot"])
	if d then
		b["setRunning"](true)
	end
	if b["dropdown"] then
		b["setting"] = true
		pcall(function()
			b["dropdown"]:Set({ b["label"]() })
		end)
		b["setting"] = false
	end
	b.save()
	if not e and (f or d) then
		b["notify"]("Bot", b["label"]() .. (b["getRunning"]() and " playing" or " selected"))
	end
	return true
end
function b.quick(c)
	local d = b["slots"][c]
	if b["closed"] or not b["byId"][d] then
		return false
	end
	if b["selected"] == d and b["getRunning"]() then
		b.setRunning(false)
		b["save"]()
		b["notify"]("Bot paused", b["label"]() .. " paused")
	else
		b["select"](d, true)
	end
	return true
end
function b.mount(c, d, e, f, g)
	b["choose"] = d
	b["getRunning"] = e
	b["setRunning"] = f
	b["notify"] = g
	b["load"]()
	d(b["byId"][b["selected"]]["slot"])
	b["setting"] = true
	b["dropdown"] = c:CreateDropdown({
		["name"] = "Bot",
		["options"] = b["labels"],
		["currentOption"] = { b["label"]() },
		["multipleOptions"] = false,
		["callback"] = function(h)
			if b["setting"] then
				return
			end
			local i = type(h) == "table" and h[1] or h
			b["select"](b["byLabel"][i], false)
		end,
	})
	b["slotControls"] = {}
	for h = 1, 3 do
		local i = h
		b["slotControls"][h] = c:CreateDropdown({
			["name"] = "F" .. h .. " Bot",
			["options"] = b["labels"],
			["currentOption"] = { b.byId[b["slots"][h]]["name"] },
			["multipleOptions"] = false,
			["callback"] = function(j)
				if b["setting"] or b["closed"] then
					return
				end
				local k = type(j) == "table" and j[1] or j
				local l = b["byLabel"][k]
				if l then
					b["slots"][i] = l
					b["save"]()
				end
			end,
		})
	end
	b["setting"] = false
	c:CreateText({ ["text"] = "F1-F3: play your assigned bot; press again to pause. F6: toggle bot control." })
	b["save"]()
end
function b.extra(c, d)
	local e = { ["schema"] = 1 }
	if type(c) ~= "table" then
		return e
	end
	d = d or {}
	local function number(f, g, h)
		local i = c[g]
		if type(i) ~= "number" and h then
			i = c[h]
		end
		if type(i) == "number" and i == i and math["abs"](i) < 1e8 then
			e[f] = i
		end
	end
	local function flag(f, g, h)
		local i = c[g]
		if type(i) ~= "boolean" and h then
			i = c[h]
		end
		if type(i) == "boolean" then
			e[f] = i
		end
	end
	number("boost_time", "timeSpentBoosting")
	number("jump_time", "jumpTime")
	number("flip_time", "flipTime")
	number("total_air_time", "airTime")
	number("air_time_since_jump", "airTimeSinceJump", d["sinceJump"])
	number("demo_timer", "demoRespawnTimer")
	number("handbrake", "handbrakeVal")
	flag("on_ground", "isOnGround", d["ground"])
	flag("has_jumped", "hasJumped", d["jumped"])
	flag("has_double_jumped", "hasDoubleJumped", d["doubled"])
	flag("has_flipped", "hasFlipped", d["flipped"])
	flag("is_demoed", "isDemoed")
	flag("is_flipping", "isFlipping")
	flag("supersonic", "isSupersonic")
	if type(c["worldContact"]) == "table" then
		local f = c["worldContact"]
		if type(f["hasContact"]) == "boolean" then
			e["world_contact"] = f["hasContact"]
		end
		if f["contactNormal"] then
			local g, h = pcall(function()
				return { f["contactNormal"]["X"], f["contactNormal"]["Y"], f["contactNormal"]["Z"] }
			end)
			if g then
				e["contact_normal"] = h
			end
		end
	end
	if c.flipRelTorque then
		local f, g = pcall(function()
			return { c["flipRelTorque"]["X"], c.flipRelTorque["Y"], c["flipRelTorque"]["Z"] }
		end)
		if f and #g == 3 and type(g[1]) == "number" and type(g[2]) == "number" and type(g[3]) == "number" then
			e.flip_torque = g
		end
	end
	if
		e["on_ground"] ~= nil
		and e["has_double_jumped"] ~= nil
		and e["has_flipped"] ~= nil
		and e["air_time_since_jump"] ~= nil
	then
		e["has_flip"] = e.on_ground
			or (not e["has_double_jumped"] and not e["has_flipped"] and e.air_time_since_jump < 1.25)
	end
	return e
end
local c = {
	["maxDots"] = 160,
	["spacingUU"] = 55,
	["diameterUU"] = 9,
	["color"] = Color3["fromRGB"](235, 245, 255),
	["goalColor"] = Color3.fromRGB(255, 65, 75),
}
function c.hide(d)
	for e = 1, #d do
		d[e].Transparency = 1
	end
end
function c.crossesGoal(d, e, f)
	f = f or {}
	local g = f["BALL_RADIUS"] or 91.25
	local h = (f.FIELD_HALF_LENGTH or f["HALF_LENGTH"] or 5120) + g
	local i = f.MOUTH_HALF_WIDTH or 893
	local j = f["MOUTH_HEIGHT"] or f["GOAL_HEIGHT"] or 642.775
	local k = e["Y"] >= 0 and 1 or -1
	local l, m = d["Y"] * k, e["Y"] * k
	if l < h and m >= h then
		local n = (h - l) / (m - l)
		local o = d["X"] + (e["X"] - d["X"]) * n
		local p = d["Z"] + (e["Z"] - d["Z"]) * n
		if math["abs"](o) <= i - g and p >= g * 0.5 and p <= j - g then
			return true
		end
	end
	return false
end
function c.draw(d, e, f, g, h, i, j)
	local k = d["_world"] or {}
	d["_world"] = k
	table["clear"](k)
	local l = d["_lengths"] or {}
	d["_lengths"] = l
	table["clear"](l)
	local m = 0
	for n = 1, #f do
		k[n] = g(f[n])
		if n > 1 then
			l[n - 1] = (k[n] - k[n - 1]).Magnitude
			m = m + l[n - 1]
		end
	end
	if #k < 2 or m < 0.01 or m ~= m or m == math["huge"] or h <= 0 then
		c["hide"](d)
		return
	end
	local n = math["max"](c["spacingUU"] * j, m / (c["maxDots"] - 1))
	local o = math["min"](c["maxDots"], math.floor(m / n) + 1)
	local p = i and c["goalColor"] or c["color"]
	local q = 1 - math["clamp"](h, 0, 100) / 100
	local r = c["diameterUU"] * j
	local s, t = 1, 0
	for u = 1, o do
		local v = (u - 1) * n
		while s < #k - 1 and t + l[s] < v do
			t = t + l[s]
			s = s + 1
		end
		local w = l[s]
		local x = w > 0.0001 and math["clamp"]((v - t) / w, 0, 1) or 0
		local y = d[u]
		if not y then
			y = Instance["new"]("Part")
			y["Name"] = "PredictionDot"
			y["Shape"] = Enum["PartType"]["Ball"]
			y["Anchored"] = true
			y["CanCollide"] = false
			y["CanTouch"] = false
			y["CanQuery"] = false
			y["CastShadow"] = false
			y["Material"] = Enum["Material"]["SmoothPlastic"]
			y["Parent"] = e
			d[u] = y
		end
		y["Size"] = Vector3.new(r, r, r)
		y["Position"] = k[s] + (k[s + 1] - k[s]) * x
		y["Color"] = p
		y["Transparency"] = q
	end
	for u = o + 1, #d do
		d[u]["Transparency"] = 1
	end
end
local d = {}
function d.neutral()
	return { 0, 0, 0, 0, 0, 0, 0, 0 }
end
function d.new()
	return setmetatable(
		{ ["status"] = "Ready", ["focused"] = true, ["lastInput"] = os["clock"]() },
		{ ["__index"] = d }
	)
end
function d:reset()
	self["stage"] = nil
	self["started"] = nil
	self["cachedTick"] = nil
	self["output"] = nil
	self["previousF"] = nil
	self["previousR"] = nil
	self.previousTime = nil
end
function d:retreat(e)
	local f = self["neutral"]()
	if not e["ground"] or not e["pos"] or not e["forward"] or not e["velocity"] then
		return f
	end
	local g = (e["team"] == 1 and 1 or -1) * 3800
	local h, i = -e["pos"]["X"], g - e["pos"]["Y"]
	local j = math["sqrt"](h * h + i * i)
	local k = e["forward"]["X"] * h + e["forward"]["Y"] * i
	local l = e["forward"]["Y"] * h - e["forward"]["X"] * i
	local m = math["atan2"](l, k)
	local n = e["velocity"]["X"] * e["forward"]["X"] + e["velocity"]["Y"] * e["forward"]["Y"]
	f[2] = math["clamp"](-m * 2.2, -1, 1)
	if j < 500 then
		f[1] = math["abs"](n) > 90 and (n > 0 and -1 or 1) or 0
		f[2] = 0
	elseif math["abs"](m) > 1.6 then
		f[1] = 0.35
	elseif n > math["min"](1400, math["max"](250, j)) then
		f[1] = -0.4
	else
		f[1] = j < 1000 and 0.45 or 1
	end
	return f
end
function d:horse(e)
	if not e["pos"] or not e["forward"] or not e["up"] or not e["right"] then
		self:reset()
		return nil
	end
	if self.session ~= e["session"] then
		self:reset()
		self["session"] = e["session"]
	end
	if self.cachedTick == e["tick"] and self["output"] then
		return self["output"]
	end
	local f = e.horseProfile == "bloxx"
	local g, h, i, j = 12, 18, 24, 144
	local k, l = 10, 16
	if f then
		g, h, i, j = 3, 6, 12, 12
		k, l = 8, 12
	end
	local m = self["neutral"]()
	if e["pos"]["Z"] > 250 or e["up"]["Z"] < 0.15 then
		self["stage"] = "recover"
		self["status"] = "Horsedash: release key to retry"
	elseif not self["stage"] then
		if not e["ground"] then
			return nil
		end
		if
			e["velocity"]
			and e["velocity"]["X"] * e["velocity"]["X"] + e["velocity"]["Y"] * e.velocity["Y"] > 350 * 350
		then
			local n = e["velocity"]["X"] * e["forward"]["X"] + e["velocity"]["Y"] * e.forward["Y"]
			m[1] = n > 0 and -1 or 1
			self["status"] = "Horsedash: slowing for setup"
			self["cachedTick"] = e["tick"]
			self["output"] = m
			return m
		end
		self["stage"] = "hop"
		self.started = e["tick"]
		self["lastDash"] = nil
		self["side"] = 1
	end
	if self["stage"] ~= "recover" then
		local n = e["tick"] - self["started"]
		if n < g then
			self["stage"] = "hop"
			m[6] = 1
		elseif n < h then
			self["stage"] = "pitch"
			m[3] = -1
		elseif n < i then
			self["stage"] = "roll"
			m[5] = 1
		elseif n < j then
			self["stage"] = "settle"
		else
			self["stage"] = "chain"
			local o = self["lastDash"] and e["tick"] - self["lastDash"] or math["huge"]
			local p = (e["front"] or 0) + (e["rear"] or 0)
			if o >= l and e["flip"] and not e["ground"] and p > 0 then
				self["side"] = e["forward"]["Z"] < 0 and 1 or -1
				self["lastDash"] = e.tick
				o = 0
			end
			m[3] = (self["lastDash"] or not f) and (o < k and self["side"] or -self["side"]) or 0
			m[6] = o < k and 1 or 0
		end
		self["status"] = "Horsedash: " .. self["stage"]
	end
	self["cachedTick"] = e["tick"]
	self["output"] = m
	return m
end
function d:choose(e)
	if self["wasGoal"] ~= e["goal"] then
		self:reset()
		self["wasGoal"] = e["goal"]
	end
	if e["demo"] then
		self:reset()
		return nil
	end
	if e["blocked"] then
		self:reset()
		self["status"] = "Waiting for live play"
		return e["botEnabled"] and self.neutral() or nil
	end
	if e["goal"] then
		if e["botEnabled"] and e["afterGoal"] == "Horsedash" then
			return self:horse(e) or self["neutral"]()
		end
		self:reset()
		self["status"] = "After goal"
		if e["botEnabled"] then
			return e["afterGoal"] == "Stop" and self["neutral"]() or self:retreat(e)
		end
		return nil
	end
	if
		e["focusedText"]
		or (not self["focused"] and not (e["antiAfk"] and not e["botEnabled"] and self:isIdle(e["now"])))
	then
		self:reset()
		return nil
	end
	if e["horseHeld"] and e["horseEnabled"] then
		return self:horse(e) or self.neutral()
	end
	if e["antiAfk"] and not e["botEnabled"] and self:isIdle(e["now"]) and e.ground then
		self:reset()
		local f = e["now"] - self["lastInput"] - 10
		if f % 20 < 2 then
			local g = self["neutral"]()
			g[1] = 0.35
			g[2] = math["floor"](f / 20) % 2 == 0 and 0.4 or -0.4
			self["status"] = "Anti-AFK"
			return g
		end
		self["status"] = "Anti-AFK: waiting"
		return nil
	end
	self:reset()
	self["status"] = "Ready"
	return nil
end
function d:isIdle(e)
	return not (self["heldInputs"] and next(self["heldInputs"])) and e - (self["lastInput"] or e) >= 10
end
function d:bindActivity(e, f)
	self.heldInputs = {}
	local function activity()
		self["lastInput"] = os["clock"]()
	end
	local function id(g)
		return g["UserInputType"]["Name"] .. ":" .. g["KeyCode"]["Name"]
	end
	f[#f + 1] = e["InputBegan"]:Connect(function(g)
		activity()
		local h = g["UserInputType"]["Name"]
		if h == "Keyboard" or h:find("MouseButton") or h:find("Gamepad") or h == "Touch" then
			self["heldInputs"][h == "Touch" and g or id(g)] = true
		end
	end)
	f[#f + 1] = e.InputEnded:Connect(function(g)
		self["heldInputs"][g["UserInputType"]["Name"] == "Touch" and g or id(g)] = nil
		activity()
	end)
	f[#f + 1] = e["InputChanged"]:Connect(function(g)
		local h = g["UserInputType"]["Name"]
		if h == "MouseMovement" then
			if g["Delta"]["Magnitude"] > 1 then
				activity()
			end
		elseif h:find("Gamepad") then
			if g["Position"]["Magnitude"] > 0.15 then
				self.heldInputs[id(g)] = true
				activity()
			else
				self["heldInputs"][id(g)] = nil
				activity()
			end
		elseif h == "MouseWheel" or h == "Touch" then
			activity()
		end
	end)
end
function d:bindFocus(e, f)
	f[#f + 1] = e["WindowFocusReleased"]:Connect(function()
		self["focused"] = false
		self:reset()
	end)
	f[#f + 1] = e["WindowFocused"]:Connect(function()
		self.focused = true
	end)
end
local e = {}
function e.new()
	return setmetatable({ ["nextAt"] = 0, ["delay"] = 1, ["done"] = false, ["count"] = 0 }, { ["__index"] = e })
end
function e:due(f, g)
	if self["done"] and g then
		return false
	end
	if f < self["nextAt"] then
		return false
	end
	self["done"] = true
	self["count"] = self["count"] + 1
	self["nextAt"] = f + self["delay"]
	self["delay"] = math["min"](15, self["delay"] * 2)
	return true
end
local f = {}
function f.new()
	return setmetatable(
		{
			["manualUntil"] = 0,
			["nextAt"] = 0,
			["pending"] = nil,
			["touched"] = setmetatable({}, { ["__mode"] = "k" }),
			["status"] = "Off",
		},
		{ ["__index"] = f }
	)
end
function f:manual(g)
	self["manualUntil"] = g + 3
	self["pending"] = nil
	self["boostTarget"] = nil
end
local function dot(g, h)
	return g["X"] * h["X"] + g["Y"] * h["Y"] + g["Z"] * h["Z"]
end
local function distance2(g, h)
	local i, j, k = g["X"] - h["X"], g["Y"] - h["Y"], g["Z"] - h["Z"]
	return i * i + j * j + k * k
end
function f:decision(g)
	if g["phase"] == "countdown" and g["fidget"] then
		self["boostTarget"] = nil
		if not self["kickoffAt"] then
			self["kickoffAt"] = g.now
		end
		local h = math["floor"]((g["now"] - self["kickoffAt"]) / 0.12)
		return h >= 8 or h % 2 == 0, "Kickoff", true
	end
	self["kickoffAt"] = nil
	local h, i, j = g["ball"]["X"] - g["pos"]["X"], g["ball"]["Y"] - g["pos"]["Y"], g["ball"]["Z"] - g["pos"]["Z"]
	local k = h * g["forward"]["X"] + i * g["forward"]["Y"] + j * g["forward"]["Z"]
	local l = h * g["right"]["X"] + i * g["right"]["Y"] + j * g["right"]["Z"]
	local m = h * g["up"]["X"] + i * g["up"]["Y"] + j * g["up"]["Z"]
	local n = g["ground"]
		and g["pos"]["Z"] < 150
		and k > -100
		and k < 180
		and math["abs"](l) < 125
		and m > 60
		and m < 250
	if n and g.ballVelocity and g["velocity"] then
		n = distance2(g["ballVelocity"], g["velocity"]) < 500 * 500
	end
	if n then
		self["boostTarget"] = nil
		return false, "Dribble", false
	end
	local o = g["velocity"] and dot(g["velocity"], g["forward"]) or 0
	if g["ground"] and o > 1100 and h * h + i * i + j * j > 750 * 750 then
		for p, q in ipairs(g["opponents"] or {}) do
			local r, s, t = q["X"] - g["pos"]["X"], q["Y"] - g["pos"]["Y"], q["Z"] - g["pos"]["Z"]
			local u = math["sqrt"](r * r + s * s + t * t)
			if
				u > 50
				and u < 900
				and (r * g["forward"]["X"] + s * g["forward"]["Y"] + t * g["forward"]["Z"]) / u > 0.95
			then
				self["boostTarget"] = nil
				return false, "Bump", false
			end
		end
	end
	local p = self["boostTarget"] ~= nil
	local q = g["boostCamera"] ~= false
		and g["ground"]
		and g["pos"]["Z"] < 130
		and o > 500
		and type(g["boost"]) == "number"
		and g["boost"] < 80
		and h * h + i * i + j * j > 1000 * 1000
	if q and g["ballVelocity"] then
		local r = g.team == 1 and 1 or -1
		if
			(g["team"] == 0 or g["team"] == 1)
			and g["ball"]["Y"] * r > 1600
			and g.ballVelocity["Y"] * r > 500
			and math["abs"](g["ball"]["X"]) < 2000
		then
			q = false
		end
		local s, t, u =
			g["ballVelocity"]["X"] - g["velocity"]["X"],
			g["ballVelocity"]["Y"] - g["velocity"]["Y"],
			g.ballVelocity["Z"] - g["velocity"]["Z"]
		local v = s * s + t * t + u * u
		local w = v > 1 and math.clamp(-(h * s + i * t + j * u) / v, 0, 1.4) or 0
		local x, y, z = h + s * w, i + t * w, j + u * w
		if x * x + y * y + z * z < 850 * 850 then
			q = false
		end
	end
	if q then
		for r, s in ipairs(g["opponents"] or {}) do
			if distance2(s, g["pos"]) < 650 * 650 then
				q = false
				break
			end
		end
	end
	local r, s
	if q then
		local t = math["sqrt"](g.velocity["X"] * g["velocity"]["X"] + g["velocity"]["Y"] * g["velocity"]["Y"])
		for u, v in ipairs(g["pads"] or {}) do
			if v["active"] and v["pos"] and (v["big"] or g["boost"] < 45) then
				local w, x = v.pos["X"] - g["pos"]["X"], v["pos"]["Y"] - g["pos"]["Y"]
				local y = math["sqrt"](w * w + x * x)
				local z = v.big and 2200 or 1000
				if
					y > 120
					and y < z
					and t > 500
					and (w * g.forward["X"] + x * g["forward"]["Y"]) / y > 0.94
					and (w * g["velocity"]["X"] + x * g["velocity"]["Y"]) / (y * t) > 0.94
				then
					local A = y / t
					if A < 2.2 and (not s or A < s) then
						r = v["key"] or u
						s = A
					end
				end
			end
		end
	end
	if r then
		if self["boostTarget"] ~= r then
			self["boostTarget"] = r
			self["boostSince"] = g["now"]
		end
		local t = g["now"] - (self["boostSince"] or g["now"])
		if t >= 0.25 then
			if (t - 0.25) % 2.9 < 2.2 then
				return false, "Collect boost", false
			end
			return true, "Check ball", false
		end
		return true, "Reading boost route", false
	end
	self["boostTarget"] = nil
	return true, "Track ball", p
end
function f:restore(g, h)
	local i = self.touched[g]
	if i then
		if g[h] == i["applied"] then
			g[h] = i.original
		end
		self["touched"][g] = nil
	end
end
function f:restoreAll()
	for g, h in pairs(self["touched"]) do
		self:restore(g, h["key"])
	end
end
function f:suspend(g)
	self:restoreAll()
	self["pending"] = nil
	self["pendingSince"] = nil
	self["kickoffAt"] = nil
	self["boostTarget"] = nil
	self["boostSince"] = nil
	self["nextAt"] = 0
	self.status = g or "Waiting for bot"
end
function f:update(g, h, i)
	if i["botEnabled"] ~= true then
		self:suspend("Waiting for bot")
		return
	end
	if type(g) ~= "table" or type(g[h]) ~= "boolean" then
		self["status"] = "Camera unavailable"
		return
	end
	if not i["enabled"] or not i["valid"] then
		self:restore(g, h)
		self.pending = nil
		self["kickoffAt"] = nil
		self["boostTarget"] = nil
		self["status"] = i["enabled"] and "Waiting for play" or "Off"
		return
	end
	if i["now"] < self["nextAt"] then
		return
	end
	self.nextAt = i["now"] + 0.05
	local j = self["touched"][g]
	if j and g[h] ~= j.applied then
		self["touched"][g] = nil
		self:manual(i["now"])
	end
	if i["now"] < self.manualUntil then
		self["status"] = "Manual camera"
		return
	end
	local k, l, m = self:decision(i)
	if k ~= self["pending"] then
		self["pending"] = k
		self.pendingSince = i["now"]
	end
	if not m and i["now"] - (self["pendingSince"] or i["now"]) < (k and 0.45 or 0.18) then
		return
	end
	if g[h] ~= k then
		j = self.touched[g]
		if not j then
			j = { ["key"] = h, ["original"] = g[h] }
			self["touched"][g] = j
		end
		g[h] = k
		j["applied"] = k
	end
	self["status"] = l
end
local function turboClient()
	local g = _G["TurboSoccerState"] and _G["TurboSoccerState"]["botActive"]
	if _G["TurboSoccerBotCleanup"] then
		pcall(_G.TurboSoccerBotCleanup)
	end
	local h = game:GetService("Players")
	local i = game:GetService("RunService")
	local j = game:GetService("HttpService")
	local k = game:GetService("UserInputService")
	local l = game:GetService("CoreGui")
	local m = game:GetService("Workspace")
	local n = game:GetService("ReplicatedStorage")
	local o = h["LocalPlayer"]
	local function destroyClutter(p)
		if not p then
			return
		end
		pcall(function()
			for q, r in ipairs(p:GetChildren()) do
				local s = r.Name:lower()
				if s:find("rayfield") or s:find("sirius") or s:find("blashey") or s:find("turbovisualizer") then
					pcall(function()
						r:Destroy()
					end)
				elseif r:IsA("ScreenGui") then
					if
						r:FindFirstChild("BLASHEY")
						or r:FindFirstChild("Notifications")
						or r:FindFirstChildWhichIsA("HapticEffect")
					then
						pcall(function()
							r:Destroy()
						end)
					end
				end
			end
		end)
	end
	pcall(function()
		if _G["XentralRayfield"] and _G["XentralRayfield"]["Destroy"] then
			_G["XentralRayfield"]:Destroy()
		end
	end)
	pcall(function()
		destroyClutter(gethui and gethui())
	end)
	destroyClutter(o:FindFirstChild("PlayerGui"))
	pcall(function()
		destroyClutter(l)
	end)
	for p, q in ipairs(m:GetChildren()) do
		if q["Name"]:find("TurboVisualizer") then
			pcall(function()
				q:Destroy()
			end)
		end
	end
	pcall(function()
		if setfpscap then
			setfpscap(144)
		end
	end)
	local p = {
		["bridgeUrl"] = "http://127.0.0.1:8787",
		["wsUrl"] = "ws://127.0.0.1:8787/ws",
		["authSecret"] = (getgenv and getgenv()["_TS_AUTH"]) or "none",
		["toggleKey"] = Enum["KeyCode"]["F6"],
		["guiToggleKey"] = Enum["KeyCode"].F7,
		["visToggleKey"] = Enum["KeyCode"]["F8"],
		["nextoKey"] = Enum["KeyCode"]["F1"],
		["mechKey"] = Enum["KeyCode"]["F2"],
		["xebecKey"] = Enum["KeyCode"]["F3"],
		["targetRateHz"] = 120,
		["useNativeHook"] = true,
		["afterGoal"] = "Return to own half",
		["antiAfk"] = false,
		["smartBallcam"] = false,
		["smartBoostCam"] = true,
		["kickoffCameraFidget"] = false,
		["horsedashEnabled"] = true,
		["horsedashKey"] = Enum["KeyCode"]["H"],
		["autoSwitchXebec"] = false,
		["selectedBot"] = "mech",
		["autoSkipReplay"] = true,
		["humanAssistMode"] = false,
		["showVisualizer"] = true,
		["showBallPrediction"] = true,
		["predOpacity"] = 100,
		["showBallWidth"] = true,
		["predDuration"] = 2.5,
		["predStepTicks"] = 3,
		["showBounceMarkers"] = true,
		["showLandingMarker"] = true,
		["showCarHitbox"] = true,
		["showBoostPads"] = true,
		["showFlipIndicator"] = true,
		["showOpponentOverhead"] = true,
		["showDebugVisuals"] = false,
		["showTargetBeam"] = false,
		["visTransparency"] = 0.25,
	}
	local q = {
		["botActive"] = true,
		["bridgeOnline"] = false,
		["wsConnection"] = nil,
		["wsConnected"] = false,
		["wsConnecting"] = false,
		["lastWsConnectAttempt"] = 0,
		["lastPingMs"] = 0,
		["frameCount"] = 0,
		["lastSendTime"] = 0,
		["lastPhysicsTickTime"] = 0,
		["physicsTickCount"] = 0,
		["dtAccumulator"] = 0,
		["activeControls"] = nil,
		["cachedMatchSession"] = nil,
		["cachedPads"] = nil,
		["nativeHookActive"] = false,
		["team"] = 0,
		["matchFormat"] = "1v1 Duel",
		["allyCount"] = 0,
		["oppCount"] = 0,
		["connections"] = {},
		["visualFolder"] = nil,
		["padMarkers"] = {},
		["trajPool"] = {},
		["bouncePool"] = {},
		["landingMarker"] = nil,
		["hitboxRoot"] = nil,
		["hitboxSelection"] = nil,
		["beamPart0"] = nil,
		["beamPart1"] = nil,
		["lastPredTime"] = 0,
		["predictor"] = nil,
		["selfFlipGui"] = nil,
		["selfFlipLabel"] = nil,
		["selfFlipBar"] = nil,
		["selfFlipSubLabel"] = nil,
		["selfFlipPart"] = nil,
		["oppOverheadPool"] = {},
		["goalPlanes"] = {},
	}
	_G.TurboSoccerState = q
	local r = {
		{ 0, -4240, 70 },
		{ -1792, -4184, 70 },
		{
			1792,
			-4184,
			70,
		},
		{ -3072, -4096, 73 },
		{ 3072, -4096, 73 },
		{ -940, -3308, 70 },
		{ 940, -3308, 70 },
		{
			0,
			-2816,
			70,
		},
		{ -3584, -2484, 70 },
		{ 3584, -2484, 70 },
		{ -1788, -2300, 70 },
		{ 1788, -2300, 70 },
		{ -2048, -1036, 70 },
		{ 0, -1024, 70 },
		{ 2048, -1036, 70 },
		{ -3584, 0, 73 },
		{ -1024, 0, 70 },
		{ 1024, 0, 70 },
		{ 3584, 0, 73 },
		{ -2048, 1036, 70 },
		{ 0, 1024, 70 },
		{ 2048, 1036, 70 },
		{ -1788, 2300, 70 },
		{ 1788, 2300, 70 },
		{ -3584, 2484, 70 },
		{ 3584, 2484, 70 },
		{ 0, 2816, 70 },
		{ -940, 3310, 70 },
		{ 940, 3308, 70 },
		{ -3072, 4096, 73 },
		{ 3072, 4096, 73 },
		{ -1792, 4184, 70 },
		{ 1792, 4184, 70 },
		{ 0, 4240, 70 },
	}
	local s =
		{ 7, 8, 9, 5, 6, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 1, 20, 21, 2, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 3, 4, 32, 33, 34 }
	local function uuToWorkspace(t, u, v)
		return Vector3["new"]((t or 0) * 0.1, ((v or 70) * 0.1), ((u or 0) * 0.1))
	end
	local function getVec3(t)
		if not t then
			return nil
		end
		local u = t["X"] or t["x"]
		local v = t["Y"] or t["y"]
		local w = t["Z"] or t["z"]
		if u and v and w then
			return Vector3["new"](u, v, w)
		end
		return nil
	end
	local function countWheelsInContact(t)
		if not t or not t["wheels"] then
			return 0
		end
		local u = 0
		for v, w in ipairs(t["wheels"]) do
			if w.inContact then
				u = u + 1
			end
		end
		return u
	end
	local t = { ["cache"] = {}, ["selected"] = {}, ["errors"] = {}, ["scans"] = 0, ["requires"] = 0 }
	q["moduleDiscovery"] = t
	do
		local u = { ["RigidBody"] = true, ["Car"] = true }
		function t.root()
			local v = o:FindFirstChild("PlayerScripts")
			local w, x = nil, -1
			if v then
				for y, z in ipairs(v:GetChildren()) do
					local A = tonumber(z["Name"]:match("^Generation_(%d+)$"))
					local B = z:FindFirstChild("Client")
					local C = z:FindFirstChild("Shared")
					if A and A > x and B and C and B:FindFirstChild("MatchSession") and C:FindFirstChild("Sim") then
						w = z
						x = A
					end
				end
			end
			if w ~= t["generation"] then
				t["generation"] = w
				t["cache"] = {}
				t["selected"] = {}
				t["errors"] = {}
			end
			return w
		end
		function t.matches(v, w)
			if type(w) ~= "table" then
				return false
			end
			if v == "RigidBody" then
				return type(w["quantize"]) == "function"
					and type(w.setYaw) == "function"
					and type(w["contact"]) == "function"
					and type(w["new"]) == "function"
			elseif v == "Car" then
				return type(w["spawn"]) == "function"
					and type(w["preTick"]) == "function"
					and type(w["postTick"]) == "function"
					and type(w.copyControls) == "function"
			end
			return false
		end
		local function module(v, w, x)
			local y = v and v:FindFirstChild(w, x)
			return y and y:IsA("ModuleScript") and y or nil
		end
		local function remember(v, w, x)
			t["cache"][v] = w
			t["selected"][v] = { ["module"] = w, ["method"] = x }
			t["errors"][v] = nil
			return w
		end
		local function semantic(v, w)
			if not v then
				return nil
			end
			local x
			if type(getloadedmodules) == "function" then
				local y, z = pcall(getloadedmodules)
				if y and type(z) == "table" then
					x = {}
					for A, B in pairs(z) do
						x[B] = true
					end
				end
			end
			local y
			local z = v:GetChildren()
			if #z > 128 then
				t["errors"][w] = "Physics module search exceeded limit"
				return nil
			end
			t["scans"] = t["scans"] + 1
			for A, B in ipairs(z) do
				if B:IsA("ModuleScript") and (not x or x[B]) then
					t["requires"] = t["requires"] + 1
					local C, D = pcall(require, B)
					if C and t["matches"](w, D) then
						if y then
							t["errors"][w] = "Ambiguous physics module API"
							return nil
						end
						y = B
					end
				end
			end
			if y then
				return remember(w, y, "semantic")
			end
			t["errors"][w] = "Physics module API not found in active generation"
			return nil
		end
		function t.find(v)
			local w = t["root"]()
			local x = t["cache"][v]
			if x and x["Parent"] then
				return x
			end
			if w then
				local y, z = w:FindFirstChild("Client"), w:FindFirstChild("Shared")
				local A = z and z:FindFirstChild("Sim")
				local B = module(y, v, true) or module(z, v, true)
				if u[v] then
					if B then
						local C, D = pcall(require, B)
						if C and t["matches"](v, D) then
							return remember(v, B, "named")
						end
					end
					return semantic(A, v)
				end
				if B then
					return remember(v, B, "active generation")
				end
			end
			local y = o:FindFirstChild("PlayerScripts")
			local z = {}
			local function add(A)
				if A then
					z[#z + 1] = A
				end
			end
			add(y and y:FindFirstChild("PrivateLiveInitial"))
			add(y and y:FindFirstChild("Client"))
			add(n:FindFirstChild("PrivateLiveInitial"))
			add(n:FindFirstChild("Client"))
			add(n:FindFirstChild("Shared"))
			for A, B in ipairs(z) do
				local C = module(B, v, true)
				if C then
					return remember(v, C, "legacy named")
				end
			end
			if not w then
				local A = module(y, v, true) or module(n, v, true)
				if A then
					return remember(v, A, "legacy recursive")
				end
			end
			t["errors"][v] = "Module unavailable"
			return nil
		end
	end
	local function findModule(u)
		return t["find"](u)
	end
	local u = {}
	local function expect(v, w)
		if not v then
			error(w, 0)
		end
	end
	function u.bodyBindings(v)
		expect(
			type(v) == "table" and type(v["quantize"]) == "function" and type(v["setYaw"]) == "function",
			"Physics API unavailable"
		)
		local w, x, y = {}, {}, {}
		local z = Vector3["new"](12.34567, -23.45678, 34.56789)
		local A = setmetatable({}, {
			["__index"] = function(A, B)
				table["insert"](w, B)
				return z
			end,
			["__newindex"] = function(A, B, C)
				table["insert"](x, B)
				y[B] = C
			end,
		})
		v["quantize"](A)
		expect(#w == 3 and #x == 3, "Physics layout changed")
		for B = 1, 3 do
			expect(type(w[B]) == "string" and x[B] == w[B] and typeof(y[x[B]]) == "Vector3", "Physics probe failed")
			for C = 1, B - 1 do
				expect(w[B] ~= w[C], "Ambiguous physics layout")
			end
		end
		local B = Vector3["new"](
			math["floor"](z["X"] * 100 + 0.5) / 100,
			math["floor"](z.Y * 100 + 0.5) / 100,
			math["floor"](z["Z"] * 100 + 0.5) / 100
		)
		expect((y[x[1]] - B)["Magnitude"] < 0.0001, "Position validation failed")
		local C, D = {}, {}
		v["setYaw"](
			setmetatable({}, {
				["__newindex"] = function(E, F, G)
					table["insert"](C, F)
					D[F] = G
				end,
			}),
			0.37
		)
		expect(#C == 3, "Orientation API changed")
		for E = 1, 3 do
			local F = D[C[E]]
			expect(typeof(F) == "Vector3" and math["abs"](F["Magnitude"] - 1) < 0.0001, "Invalid orientation axis")
			for G = 1, E - 1 do
				expect(math["abs"](F:Dot(D[C[G]])) < 0.0001, "Orientation axes are not orthogonal")
			end
		end
		expect((D[C[1]]:Cross(D[C[2]]) - D[C[3]])["Magnitude"] < 0.0001, "Orientation handedness changed")
		return {
			["position"] = w[1],
			["velocity"] = w[2],
			["angular"] = w[3],
			["forward"] = C[1],
			["right"] = C[2],
			["up"] = C[3],
		}
	end
	function u.carBindings(v)
		expect(
			type(v) == "table"
				and type(v["spawn"]) == "function"
				and debug
				and type(debug["getconstants"]) == "function",
			"Car discovery API unavailable"
		)
		local w = {}
		for x, y in pairs(v) do
			if type(y) == "function" then
				local z, A = pcall(debug["getconstants"], y)
				if z and #A <= 9 and (table["find"](A, "DOUBLEJUMP") or table["find"](A, 1.25)) then
					local B = {}
					for C, D in ipairs(A) do
						if type(D) == "string" and D ~= "DOUBLEJUMP" then
							table["insert"](B, D)
						end
					end
					if #B == 4 then
						local C = B
						local function check(D, E, F, G, H)
							local I = { [C[1]] = D, [C[2]] = E, [C[3]] = F, [C[4]] = G }
							local J, K = pcall(y, table["freeze"](I))
							return J and type(K) == "boolean" and K == H
						end
						if
							check(true, false, false, 0, true)
							and check(false, false, false, 0, true)
							and check(false, true, false, 0, false)
							and check(false, false, true, 0, false)
							and check(false, false, false, 10, false)
						then
							table["insert"](w, B)
						end
					end
				end
			end
		end
		expect(#w == 1, "Car jump-state layout changed")
		local x = w[1]
		local y
		for z, A in ipairs(debug["getconstants"](v["spawn"])) do
			if type(A) == "string" and type(v[A]) == "function" then
				y = v[A]
				break
			end
		end
		expect(y ~= nil, "Car lifecycle API changed")
		local z, A = {}, { ["wheels"] = {} }
		y(setmetatable({}, {
			["__index"] = function(B, C)
				return A[C]
			end,
			["__newindex"] = function(B, C, D)
				table["insert"](z, { ["key"] = C, ["kind"] = typeof(D), ["value"] = D })
				A[C] = D
			end,
		}))
		expect(
			#z >= 5
				and z[1]["key"] == x[1]
				and z[1]["value"] == true
				and z[3]["kind"] == "boolean"
				and z[3]["value"] == false
				and z[4]["key"] == x[3]
				and z[5]["key"] == x[2],
			"Car reset layout changed"
		)
		return { ["ground"] = x[1], ["flipped"] = x[2], ["doubled"] = x[3], ["sinceJump"] = x[4], ["jumped"] = z[3]["key"] }
	end
	function u.discover(v, w)
		local x, y = pcall(function()
			return { ["ready"] = true, ["body"] = u["bodyBindings"](v), ["car"] = u["carBindings"](w) }
		end)
		if x then
			return y
		end
		return { ["ready"] = false, ["error"] = tostring(y), ["body"] = {}, ["car"] = {} }
	end
	function u.validateLive(v, w)
		if not v["ready"] then
			return false, v.error
		end
		local x = type(w) == "table" and w["match"]
		if type(x) ~= "table" or type(x["cars"]) ~= "table" then
			return true
		end
		local y = x["cars"][w["own"] or w["index"] or 1]
		local z = y and (y["car"] or y)
		local A = x["ball"]
		if not z or not z["body"] or not A or not A["body"] then
			return true
		end
		for B, C in ipairs({ z["body"], A["body"] }) do
			for D, E in pairs(v["body"]) do
				local F, G = pcall(function()
					return C[E]
				end)
				if not F or typeof(G) ~= "Vector3" or G["Magnitude"] ~= G["Magnitude"] or G["Magnitude"] > 10000000 then
					return false, "Discovered physics does not match live generation"
				end
			end
		end
		for B, C in ipairs({ "ground", "jumped", "doubled", "flipped" }) do
			local D, E = pcall(function()
				return z[v["car"][C]]
			end)
			if not D or type(E) ~= "boolean" then
				return false, "Discovered car flags do not match live generation"
			end
		end
		return true
	end
	local v
	q["clientVersion"] = "3.4.1"
	local function discoverGameBindings()
		local w = v
		local x, y = findModule("RigidBody"), findModule("Car")
		local z, A = pcall(function()
			expect(x ~= nil, "RigidBody: " .. (t["errors"]["RigidBody"] or "module unavailable"))
			expect(y ~= nil, "Car: " .. (t["errors"]["Car"] or "module unavailable"))
			local z, A = pcall(require, x)
			expect(z, "RigidBody module could not load")
			local B, C = pcall(require, y)
			expect(B, "Car module could not load")
			local D = u["discover"](A, C)
			if D["ready"] then
				local E, F = u["validateLive"](D, q["cachedMatchSession"])
				if not E then
					D["ready"] = false
					D["error"] = F
				end
			end
			return D
		end)
		v = w
			or {
				["deadSessions"] = setmetatable({}, { ["__mode"] = "k" }),
				["tickHooks"] = setmetatable({}, { ["__mode"] = "k" }),
			}
		local B = z and A or { ["ready"] = false, ["error"] = tostring(A), ["body"] = {}, ["car"] = {} }
		v["ready"] = B["ready"]
		v["error"] = B["error"]
		v["body"] = B["body"]
		v["car"] = B["car"]
		v["checkedAt"] = os["clock"]()
		v["retryAt"] = v.checkedAt + 2
		q["compatibility"] = v
		if not v["ready"] and v["error"] ~= v["lastWarning"] then
			v["lastWarning"] = v["error"]
			warn("[BLASHEY] Compatibility check: " .. tostring(v["error"]))
		end
		return v.ready
	end
	discoverGameBindings()
	local w = e["new"]()
	q.sessionDiscovery = w
	local x = 0
	local y = -math["huge"]
	local function noteClientError(z, A)
		q["lastError"] = z .. ": " .. tostring(A)
		if os["clock"]() - y > 5 then
			y = os["clock"]()
			warn("[BLASHEY] " .. q.lastError)
		end
	end
	local z = { ["modules"] = {} }
	do
		for A, B in ipairs({ "Ui", "HudKit" }) do
			pcall(function()
				z["modules"][B] = require(findModule(B))
			end)
		end
		local A = z["modules"]["Ui"] or {}
		z["body"] = A["BODY"] or Font.fromEnum(Enum["Font"]["BuilderSansBold"])
		z["heavy"] = A["DISPLAY_ITALIC"] or A.DISPLAY or z["body"]
		z["cream"] = A["CREAM"] or Color3["fromRGB"](255, 248, 235)
		z["plate"] = A["PLATE"] or Color3["fromRGB"](10, 13, 17)
		z["line"] = A.LINE or Color3["fromRGB"](36, 42, 51)
		z["gold"] = A["GOLD"] or Color3["fromRGB"](255, 198, 46)
		z["green"] = A["GREEN"] or Color3["fromRGB"](67, 194, 127)
		z["red"] = A["RED"] or Color3["fromRGB"](224, 72, 63)
		z["cyan"] = A["CYAN"] or Color3.fromRGB(19, 178, 249)
	end
	function z.styleText(A, B)
		A["FontFace"] = B and z["heavy"] or z["body"]
		A["TextColor3"] = z["cream"]
		A.TextStrokeColor3 = z["plate"]
	end
	function z.opponents(A, B)
		local C = {}
		if B and A and A["view"] and A["match"] then
			local D = A["own"] or A.index or 1
			for E, F in ipairs(A["match"]["cars"]) do
				local G = F["car"] or F
				local H = G["team"]
				if H == nil then
					H = F["team"]
				end
				if H == nil then
					H = E <= (A["match"]["blue"] or 1) and 0 or 1
				end
				local I = A["view"]["tags"] and A["view"].tags[E]
				local J = (A["match"]["vacant"] and A["match"]["vacant"][E])
					or (A["roster"] and A["roster"][E] and A["roster"][E]["left"])
				if
					E ~= D
					and H ~= q["team"]
					and not J
					and typeof(I) == "Instance"
					and I:IsA("BillboardGui")
					and I.Parent
				then
					C[I] = true
					local K = z["tags"][I]
					if not K then
						local L = I:FindFirstChild("Plate")
						local M = L and L:FindFirstChild("Name")
						if M then
							K =
								{ ["tag"] = I, ["clipped"] = I["ClipsDescendants"], ["baseSize"] = I.Size, ["objects"] = {} }
							for N, O in ipairs(I:GetChildren()) do
								if O:IsA("GuiObject") then
									K["objects"][#K["objects"] + 1] =
										{ ["object"] = O, ["size"] = O["Size"]["Y"], ["position"] = O["Position"]["Y"] }
								end
							end
							I["ClipsDescendants"] = false
							local N = Instance["new"]("Frame")
							N["Name"] = "XentralNametagStats"
							N["Position"] = UDim2.fromOffset(2, I["Size"]["Y"]["Offset"] + 2)
							N["Size"] = UDim2["new"](1, -4, 0, 16)
							N.BackgroundColor3 = z["plate"]
							N["BackgroundTransparency"] = 0.12
							N.BorderSizePixel = 0
							N["ZIndex"] = 3
							N["Parent"] = I
							local O = Instance["new"]("UICorner", N)
							O["CornerRadius"] = UDim["new"](0.2, 0)
							local P = Instance["new"]("Frame", N)
							P["Name"] = "BoostFill"
							P["Size"] = UDim2["fromScale"](1, 1)
							P.BorderSizePixel = 0
							P["BackgroundColor3"] = z["gold"]
							P.BackgroundTransparency = 0.78
							local Q = Instance["new"]("UICorner", P)
							Q.CornerRadius = O["CornerRadius"]
							local R = Instance["new"]("TextLabel", N)
							R.Name = "Stats"
							R["Size"] = UDim2["new"](1, -8, 1, 0)
							R["Position"] = UDim2["fromOffset"](4, 0)
							R["BackgroundTransparency"] = 1
							R["TextScaled"] = true
							R["RichText"] = true
							R.FontFace = M["FontFace"]
							R["TextColor3"] = M["TextColor3"]
							R["TextStrokeColor3"] = z["plate"]
							R["TextStrokeTransparency"] = 0.5
							R["ZIndex"] = 4
							local S = Instance["new"]("UITextSizeConstraint", R)
							S["MinTextSize"], S["MaxTextSize"] = 7, 14
							K["row"], K["fill"], K["label"], K["name"], K["plate"] = N, P, R, M, L
							z["tags"][I] = K
						end
					end
					if K then
						z["layout"](K)
						local L = math["clamp"](tonumber(G["boost"]) or 0, 0, 100)
						local M = G[v["car"].ground] == true
						local N, O = "NO FLIP", z["red"]
						if M then
							N, O = "FLIP", z["green"]
						elseif not G[v["car"]["doubled"]] and not G[v["car"]["flipped"]] then
							if not G[v["car"]["jumped"]] then
								N, O = "RESET", z["cyan"]
							else
								local P = math["max"](0, 1.25 - (tonumber(G[v["car"]["sinceJump"]]) or 0))
								if P > 0 then
									N, O = string["format"]("%.1fs", P), z["green"]
								end
							end
						end
						local P = K["name"]["TextTransparency"]
						K["row"]["Visible"] = K["name"]["Visible"] and P < 0.99
						K["row"]["BackgroundColor3"] = K["plate"]["BackgroundColor3"]:Lerp(z["plate"], 0.6)
						K["row"]["BackgroundTransparency"] = 0.12 + P * 0.88
						K.fill["Size"] = UDim2["fromScale"](L / 100, 1)
						K["fill"]["BackgroundTransparency"] = 0.78 + P * 0.22
						K["label"]["FontFace"] = K["name"]["FontFace"]
						K["label"]["TextTransparency"] = P
						K["label"]["TextStrokeTransparency"] = 0.5 + P * 0.5
						K["label"]["Text"] = string.format(
							'%d BOOST  ·  <font color="#%s">%s</font>',
							math["floor"](L + 0.5),
							O:ToHex(),
							N
						)
					end
				end
			end
		end
		for D, E in pairs(z["tags"]) do
			if not D["Parent"] then
				z["tags"][D] = nil
			elseif not C[D] then
				E["row"].Visible = false
			end
		end
	end
	z["tags"] = setmetatable({}, { ["__mode"] = "k" })
	function z.layout(A)
		local B = A["tag"]
		if not B["Parent"] then
			return
		end
		if B["Size"] ~= A["appliedSize"] then
			A["baseSize"] = B["Size"]
		end
		local C = A.baseSize
		if not A["row"]["Visible"] then
			B["Size"] = C
			A["appliedSize"] = nil
			for D, E in ipairs(A["objects"]) do
				local F = E["object"]
				if F["Parent"] then
					F["Size"] = UDim2["new"](
						F["Size"]["X"]["Scale"],
						F["Size"]["X"]["Offset"],
						E["size"].Scale,
						E["size"]["Offset"]
					)
					F["Position"] = UDim2["new"](
						F["Position"]["X"]["Scale"],
						F["Position"]["X"]["Offset"],
						E["position"]["Scale"],
						E["position"]["Offset"]
					)
				end
			end
			return
		end
		if C["Y"]["Scale"] ~= 0 then
			return
		end
		local D = math["max"](1, C["Y"]["Offset"])
		local E = math["max"](14, math["floor"](D * 0.62))
		local F = UDim2["new"](C["X"].Scale, C["X"]["Offset"], 0, D + E + 2)
		for G, H in ipairs(A["objects"]) do
			local I = H["object"]
			if I["Parent"] then
				I["Size"] = UDim2["new"](
					I.Size["X"]["Scale"],
					I["Size"]["X"]["Offset"],
					0,
					H["size"]["Scale"] * D + H["size"]["Offset"]
				)
				I["Position"] = UDim2["new"](
					I["Position"]["X"]["Scale"],
					I["Position"]["X"]["Offset"],
					0,
					H["position"]["Scale"] * D + H["position"]["Offset"]
				)
			end
		end
		A["row"]["Position"] = UDim2["fromOffset"](2, D + 2)
		A["row"]["Size"] = UDim2["new"](1, -4, 0, E)
		A.appliedSize = F
		B["Size"] = F
	end
	z["renderBinding"] = "XentralNativeNametagLayout"
	i:BindToRenderStep(z["renderBinding"], Enum["RenderPriority"]["Last"]["Value"] + 1, function()
		for A, B in pairs(z["tags"]) do
			if A["Parent"] then
				z["layout"](B)
			end
		end
	end)
	function z.cleanup()
		i:UnbindFromRenderStep(z["renderBinding"])
		for A, B in pairs(z["tags"]) do
			pcall(function()
				B["row"]:Destroy()
				A["ClipsDescendants"] = B["clipped"]
				if A["Size"] == B["appliedSize"] then
					A["Size"] = B["baseSize"]
				end
				for C, D in ipairs(B["objects"]) do
					local E = D["object"]
					if E.Parent then
						E["Size"] = UDim2["new"](
							E["Size"]["X"]["Scale"],
							E["Size"]["X"]["Offset"],
							D["size"]["Scale"],
							D["size"]["Offset"]
						)
						E["Position"] = UDim2["new"](
							E["Position"]["X"]["Scale"],
							E["Position"]["X"]["Offset"],
							D["position"]["Scale"],
							D["position"]["Offset"]
						)
					end
				end
			end)
		end
		table["clear"](z["tags"])
	end
	pcall(function()
		local A = findModule("BallPrediction")
		if A then
			local B = require(A)
			q["predictor"] = B["new"]()
		end
	end)
	local A = {
		["points"] = {},
		["times"] = {},
		["bounces"] = {},
		["revision"] = 0,
		["budget"] = 0.0008,
		["maxSteps"] = 24,
		["chunkCount"] = 0,
		["chunkTotal"] = 0,
		["chunkMax"] = 0,
		["completed"] = 0,
		["lastDraw"] = 0,
		["invalidations"] = 0,
	}
	q["predictionBudget"] = A
	do
		local function constants(B)
			local C, D = pcall(debug["getconstants"], B)
			return C and D or {}
		end
		local function contains(B, C)
			for D, E in pairs(B) do
				if E == C then
					return true
				end
			end
			return false
		end
		local function unique(B, C)
			local D
			for E, F in pairs(B) do
				if type(F) == "function" and C(constants(F)) then
					assert(not D, "Ambiguous prediction API")
					D = F
				end
			end
			assert(D, "Prediction API changed")
			return D
		end
		function A.configure()
			local B = assert(q["predictor"], "Native predictor unavailable")
			local C = getmetatable(B)
			assert(
				type(C) == "table" and type(C["run"]) == "function" and type(C["new"]) == "function",
				"Prediction API unavailable"
			)
			local D, E, F
			for G, H in pairs(getupvalues(C["new"])) do
				if type(H) == "table" and type(H["isSleeping"]) == "function" then
					D = H
				end
			end
			for G, H in pairs(getupvalues(C["run"])) do
				if type(H) == "table" and type(H.TICK_RATE) == "number" and H["TICK_TIME"] then
					E = H
				end
				if type(H) == "table" and type(H["step"]) == "function" then
					F = H
				end
			end
			assert(D and E and F, "Prediction dependencies changed")
			local G = require(findModule("RigidBody"))
			local H
			for I, J in pairs(constants(C.run)) do
				if type(J) == "string" and type(G[J]) == "function" then
					local K = constants(G[J])
					local L = 0
					for M in pairs(K) do
						L = L + 1
					end
					if L > 1 and contains(K, "force") then
						assert(not H, "Ambiguous prediction reset")
						H = G[J]
					end
				end
			end
			assert(H, "Prediction reset changed")
			A["nativeRun"] = C["run"]
			A["work"] = C["new"]()
			A["const"] = E
			A["solver"] = F.step
			A["reset"] = H
			A["force"] = unique(G, function(I)
				local J = 0
				for K in pairs(I) do
					J = J + 1
				end
				return J == 1 and contains(I, "force")
			end)
			A["collide"] = unique(D, function(I)
				return contains(I, "CONTACT_BREAKING_THRESHOLD") and contains(I, "MOUTH_HALF_WIDTH")
			end)
			A["finishTick"] = unique(D, function(I)
				return contains(I, "BALL_MAX_SPEED") and contains(I, "BALL_SLEEP_TIME")
			end)
			A["sleeping"] = D["isSleeping"]
			A["binding"] = v["body"]
			A.copyKeys = nil
			A["error"] = nil
		end
		function A.probeCopies(B)
			local C = {}
			local D = setmetatable({ ["mass"] = 1 }, {
				["__index"] = function()
					return function() end
				end,
			})
			local E = setmetatable({ ["body"] = D }, {
				["__newindex"] = function(E, F, G)
					C[F] = true
					rawset(E, F, G)
				end,
			})
			A.nativeRun({ ["ghost"] = E, ["points"] = {}, ["times"] = {}, ["bounces"] = {} }, B, 0, 3)
			A.copyKeys = {}
			for F in pairs(C) do
				A["copyKeys"][#A["copyKeys"] + 1] = F
			end
			assert(#A["copyKeys"] >= 1, "Prediction snapshot API changed")
		end
		function A.begin(B, C, D, E)
			local F = A
			if not F["copyKeys"] then
				F.probeCopies(B)
			end
			local G = F["work"]
			local H, I = G["ghost"]["body"], B["body"]
			for J, K in pairs(v["body"]) do
				H[K] = I[K]
			end
			F["reset"](H)
			for J, K in ipairs(F["copyKeys"]) do
				G["ghost"][K] = B[K]
			end
			table["clear"](G["points"])
			table["clear"](G["times"])
			table["clear"](G["bounces"])
			G["points"][1] = H[v["body"]["position"]]
			G["times"][1] = 0
			local J = F["const"]
			F["job"] = {
				["source"] = B,
				["started"] = E,
				["duration"] = C,
				["stride"] = D,
				["tick"] = 0,
				["ticks"] = math["floor"](C * J["TICK_RATE"] + 0.5),
				["contact"] = false,
				["contacts"] = {},
				["bodies"] = { H },
				["gravity"] = vector["create"](0, 0, J["GRAVITY_Z"] * H["mass"]),
				["drag"] = (1 - J["BALL_DRAG"]) ^ J.TICK_TIME,
			}
		end
		function A.publish()
			local B = A
			local C = B["work"]
			B["points"], C["points"] = C["points"], B["points"]
			B["times"], C["times"] = C["times"], B["times"]
			B["bounces"], C["bounces"] = C["bounces"], B.bounces
			B["goalAt"] = B["job"]["goalAt"]
			B["started"] = B["job"]["started"]
			B["source"] = B["job"]["source"]
			B["completed"] = B["completed"] + 1
			B["revision"] = B["revision"] + 1
			B["job"] = nil
		end
		function A.advanceOne()
			local B = A
			local C, D = B["job"], B["work"]
			if C["tick"] >= C["ticks"] or B["sleeping"](D["ghost"]) then
				B["publish"]()
				return false
			end
			C["tick"] = C["tick"] + 1
			local E = D["ghost"]["body"]
			local F = v["body"]
			B["force"](E, C["gravity"])
			do
				local G = F["velocity"]
				E[G] = E[G] * C["drag"]
			end
			table["clear"](C["contacts"])
			B["collide"](D["ghost"], C["contacts"])
			local G = E[F["position"]]
			B["solver"](C["bodies"], C["contacts"], B["const"].TICK_TIME, nil)
			B["finishTick"](D["ghost"], B["const"]["TICK_TIME"])
			if C["tick"] % C.stride == 0 then
				D["points"][#D["points"] + 1] = E[F["position"]]
				D["times"][#D["times"] + 1] = C["tick"] * B["const"]["TICK_TIME"]
			end
			local H = E[F["position"]]
			if c["crossesGoal"](G, H, B["const"]) then
				C["goalAt"] = C["tick"] * B["const"]["TICK_TIME"]
				if D["times"][#D["times"]] ~= C["goalAt"] then
					D.points[#D["points"] + 1] = H
					D["times"][#D["times"] + 1] = C["goalAt"]
				end
				B.publish()
				return false
			end
			if C["tick"] >= C["ticks"] then
				B["publish"]()
				return false
			end
			return true
		end
		function A.invalidate()
			local B = A
			B["job"] = nil
			B["started"] = nil
			B["source"] = nil
			B["goalAt"] = nil
			table["clear"](B["points"])
			table["clear"](B["times"])
			table["clear"](B["bounces"])
			B.invalidations = B["invalidations"] + 1
			B["revision"] = B["revision"] + 1
		end
		function A.update(B, C, D, E)
			local F = A
			if F["error"] then
				return
			end
			local G = os["clock"]()
			local H, I = pcall(function()
				if F["binding"] ~= v["body"] then
					F["invalidate"]()
					F["configure"]()
				end
				local H = F["job"]
				if H and (H["source"] ~= B or H["duration"] ~= C or H["stride"] ~= D) then
					F["invalidate"]()
				end
				if F["source"] and F["source"] ~= B then
					F.invalidate()
				end
				if not F["job"] then
					F["begin"](B, C, D, E)
				end
				local I = G + F["budget"]
				for J = 1, F["maxSteps"] do
					if not F.advanceOne() or os["clock"]() >= I then
						break
					end
				end
			end)
			local J = os.clock() - G
			F["chunkCount"] = F["chunkCount"] + 1
			F["chunkTotal"] = F.chunkTotal + J
			F["chunkMax"] = math["max"](F["chunkMax"], J)
			if not H then
				F["invalidate"]()
				F["error"] = tostring(I)
				noteClientError("ball prediction", I)
			end
		end
		function A.view(B, C)
			local D = A
			local E, F = D["points"], D["times"]
			if not D["started"] or #E < 2 then
				return {}, {}
			end
			local G = math["max"](0, B - D["started"])
			if G > 0.5 then
				return {}, {}
			end
			local H = 1
			while H < #E and F[H + 1] < G do
				H = H + 1
			end
			if H >= #E then
				return {}, {}
			end
			local I, J = E[H], E[H + 1]
			local K = math["clamp"]((G - F[H]) / math["max"](0.0001, F[H + 1] - F[H]), 0, 1)
			local L = I + (J - I) * K
			if C and (L - C)["Magnitude"] > 200 then
				D["invalidate"]()
				return {}, {}
			end
			local M = { C or L }
			local N = math["min"](80, #E - H)
			for O = 1, N do
				local P = H + math["max"](1, math["floor"](O * (#E - H) / N))
				M[#M + 1] = E[P]
			end
			return M, nil, D["goalAt"] ~= nil and D["goalAt"] >= G
		end
		local B, C = pcall(A["configure"])
		if not B then
			A.error = tostring(C)
			noteClientError("ball prediction", C)
		end
	end
	local B = nil
	local C = d["new"]()
	q["driving"] = C
	C:bindFocus(k, q["connections"])
	C:bindActivity(k, q["connections"])
	local D = nil
	pcall(function()
		local E = findModule("MatchSession")
		if E then
			D = require(E)
		end
	end)
	local function onPhysicsTick(E)
		local F = os["clock"]()
		q.lastPhysicsTickTime = F
		q["physicsTickCount"] = (q["physicsTickCount"] or 0) + 1
		q["cachedMatchSession"] = E
		if E and type(E) == "table" then
			rawset(E, "_lastActiveTick", F)
		end
		if not q["wsConnected"] or not q.wsConnection then
			return
		end
		if not q["botActive"] or (E["match"] and E["match"]["phase"] ~= "play") or E["replaying"] then
			return
		end
		if not B then
			return
		end
		local G = B()
		if not G then
			return
		end
		x = F
		local H = j:JSONEncode(G)
		pcall(function()
			q["wsConnection"]:Send(H)
		end)
	end
	local E = tostring(os["clock"]()) .. "_" .. tostring(math["random"](10000, 99999))
	local function wireSessionOnTick(F)
		if not F or type(F) ~= "table" then
			return
		end
		local G = v["tickHooks"][F]
		if G and rawget(F, "onTick") == G["wrapper"] then
			return
		end
		F["_botInstanceId"] = E
		F["_botTickHooked"] = true
		local H = rawget(F, "onTick")
		F["_botPrevOnTick"] = H
		local I = function(I)
			if H then
				pcall(H, I)
			end
			local J, K = pcall(onPhysicsTick, F)
			if not J then
				noteClientError("physics packet", K)
			end
		end
		F["onTick"] = I
		v["tickHooks"][F] = { ["previous"] = H, ["wrapper"] = I }
	end
	local function isSessionAlive(F)
		if not F or type(F) ~= "table" then
			return false
		end
		if v["deadSessions"][F] then
			return false
		end
		if F["over"] == true then
			return false
		end
		if F["match"] and (F["match"]["phase"] == "over" or F["match"]["phase"] == "finished") then
			return false
		end
		local G = F["view"] and F["view"]["folder"]
		if G and not G:IsDescendantOf(workspace) then
			return false
		end
		if F["match"] and F["match"]["cars"] then
			local H = F["own"] or F["index"] or 1
			local I = F["match"]["cars"][H]
			local J = I and (I["car"] or I)
			if J and J["body"] then
				return true
			end
		end
		return false
	end
	local function getGameObjects()
		local F = q["cachedMatchSession"]
		if isSessionAlive(F) then
			local G = F["match"].pads and F["match"]["pads"]["pads"]
			wireSessionOnTick(F)
			return F, G
		end
		if F then
			q["cachedMatchSession"] = nil
			q["cachedPads"] = nil
			q.activeControls = nil
		end
		if not w:due(os["clock"](), q["nativeHookActive"] == true) then
			return nil, nil
		end
		local G, H, I = nil, nil, -1
		for J, K in ipairs(getgc(true)) do
			if type(K) == "table" and not v.deadSessions[K] then
				if
					(D and getmetatable(K) == D)
					or (rawget(K, "match") and rawget(K, "prediction") and type(K["match"]) == "table")
				then
					if isSessionAlive(K) then
						local L = rawget(K, "_lastActiveTick") or rawget(K, "_createdTime") or 0
						if L > I then
							I = L
							G = K
							H = K["match"] and K["match"]["pads"] and K["match"]["pads"].pads
						end
					end
				end
			end
		end
		if G ~= q["cachedMatchSession"] then
			q.cachedMatchSession = G
			q["cachedPads"] = H
			q["activeControls"] = nil
			if G then
				wireSessionOnTick(G)
			end
		end
		if G then
			wireSessionOnTick(G)
		end
		return G, H
	end
	local function assistedControls(F)
		F = F or q["cachedMatchSession"]
		if not F or not F["match"] or F["spectating"] or not F["own"] then
			return nil
		end
		local G = F["match"]
		local H = p["horsedashEnabled"] and k:IsKeyDown(p.horsedashKey)
		local I = G["phase"] == "goal"
		local J = F["over"]
			or F["replaying"]
			or game:GetService("GuiService")["MenuIsOpen"]
			or (G["phase"] ~= "play" and not I)
		local K = p["antiAfk"] and not q["botActive"] and C:isIdle(os.clock())
		if not H and not K and not (q["botActive"] and (I or J)) then
			C:reset()
			return nil
		end
		local L = G["cars"][F["own"] or F.index or 1]
		local M = L and (L["car"] or L)
		if not M or not M["body"] or not v["ready"] then
			return nil
		end
		local N, O = 0, 0
		if H or (I and q.botActive and p["afterGoal"] == "Horsedash") then
			for P, Q in ipairs(M["wheels"] or {}) do
				if Q["inContact"] then
					if Q["front"] then
						N = N + 1
					else
						O = O + 1
					end
				end
			end
		end
		return C:choose({
			["session"] = F,
			["tick"] = G["tick"],
			["now"] = os["clock"](),
			["team"] = F["team"] or q["team"],
			["botEnabled"] = q["botActive"],
			["horseHeld"] = H,
			["horseEnabled"] = p["horsedashEnabled"],
			["antiAfk"] = p["antiAfk"],
			["focusedText"] = k:GetFocusedTextBox() ~= nil,
			["goal"] = I,
			["blocked"] = J,
			["afterGoal"] = p["afterGoal"],
			["ground"] = M[v["car"]["ground"]],
			["demo"] = M["isDemoed"] == true,
			["pos"] = M["body"][v["body"]["position"]],
			["velocity"] = M["body"][v["body"]["velocity"]],
			["forward"] = M["body"][v["body"]["forward"]],
			["right"] = M["body"][v["body"]["right"]],
			["up"] = M["body"][v["body"].up],
			["front"] = N,
			["rear"] = O,
			["flip"] = not M[v["car"]["flipped"]] and not M[v["car"]["doubled"]],
		})
	end
	local F = nil
	local G = nil
	local H, I
	pcall(function()
		if D then
			if D["new"] then
				G = D["new"]
				D["new"] = function(...)
					local J = G(...)
					if J and type(J) == "table" then
						if q["cachedMatchSession"] and q.cachedMatchSession ~= J then
						end
						rawset(J, "_createdTime", os["clock"]())
						rawset(J, "_lastActiveTick", os["clock"]())
						q["cachedMatchSession"] = J
						q["cachedPads"] = J["match"] and J["match"]["pads"] and J["match"]["pads"].pads
						q["activeControls"] = nil
						q["physicsTickCount"] = 0
						wireSessionOnTick(J)
					end
					return J
				end
			end
			if D["destroy"] then
				local J = D["destroy"]
				H = J
				D.destroy = function(K, ...)
					if K and type(K) == "table" then
						v.deadSessions[K] = true
						if K == q["cachedMatchSession"] then
							q.cachedMatchSession = nil
							q["cachedPads"] = nil
							q["activeControls"] = nil
						end
					end
					return J(K, ...)
				end
			end
			if D["finish"] then
				local J = D["finish"]
				I = J
				D["finish"] = function(K, ...)
					if K and type(K) == "table" then
						v["deadSessions"][K] = true
						if K == q["cachedMatchSession"] then
							q.cachedMatchSession = nil
							q["cachedPads"] = nil
							q["activeControls"] = nil
						end
					end
					return J(K, ...)
				end
			end
			F = D.update
			local function unpackControls(J)
				if not J then
					return 0, 0, 0, 0, 0, false, false, false
				end
				if J[1] ~= nil then
					local K = math["clamp"](tonumber(J[1]) or 0, -1, 1)
					local L = math["clamp"](tonumber(J[2]) or 0, -1, 1)
					local M = math["clamp"](tonumber(J[3]) or 0, -1, 1)
					local N = math["clamp"](tonumber(J[4]) or 0, -1, 1)
					local O = math["clamp"](tonumber(J[5]) or 0, -1, 1)
					local P = (J[6] == 1 or J[6] == true)
					local Q = (J[7] == 1 or J[7] == true)
					local R = (J[8] == 1 or J[8] == true)
					return K, L, M, N, O, P, Q, R
				else
					local K = math["clamp"](tonumber(J["throttle"]) or 0, -1, 1)
					local L = math["clamp"](tonumber(J["steer"]) or 0, -1, 1)
					local M = math["clamp"](tonumber(J["pitch"]) or 0, -1, 1)
					local N = math["clamp"](tonumber(J["yaw"]) or 0, -1, 1)
					local O = math["clamp"](tonumber(J["roll"]) or 0, -1, 1)
					local P = (J["jump"] == 1 or J["jump"] == true)
					local Q = (J.boost == 1 or J["boost"] == true)
					local R = (J["handbrake"] == 1 or J["handbrake"] == true)
					return K, L, M, N, O, P, Q, R
				end
			end
			D["update"] = function(J, K, L)
				if isSessionAlive(J) then
					q["cachedMatchSession"] = J
					q["cachedPads"] = J["match"]["pads"] and J["match"].pads["pads"]
				end
				if J and type(J) == "table" then
					wireSessionOnTick(J)
				end
				local M = assistedControls(J)
				if
					M
					or (
						q["botActive"]
						and p.useNativeHook
						and q["wsConnected"]
						and q["activeControls"]
						and os["clock"]() - (q["lastControlTime"] or 0) < 0.5
					)
				then
					local N = M or q["activeControls"]
					local O = function(O)
						local P, Q, R, S, T, U, V, W = unpackControls(N)
						O["throttle"] = P
						O["steer"] = Q
						O["pitch"] = R
						O["yaw"] = S
						O.roll = T
						O["jump"] = U
						O["boost"] = V
						O["handbrake"] = W
						O["item"] = false
					end
					return F(J, K, O)
				end
				return F(J, K, L)
			end
			q["nativeHookActive"] = true
		end
	end)
	local J = nil
	local K = nil
	pcall(function()
		local L = findModule("Input")
		if L then
			J = require(L)
			K = J.read
			local function unpackControls(M)
				if not M then
					return 0, 0, 0, 0, 0, false, false, false
				end
				if M[1] ~= nil then
					local N = math["clamp"](tonumber(M[1]) or 0, -1, 1)
					local O = math["clamp"](tonumber(M[2]) or 0, -1, 1)
					local P = math["clamp"](tonumber(M[3]) or 0, -1, 1)
					local Q = math["clamp"](tonumber(M[4]) or 0, -1, 1)
					local R = math["clamp"](tonumber(M[5]) or 0, -1, 1)
					local S = (M[6] == 1 or M[6] == true)
					local T = (M[7] == 1 or M[7] == true)
					local U = (M[8] == 1 or M[8] == true)
					return N, O, P, Q, R, S, T, U
				else
					local N = math["clamp"](tonumber(M["throttle"]) or 0, -1, 1)
					local O = math["clamp"](tonumber(M["steer"]) or 0, -1, 1)
					local P = math["clamp"](tonumber(M["pitch"]) or 0, -1, 1)
					local Q = math["clamp"](tonumber(M["yaw"]) or 0, -1, 1)
					local R = math["clamp"](tonumber(M["roll"]) or 0, -1, 1)
					local S = (M["jump"] == 1 or M["jump"] == true)
					local T = (M.boost == 1 or M["boost"] == true)
					local U = (M["handbrake"] == 1 or M["handbrake"] == true)
					return N, O, P, Q, R, S, T, U
				end
			end
			J.read = function(M, N, O)
				local P = assistedControls()
				if
					P
					or (
						q["botActive"]
						and p["useNativeHook"]
						and q["wsConnected"]
						and q["activeControls"]
						and os["clock"]() - (q["lastControlTime"] or 0) < 0.5
					)
				then
					local Q = P or q["activeControls"]
					local R, S, T, U, V, W, X, Y = unpackControls(Q)
					M["throttle"] = R
					M["steer"] = S
					M["pitch"] = T
					M["yaw"] = U
					M.roll = V
					M["jump"] = W
					M["boost"] = X
					M["handbrake"] = Y
					M["item"] = false
					return 0, 0
				end
				return K(M, N, O)
			end
		end
	end)
	local L = f["new"]()
	q["smartCamera"] = L
	local M = {}
	do
		local N = findModule("CameraController")
		local O, P = pcall(function()
			return N and require(N)
		end)
		if O and type(P) == "table" and type(P["update"]) == "function" then
			M["module"] = P
			M["original"] = P["update"]
			function M.frame(Q, R, S, T)
				if not p["smartBallcam"] or not q["botActive"] then
					L:suspend(p["smartBallcam"] and "Waiting for bot" or "Off")
					return
				end
				local U = os["clock"]()
				if math["abs"](tonumber(S) or 0) > 0.2 or math["abs"](tonumber(T) or 0) > 0.2 then
					L:manual(U)
				end
				if U < L["nextAt"] then
					return
				end
				local V = q["cachedMatchSession"]
				local W = isSessionAlive(V)
					and not V["spectating"]
					and not V["replaying"]
					and not game:GetService("GuiService").MenuIsOpen
					and not k:GetFocusedTextBox()
					and C["focused"]
				local X
				if W then
					local Y = V["match"]["cars"][V["own"] or V["index"] or 1]
					X = Y and (Y["car"] or Y)
					local Z = X and X["body"] and X["body"][v["body"]["position"]]
					W = v["ready"]
						and Z ~= nil
						and R
						and R["carPos"] ~= nil
						and R["ballPos"] ~= nil
						and R["carFwd"] ~= nil
						and R["carUp"] ~= nil
						and R["carVel"] ~= nil
						and X.body[v["body"]["right"]] ~= nil
						and V["match"]["ball"]
						and V["match"]["ball"]["body"]
					if W then
						local _, aa, ab =
							Z["X"] - R["carPos"]["X"], Z["Y"] - R["carPos"]["Y"], Z["Z"] - R["carPos"]["Z"]
						W = _ * _ + aa * aa + ab * ab < 25 * 25 and not R["noBall"]
					end
				end
				local aa = W and V["match"]["phase"] or ""
				W = W and (aa == "play" or aa == "countdown")
				local ab = {}
				if W then
					local Y = X["team"] or V["team"] or q["team"]
					for Z, _ in ipairs(V["match"]["cars"]) do
						local ac = _["car"] or _
						local ad = ac["team"]
						if ad == nil then
							ad = _["team"]
						end
						if ad == nil then
							ad = Z <= (V["match"]["blue"] or 1) and 0 or 1
						end
						if ac ~= X and ad ~= Y and ac["body"] then
							local ae = ac["body"][v["body"]["position"]]
							if ae then
								ab[#ab + 1] = ae
							end
						end
					end
				end
				local ac = {}
				if W and p["smartBoostCam"] then
					local ad = V["match"]["pads"] and V["match"]["pads"]["pads"]
					if ad then
						for ae, Y in ipairs(r) do
							local Z = ad[s[ae]]
							if Z then
								local _ = false
								if type(Z["isActive"]) == "boolean" then
									_ = Z["isActive"]
								elseif type(Z["ticks"]) == "number" then
									_ = Z["ticks"] == 0
								end
								ac[#ac + 1] = {
									["key"] = ae,
									["pos"] = Z["pos"] or Vector3["new"](Y[1], Y[2], Y[3]),
									["active"] = _,
									["big"] = Z["isBig"] == true or Y[3] > 72,
								}
							end
						end
					end
				end
				L:update(
					Q,
					"ballCam",
					{
						["enabled"] = p["smartBallcam"],
						["botEnabled"] = q["botActive"],
						["valid"] = W,
						["now"] = U,
						["phase"] = aa,
						["fidget"] = p["kickoffCameraFidget"],
						["pos"] = W and R["carPos"],
						["ball"] = W and R["ballPos"],
						["forward"] = W and R["carFwd"],
						["up"] = W and R["carUp"],
						["right"] = W and X["body"][v["body"]["right"]],
						["velocity"] = W and R["carVel"],
						["ground"] = W and R["onGround"],
						["opponents"] = ab,
						["ballVelocity"] = W and V["match"]["ball"]["body"][v["body"]["velocity"]],
						["boost"] = W and X["boost"],
						["pads"] = ac,
						["boostCamera"] = p["smartBoostCam"],
						["team"] = q["team"],
					}
				)
			end
			M["wrapper"] = function(aa, ab, ac, ad, ae, ...)
				local Q, R = pcall(M["frame"], aa, ac, ad, ae)
				if not Q then
					L["status"] = "Camera unavailable"
					L["error"] = tostring(R)
				end
				return M["original"](aa, ab, ac, ad, ae, ...)
			end
			P["update"] = M["wrapper"]
		else
			L["status"] = "Camera unavailable"
		end
		function M.cleanup()
			L:restoreAll()
			if M.module and M["module"]["update"] == M["wrapper"] then
				M["module"]["update"] = M["original"]
			end
		end
	end
	local aa = nil
	local ab = 160
	local ac = 6
	local function ensureVisualizer()
		if aa then
			if not aa["Parent"] then
				aa.Parent = m
			end
			return
		end
		aa = Instance["new"]("Folder")
		aa["Name"] = "TurboVisualizer"
		aa["Parent"] = m
		q["visualFolder"] = aa
		local ad = Instance["new"]("Folder", aa)
		ad["Name"] = "BoostPads"
		for ae = 1, 34 do
			local N = r[ae]
			local O = uuToWorkspace(N[1], N[2], N[3])
			local P = N[3] > 72
			local Q = Instance["new"]("Part")
			Q["Name"] = "PadMarker_" .. ae
			Q["Size"] = Vector3["new"](P and 8 or 4, 0.35, P and 8 or 4)
			Q["CFrame"] = CFrame["new"](O)
			Q["Anchored"] = true
			Q["CanCollide"] = false
			Q["CanTouch"] = false
			Q["CanQuery"] = false
			Q["CastShadow"] = false
			Q["Material"] = Enum["Material"]["Neon"]
			Q.Color = Color3["fromRGB"](0, 255, 120)
			Q["Transparency"] = 0.4
			Q["Parent"] = ad
			local R = Instance["new"]("BillboardGui")
			R["Name"] = "PadInfo"
			R["Size"] = UDim2["new"](0, 65, 0, 25)
			R["StudsOffset"] = Vector3["new"](0, P and 3.5 or 2.2, 0)
			R["AlwaysOnTop"] = true
			R.MaxDistance = 200
			R["Parent"] = Q
			local S = Instance["new"]("TextLabel")
			S["Size"] = UDim2["new"](1, 0, 1, 0)
			S["BackgroundTransparency"] = 1
			S["TextColor3"] = z["cream"]
			S["TextStrokeColor3"] = z["plate"]
			S["TextStrokeTransparency"] = 0.1
			S.TextSize = 10
			S["FontFace"] = z["body"]
			S["Text"] = string["format"]("#%d %s", ae, P and "[100]" or "[12]")
			S["Parent"] = R
			q["padMarkers"][ae] = { ["part"] = Q, ["label"] = S, ["isBig"] = P }
		end
		local ae = Instance["new"]("Folder", aa)
		ae["Name"] = "BallTrajectory"
		q["trajPool"] = {}
		for N = 1, ab do
			local O = Instance["new"]("Part")
			O["Name"] = "PredictionDot_" .. N
			O["Shape"] = Enum["PartType"].Ball
			O["Size"] = Vector3["new"](0.3, 0.3, 1)
			O["Anchored"] = true
			O["CanCollide"] = false
			O.CanTouch = false
			O["CanQuery"] = false
			O["CastShadow"] = false
			O["Material"] = Enum.Material["SmoothPlastic"]
			O["Color"] = z["cyan"]
			O["Transparency"] = 1
			O["Parent"] = ae
			q["trajPool"][N] = O
		end
		q["bouncePool"] = {}
		q["landingMarker"] = nil
		local N = Instance["new"]("Part")
		N["Name"] = "HitboxRoot"
		N["Size"] = Vector3.new(8.67, 3.87, 12.05)
		N["Anchored"] = true
		N["CanCollide"] = false
		N["CanTouch"] = false
		N["CanQuery"] = false
		N["CastShadow"] = false
		N["Material"] = Enum.Material["ForceField"]
		N["Color"] = z["cyan"]
		N["Transparency"] = 0.85
		N.Parent = aa
		q["hitboxRoot"] = N
		local O = Instance["new"]("SelectionBox")
		O["Name"] = "HitboxWireframe"
		O["Adornee"] = N
		O["Color3"] = z["cyan"]
		O.SurfaceColor3 = Color3["fromRGB"](0, 200, 255)
		O["SurfaceTransparency"] = 0.9
		O.LineThickness = 0.04
		O["Parent"] = N
		q["hitboxSelection"] = O
		local P = Instance["new"]("Part")
		P["Size"] = Vector3["new"](0.2, 0.2, 0.2)
		P["Transparency"] = 1
		P["Anchored"] = true
		P["CanCollide"] = false
		P["Parent"] = aa
		q.beamPart0 = P
		local Q = Instance["new"]("Part")
		Q["Size"] = Vector3["new"](0.2, 0.2, 0.2)
		Q["Transparency"] = 1
		Q["Anchored"] = true
		Q["CanCollide"] = false
		Q["Parent"] = aa
		q["beamPart1"] = Q
		local R = Instance["new"]("Attachment", P)
		local S = Instance["new"]("Attachment", Q)
		local T = Instance["new"]("Beam")
		T["Name"] = "TargetVectorBeam"
		T["Attachment0"] = R
		T.Attachment1 = S
		T["Width0"] = 0.35
		T["Width1"] = 0.35
		T["Color"] = ColorSequence["new"](z["cyan"], Color3["fromRGB"](255, 0, 128))
		T["Transparency"] = NumberSequence["new"](0.3)
		T["FaceCamera"] = true
		T["Parent"] = aa
		q["goalPlanes"] = {}
		local U = {
			{ ["name"] = "BLUE GOAL", ["y_uu"] = -5120, ["color"] = Color3["fromRGB"](50, 120, 255) },
			{ ["name"] = "ORANGE GOAL", ["y_uu"] = 5120, ["color"] = Color3["fromRGB"](255, 140, 30) },
		}
		for V, W in ipairs(U) do
			local X = 1786 * 0.1
			local Y = 643 * 0.1
			local Z = W["y_uu"] * 0.1
			local _ = Instance["new"]("Part")
			_["Name"] = W["name"]
			_["Size"] = Vector3["new"](X, Y, 0.5)
			_["CFrame"] = CFrame["new"](0, Y / 2, Z)
			_["Anchored"] = true
			_.CanCollide = false
			_["Material"] = Enum["Material"]["Neon"]
			_["Color"] = W["color"]
			_["Transparency"] = 1
			_["Parent"] = aa
			table["insert"](q["goalPlanes"], _)
		end
		local V = Instance["new"]("Part")
		V["Name"] = "SelfFlipAnchor"
		V["Size"] = Vector3["new"](0.1, 0.1, 0.1)
		V["Transparency"] = 1
		V["Anchored"] = true
		V["CanCollide"] = false
		V["Parent"] = aa
		q["selfFlipPart"] = V
		local W = Instance["new"]("BillboardGui")
		W["Name"] = "SelfFlipGui"
		W["Size"] = UDim2["new"](0, 144, 0, 24)
		W["StudsOffset"] = Vector3["new"](0, 3.8, 0)
		W.AlwaysOnTop = true
		W["MaxDistance"] = 250
		W["Adornee"] = V
		W["Parent"] = V
		local X = Instance["new"]("Frame")
		X["Name"] = "Pill"
		X["Size"] = UDim2["new"](1, 0, 1, 0)
		X["BackgroundColor3"] = z["plate"]
		X.BackgroundTransparency = 0.15
		X["BorderSizePixel"] = 0
		X["Parent"] = W
		local Y = Instance["new"]("UICorner", X)
		Y["CornerRadius"] = UDim.new(0.5, 0)
		local Z = Instance["new"]("UIStroke", X)
		Z["Color"] = Color3["fromRGB"](6, 26, 92)
		Z["Thickness"] = 2.2
		Z["Transparency"] = 0.1
		local _ = Instance["new"]("Frame")
		_["Name"] = "BarBg"
		_["Size"] = UDim2["new"](1, -6, 1, -6)
		_["Position"] = UDim2["new"](0, 3, 0, 3)
		_["BackgroundColor3"] = Color3["fromRGB"](10, 42, 138)
		_["BackgroundTransparency"] = 0.75
		_["BorderSizePixel"] = 0
		_["Parent"] = X
		local af = Instance["new"]("UICorner", _)
		af["CornerRadius"] = UDim["new"](0.5, 0)
		local ag = Instance["new"]("Frame")
		ag["Name"] = "Fill"
		ag.Size = UDim2["new"](1, 0, 1, 0)
		ag["BackgroundColor3"] = z["green"]
		ag.BackgroundTransparency = 0.35
		ag["BorderSizePixel"] = 0
		ag["Parent"] = _
		local ah = Instance["new"]("UICorner", ag)
		ah["CornerRadius"] = UDim["new"](0.5, 0)
		local ai = Instance["new"]("TextLabel")
		ai["Name"] = "Status"
		ai["Size"] = UDim2["new"](1, 0, 1, 0)
		ai["BackgroundTransparency"] = 1
		ai["TextColor3"] = z["cream"]
		ai["TextStrokeColor3"] = z["plate"]
		ai.TextStrokeTransparency = 0
		ai["TextSize"] = 11
		ai["FontFace"] = z["heavy"]
		ai["Text"] = "FLIP READY"
		ai["Parent"] = X
		q["selfFlipGui"] = W
		q["selfFlipLabel"] = ai
		q["selfFlipBar"] = ag
		pcall(function()
			local aj = o:FindFirstChild("PlayerGui")
			local ak = aj and (aj:FindFirstChild("CarSoccerHud") or aj:FindFirstChild("CarSoccerMatchHud"))
			local al = ak and ak:FindFirstChild("Canvas")
			if al and not al:FindFirstChild("TurboFlipScreenBadge") then
				local am = Instance["new"]("Frame")
				am.Name = "TurboFlipScreenBadge"
				am["Size"] = UDim2["new"](0, 134, 0, 26)
				am.Position = UDim2["new"](1, -34, 1, -210)
				am["AnchorPoint"] = Vector2["new"](1, 1)
				am["BackgroundColor3"] = z["plate"]
				am["BackgroundTransparency"] = 0.15
				am["BorderSizePixel"] = 0
				local an = Instance["new"]("UICorner", am)
				an["CornerRadius"] = UDim["new"](0.5, 0)
				local ao = Instance["new"]("UIStroke", am)
				ao["Color"] = Color3["fromRGB"](6, 26, 92)
				ao["Thickness"] = 2.2
				local ap = Instance["new"]("Frame", am)
				ap["Name"] = "BarBg"
				ap["Size"] = UDim2["new"](1, -6, 1, -6)
				ap["Position"] = UDim2["new"](0, 3, 0, 3)
				ap.BackgroundTransparency = 0.75
				ap["BackgroundColor3"] = Color3["fromRGB"](10, 42, 138)
				ap["BorderSizePixel"] = 0
				local aq = Instance["new"]("UICorner", ap)
				aq.CornerRadius = UDim["new"](0.5, 0)
				local ar = Instance["new"]("Frame", ap)
				ar["Name"] = "Fill"
				ar["Size"] = UDim2["new"](1, 0, 1, 0)
				ar["BackgroundColor3"] = z["green"]
				ar.BackgroundTransparency = 0.35
				ar["BorderSizePixel"] = 0
				local as = Instance["new"]("UICorner", ar)
				as["CornerRadius"] = UDim["new"](0.5, 0)
				local at = Instance["new"]("TextLabel", am)
				at["Name"] = "Status"
				at["Size"] = UDim2["new"](1, 0, 1, 0)
				at.BackgroundTransparency = 1
				at["FontFace"] = z["heavy"]
				at["TextSize"] = 11
				at.TextColor3 = z["cream"]
				at["TextStrokeColor3"] = z["plate"]
				at.TextStrokeTransparency = 0
				at["Text"] = "FLIP READY"
				am["Parent"] = al
				q.selfFlipScreenBadge = am
				q["selfFlipScreenLabel"] = at
				q.selfFlipScreenBar = ar
			end
		end)
	end
	local function update3DVisualizer(ad, ae, af, ag, ah, ai)
		if not p["showVisualizer"] then
			if aa and aa["Parent"] then
				aa["Parent"] = nil
			end
			return
		end
		ensureVisualizer()
		if aa and aa["Parent"] ~= m then
			aa["Parent"] = m
		end
		local aj = os["clock"]()
		if p["showBoostPads"] and af and #af >= 34 then
			for ak = 1, 34 do
				local al = q["padMarkers"][ak]
				if al then
					local am = af[s[ak]]
					local an = am and (am["isActive"] == true or (am["ticks"] or 0) == 0)
					if an then
						al["part"]["Color"] = Color3["fromRGB"](0, 255, 120)
						al["part"].Transparency = 0.35
						al["label"]["Text"] = string["format"]("#%d\nACT", ak)
					else
						al.part["Color"] = Color3["fromRGB"](255, 40, 40)
						al["part"]["Transparency"] = 0.65
						local ao = am and (am["ticks"] or 0) / 120 or 0
						al["label"]["Text"] = string["format"]("#%d\n%.1fs", ak, ao)
					end
				end
			end
		end
		if p["showCarHitbox"] and q["hitboxRoot"] then
			if ai and ai["root"] then
				if ad and ad["halfExtents"] and ad["hitboxOffset"] then
					local ak = Vector3["new"](
						ad["halfExtents"]["Y"] * 2 * 0.1,
						ad["halfExtents"]["Z"] * 2 * 0.1,
						ad["halfExtents"]["X"] * 2 * 0.1
					)
					local al = Vector3["new"](0, ad["hitboxOffset"].Z * 0.1, -ad["hitboxOffset"]["X"] * 0.1)
					q["hitboxRoot"]["Size"] = ak
					q["hitboxRoot"].CFrame = ai["root"]["CFrame"] * CFrame["new"](al)
				else
					q["hitboxRoot"]["CFrame"] = ai["root"]["CFrame"]
				end
				q["hitboxRoot"]["Transparency"] = 0.85
				if q.hitboxSelection then
					q["hitboxSelection"]["Adornee"] = q["hitboxRoot"]
					q.hitboxSelection["Visible"] = true
				end
			elseif ad then
				local ak = ad["body"]
				local al = getVec3(ak and (ak[v["body"]["position"]] or ak["CUVxcOJcOuIZ4tVqi6"] or ak["pos"]))
					or (
						ad["state"]
						and (
							getVec3(ad["state"][v["body"]["position"]])
							or getVec3(ad["state"]["CUVxcOJcOuIZ4tVqi6"])
							or getVec3(ad["state"]["pos"])
						)
					)
				local am = getVec3(ak and ak[v["body"]["forward"]])
					or ((ak and ak[v["body"]["right"]] and ak[v["body"]["up"]]) and getVec3(ak[v["body"]["right"]]):Cross(
						getVec3(ak[v["body"]["up"]])
					)["Unit"])
					or getVec3(ak and ak["ozDbukKLL4WGWtEhwU30"])
					or getVec3(ak and ak["fwd"])
					or (ad["state"] and getVec3(ad["state"]["rot"] and ad["state"]["rot"]["forward"]))
				local an = getVec3(ak and ak[v["body"]["up"]])
					or (ad["state"] and getVec3(ad["state"]["rot"] and ad.state["rot"]["up"]))
				if al and am and an then
					local ao = uuToWorkspace(al["X"], al["Y"], al["Z"])
					local ap = Vector3["new"](am["X"] * 0.1, am["Z"] * 0.1, am["Y"] * 0.1)["Unit"]
					local aq = Vector3["new"](an["X"] * 0.1, an["Z"] * 0.1, an["Y"] * 0.1)["Unit"]
					local ar = ap:Cross(aq)["Unit"]
					local as = CFrame["fromMatrix"](ao, ar, aq, -ap)
					if ad["halfExtents"] and ad["hitboxOffset"] then
						local at = Vector3.new(
							ad["halfExtents"]["Y"] * 2 * 0.1,
							ad["halfExtents"]["Z"] * 2 * 0.1,
							ad["halfExtents"]["X"] * 2 * 0.1
						)
						local N = Vector3["new"](0, ad["hitboxOffset"]["Z"] * 0.1, -ad["hitboxOffset"]["X"] * 0.1)
						q["hitboxRoot"]["Size"] = at
						q["hitboxRoot"]["CFrame"] = as * CFrame["new"](N)
						q["hitboxRoot"]["Transparency"] = 0.85
						if q["hitboxSelection"] then
							q.hitboxSelection["Adornee"] = q["hitboxRoot"]
							q["hitboxSelection"]["Visible"] = true
						end
					end
				end
			else
				q["hitboxRoot"]["Transparency"] = 1
				if q["hitboxSelection"] then
					q["hitboxSelection"]["Visible"] = false
				end
			end
		elseif q["hitboxRoot"] then
			q.hitboxRoot["Transparency"] = 1
			if q["hitboxSelection"] then
				q["hitboxSelection"].Visible = false
			end
		end
		local ak = p["showDebugVisuals"] and p.showTargetBeam
		if ak and q["beamPart0"] and q["beamPart1"] then
			local al = ai and ai["root"] and ai["root"]["Position"]
			if not al and ad then
				local am = ad["body"]
				local an = getVec3(am and (am[v["body"].position] or am["CUVxcOJcOuIZ4tVqi6"] or am["pos"]))
					or (
						ad["state"]
						and (
							getVec3(ad.state[v["body"]["position"]])
							or getVec3(ad["state"]["CUVxcOJcOuIZ4tVqi6"])
							or getVec3(ad["state"]["pos"])
						)
					)
				if an then
					al = uuToWorkspace(an["X"], an["Y"], an["Z"])
				end
			end
			local am = (
				ah
				and ah["view"]
				and ah["view"]["ball"]
				and ah["view"]["ball"].root
				and ah["view"]["ball"]["root"]["Position"]
			)
			if not am and ae then
				am = uuToWorkspace(ae["X"], ae["Y"], ae["Z"])
			end
			if al and am then
				q["beamPart0"]["CFrame"] = CFrame["new"](al)
				q["beamPart1"]["CFrame"] = CFrame["new"](am)
				local an = q["visualFolder"] and q.visualFolder:FindFirstChild("TargetVectorBeam", true)
				if an then
					an["Enabled"] = true
				end
			end
		else
			local al = q["visualFolder"] and q["visualFolder"]:FindFirstChild("TargetVectorBeam", true)
			if al then
				al["Enabled"] = false
			end
		end
		if p["showBallPrediction"] and q["predictor"] and ag then
			A.update(ag, p["predDuration"], p["predStepTicks"], aj)
			if aj - A.lastDraw >= 1 / 30 then
				A["lastDraw"] = aj
				local al, am, an = A["view"](aj, ae)
				c["draw"](q["trajPool"], q.visualFolder, al, function(ao)
					return uuToWorkspace(ao["X"], ao["Y"], ao["Z"])
				end, p["predOpacity"], an, 0.1)
			end
		else
			if A["job"] or A.started then
				A["invalidate"]()
			end
			for al, am in ipairs(q["trajPool"]) do
				am["Transparency"] = 1
			end
			for al, am in ipairs(q["bouncePool"]) do
				am["part"].Transparency = 1
				if am["sphere"] then
					am["sphere"]["Transparency"] = 1
				end
				am["label"]["Text"] = ""
			end
			if q["landingMarker"] then
				q["landingMarker"]["ring"]["Transparency"] = 1
				if q["landingMarker"]["ghost"] then
					q["landingMarker"]["ghost"]["Transparency"] = 1
				end
				q.landingMarker["pillar"]["Transparency"] = 1
			end
		end
		if p["showFlipIndicator"] and ad then
			local al = (ai and ai["root"])
			if q["selfFlipGui"] then
				if al then
					q["selfFlipGui"]["Adornee"] = al
					q["selfFlipGui"]["Enabled"] = true
				elseif q["selfFlipPart"] and ownPos then
					q["selfFlipPart"]["CFrame"] = CFrame["new"](ownPos["X"], ownPos["Y"] + 3.8, ownPos["Z"])
					q["selfFlipGui"]["Adornee"] = q["selfFlipPart"]
					q.selfFlipGui["Enabled"] = true
				end
			end
			local am = (ad[v["car"]["ground"]] == true)
				or (ad["wheels"] and countWheelsInContact(ad) >= 3)
				or (ad.f4AR71KdqlMF1AwadEwI == true)
				or (ad["isOnGround"] == true)
			local an = (ad[v["car"]["jumped"]] == true)
				or (ad["SJJO0lMJ1E8xXolsw6HH7u"] == true)
				or (ad.hasJumped == true)
			local ao = (ad[v["car"]["flipped"]] == true) or (ad.WmNCI1EudhvVIo == true) or (ad["hasFlipped"] == true)
			local ap = (ad[v["car"]["doubled"]] == true)
				or (ad["llA9HBKKtHp0cwlEPtLK"] == true)
				or (ad.hasDoubleJumped == true)
			local aq = (
				ad[v["car"]["sinceJump"]]
				or ad.bLcOtYuIlA6pNv3Yyr7D
				or ad["qzn5sDXmumcdHZgFS2"]
				or ad["airTime"]
			) or 0
			local ar, as, at
			if am then
				ar = "FLIP READY"
				as = z["green"]
				at = 1
			elseif ao or ap then
				ar = "NO FLIP"
				as = z.red
				at = 0
			elseif not an then
				ar = "FLIP RESET"
				as = Color3["fromRGB"](255, 60, 220)
				at = 1
			else
				local N = math["max"](0, 1.25 - aq)
				at = math["clamp"](N / 1.25, 0, 1)
				if N > 0 then
					ar = string["format"]("FLIP %.2fs", N)
					as = (at > 0.5 and { z["cyan"] } or { (Color3["fromRGB"](255, 210, 0)) })[1]
				else
					ar = "EXPIRED"
					as = z["red"]
					at = 0
				end
			end
			if q["selfFlipLabel"] then
				q.selfFlipLabel["Text"] = ar
				q["selfFlipLabel"]["TextColor3"] = z["cream"]
			end
			if q["selfFlipBar"] then
				q["selfFlipBar"]["Size"] = UDim2["new"](at, 0, 1, 0)
				q.selfFlipBar["BackgroundColor3"] = as
			end
			if q["selfFlipScreenBadge"] then
				q.selfFlipScreenBadge["Visible"] = true
				if q["selfFlipScreenLabel"] then
					q.selfFlipScreenLabel["Text"] = ar
					q["selfFlipScreenLabel"]["TextColor3"] = z.cream
				end
				if q["selfFlipScreenBar"] then
					q["selfFlipScreenBar"]["Size"] = UDim2.new(at, 0, 1, 0)
					q["selfFlipScreenBar"]["BackgroundColor3"] = as
				end
			end
		else
			if q["selfFlipGui"] then
				q["selfFlipGui"]["Enabled"] = false
			end
			if q.selfFlipScreenBadge then
				q["selfFlipScreenBadge"]["Visible"] = false
			end
		end
		if q["goalPlanes"] then
			local al = p["showDebugVisuals"] and 0.8 or 1
			for am, an in ipairs(q["goalPlanes"]) do
				an["Transparency"] = al
			end
		end
	end
	local function extractCarPhysics(ad, ae)
		local af, ag, ah, ai, aj
		if ae then
			af = getVec3(ae[v["body"]["position"]])
				or getVec3(ae["CUVxcOJcOuIZ4tVqi6"])
				or getVec3(ae["pos"])
				or (
					ad
					and ad["state"]
					and (
						getVec3(ad["state"][v.body["position"]])
						or getVec3(ad["state"]["CUVxcOJcOuIZ4tVqi6"])
						or getVec3(ad.state["pos"])
					)
				)
			ag = getVec3(ae[v["body"]["velocity"]])
				or getVec3(ae.W7MQP35knYCy1kL9ZpiKA)
				or getVec3(ae["linVel"])
				or getVec3(ae["vel"])
				or (
					ad
					and ad["state"]
					and (
						getVec3(ad["state"][v["body"]["velocity"]])
						or getVec3(ad["state"]["W7MQP35knYCy1kL9ZpiKA"])
						or getVec3(ad["state"]["vel"])
					)
				)
			ah = getVec3(ae[v["body"]["angular"]])
				or getVec3(ae["Sa73AAQGxCuwmcgO4gq_x4lHCH"])
				or getVec3(ae["angVel"])
				or getVec3(ae["w"])
				or getVec3(ae.XrcQGFSxumtBTxFfaYi)
				or (
					ad
					and ad["state"]
					and (
						getVec3(ad["state"][v.body["angular"]])
						or getVec3(ad["state"]["angVel"])
						or getVec3(ad["state"]["w"])
					)
				)
			aj = getVec3(ae[v["body"]["up"]])
			ai = getVec3(ae[v["body"]["forward"]])
			if not ai and ae[v["body"]["right"]] and ae[v["body"]["up"]] then
				local ak = getVec3(ae[v["body"]["right"]])
				local al = getVec3(ae[v["body"]["up"]])
				if ak and al and ak["Magnitude"] > 0.1 and al["Magnitude"] > 0.1 then
					ai = ak:Cross(al)["Unit"]
				end
			end
			ai = ai or getVec3(ae["ozDbukKLL4WGWtEhwU30"]) or getVec3(ae["fwd"])
			if not ai or not aj then
				if ae["rot"] then
					ai = ai or getVec3(ae["rot"]["forward"] or ae["rot"]["fwd"])
					aj = aj or getVec3(ae["rot"]["up"])
				elseif ad and ad["state"] and ad["state"]["rot"] then
					ai = ai or getVec3(ad["state"]["rot"]["forward"] or ad.state["rot"]["fwd"])
					aj = aj or getVec3(ad["state"]["rot"]["up"])
				end
			end
		end
		af = af or Vector3["new"](0, 0, 0)
		ag = ag or Vector3["new"](0, 0, 0)
		ah = ah or Vector3["new"](0, 0, 0)
		ai = ai or Vector3["new"](0, 0, 1)
		aj = aj or Vector3["new"](0, 1, 0)
		return af, ag, ah, ai, aj
	end
	local ad = {
		["active"] = false,
		["closed"] = false,
		["nextCheck"] = 0,
		["cooldownUntil"] = 0,
		["status"] = "Off",
		["switches"] = 0,
		["returns"] = 0,
	}
	q["autoSwitch"] = ad
	do
		local ae = { ["nexto"] = 0, ["mech"] = 1, ["ggl"] = 1, ["xebec"] = 2 }
		for af, ag in ipairs(b["catalog"]) do
			ae[ag["id"]] = ag["slot"] == "mech" and 1 or ag["slot"] == "nexto" and 0 or 2
		end
		local function finite(af)
			return type(af) == "number" and af == af and math["abs"](af) < math["huge"]
		end
		local function distance(af, ag, ah)
			return math["sqrt"](af * af + ag * ag + ah * ah)
		end
		local function base()
			return b["selected"]
		end
		function ad.message(af)
			if ad["status"] == af then
				return
			end
			ad["status"] = af
			if ad["label"] then
				pcall(function()
					ad["label"]:Set("Auto Switch: " .. af)
				end)
			end
		end
		function ad.release(af, ag, ah)
			if ad["active"] then
				ad.returns = ad["returns"] + 1
			end
			ad["active"] = false
			ad["candidateAt"] = nil
			ad["candidateKind"] = nil
			ad["badAt"] = nil
			ad["badReason"] = nil
			ad["groundAt"] = nil
			ad["airborne"] = false
			ad["origin"] = nil
			ad["cooldownUntil"] = math["max"](ad["cooldownUntil"], ag + (ah or 0))
			q["effectiveBot"] = base()
			ad["lastReason"] = af
			ad["message"](af)
		end
		function ad.manual()
			ad["release"]("Manual selection", os["clock"](), 3)
			ad["nextCheck"] = 0
		end
		function ad.setEnabled(af)
			p.autoSwitchXebec = af == true
			ad["release"](p["autoSwitchXebec"] and "Waiting for wall setup" or "Off", os["clock"](), 0)
			ad["nextCheck"] = 0
		end
		function ad.invalidate(af)
			if ad["active"] or ad["candidateAt"] then
				ad["release"](af or "Waiting for game", os["clock"](), 1)
			end
		end
		local function valid(af)
			if type(af) ~= "table" then
				return false
			end
			for ag, ah in ipairs({ 2, 4, 5, 6, 7, 8, 9, 13, 14, 15, 18, 19, 20, 25, 26, 27, 28, 29, 30, 34 }) do
				if not finite(af[ah]) then
					return false
				end
			end
			return (af[2] == 0 or af[2] == 1)
				and af[19] >= 0
				and af[19] <= 100.01
				and math["abs"](af[4]) < 4500
				and math["abs"](af[5]) < 5900
				and af[6] >= -100
				and af[6] < 2300
				and math["abs"](af[25]) < 4500
				and math["abs"](af[26]) < 6000
				and af[27] >= -100
				and af[27] < 2400
				and af[34] >= 0
				and af[34] <= 5
				and af[34] % 1 == 0
		end
		local function threat(af)
			local ag = af[2] == 0 and 1 or -1
			local ah = af[29] * ag
			if af[26] * ag < -4300 and math["abs"](af[25]) < 1500 and af[27] < 750 then
				return true
			end
			if ah < -350 then
				local ai = (-5050 - af[26] * ag) / ah
				if
					ai >= 0
					and ai < 1.4
					and math["abs"](af[25] + af[28] * ai) < 1400
					and af[27] + af[30] * ai - 325 * ai * ai < 800
				then
					return true
				end
			end
			return false
		end
		local function contested(af, ag)
			local ah = af[34]
			for ai = 0, ah - 1 do
				local aj = 35 + 18 * ai
				local ak, al, am = af[aj], af[aj + 1], af[aj + 2]
				if not finite(ak) or not finite(al) or not finite(am) then
					return true
				end
				if distance(ak - af[25], al - af[26], am - af[27]) + 280 < ag then
					return true
				end
			end
			local ai = 35 + 18 * ah
			local aj = af[ai]
			if not finite(aj) or aj < 0 or aj > 5 or aj % 1 ~= 0 then
				return true
			end
			for ak = 0, aj - 1 do
				local al = ai + 1 + 18 * ak
				local am, an, ao = af[al], af[al + 1], af[al + 2]
				if not finite(am) or not finite(an) or not finite(ao) then
					return true
				end
				local ap = distance(am - af[25], an - af[26], ao - af[27])
				if ap < 420 and ap + 120 < ag then
					return true
				end
			end
			return false
		end
		function ad.setup(af)
			if af[19] < 48 then
				return nil, "Need boost"
			end
			if threat(af) then
				return nil, "Defending"
			end
			local ag, ah, ai, aj, ak, al = af[4], af[5], af[6], af[25], af[26], af[27]
			local am = af[2] == 0 and 1 or -1
			if ak * am < -3300 or math["abs"](ak) > 3900 or math["abs"](ah) > 4100 then
				return nil, "Not a side-wall setup"
			end
			local an = aj >= 0 and 1 or -1
			if aj * an < 3175 or ag * an < 2700 then
				return nil, "Waiting for wall setup"
			end
			local ao = (aj + af[28] * 0.35) * an
			if ao < 3100 or af[30] < -180 or al < 125 or al > 1550 then
				return nil, "Ball is not lifting"
			end
			local ap, aq, ar = aj - ag, ak - ah, al - ai
			local as = distance(ap, aq, ar)
			if as < 100 or as > 1150 then
				return nil, "Waiting for close setup"
			end
			if contested(af, as) then
				return nil, "Waiting for possession"
			end
			local at = (af[13] * ap + af[14] * aq + af[15] * ar) / as
			local N = (af[7] * ap + af[8] * aq + af[9] * ar) / as
			local O = ((af[28] - af[7]) * ap + (af[29] - af[8]) * aq + (af[30] - af[9]) * ar) / as
			if at < 0.4 or N < 180 or O > 650 then
				return nil, "Waiting for alignment"
			end
			if af[8] * am < -300 or af[29] * am < -400 then
				return nil, "Moving away from attack"
			end
			local P = ai < 650
				and al >= ai - 80
				and ar < 850
				and af[30] > 60
				and (af[7] * an > 80 or ag * an > 3550)
				and af[9] > -160
			local Q = ai >= 250
				and ai < 1350
				and as < 650
				and ar > -130
				and ar < 620
				and af[9] > -220
				and al > 300
				and af[30] > -100
			if not P and not Q then
				return nil, "Waiting for a lift"
			end
			local R = math["clamp"]((af[19] - 48) / 32, 0, 1) * 0.2
				+ math.clamp((at - 0.4) / 0.55, 0, 1) * 0.25
				+ math["clamp"](1 - as / 1400, 0, 1) * 0.3
				+ math.clamp((af[30] + 100) / 700, 0, 1) * 0.15
				+ math["clamp"]((aj * an - 3175) / 700, 0, 1) * 0.1
			if R < 0.48 then
				return nil, "Waiting for stronger setup", R
			end
			return Q and "Air carry" or "Wall setup", nil, R
		end
		local function finish(af, ag)
			local ah = ag - ad["startedAt"]
			if threat(af) then
				return "Defensive danger"
			end
			if ah >= 8 then
				return "Play timeout"
			end
			if math["abs"](af[26]) > 5150 then
				return "Play finished"
			end
			if af[6] > 180 then
				ad["airborne"] = true
			end
			local ai = (af[20] == 1 and af[6] < 100 and af[18] > 0.6) or (af[6] < 155 and af[9] < -90 and ad.airborne)
			if ai and ah > 0.7 and (ad["airborne"] or ah > 1.7) then
				ad["groundAt"] = ad["groundAt"] or ag
				if ag - ad["groundAt"] >= 0.15 then
					return "Back near ground"
				end
			else
				ad["groundAt"] = nil
			end
			if not ad["airborne"] and ah > 2.6 then
				return "Setup did not lift"
			end
			local aj = distance(af[25] - af[4], af[26] - af[5], af[27] - af[6])
			local ak = aj > 1850 or (af[19] < 3 and aj > 550) or (ad["airborne"] and af[27] < 130 and aj > 800)
			if ak then
				ad["badAt"] = ad["badAt"] or ag
				if ag - ad["badAt"] >= 0.55 then
					return "Possession lost"
				end
			else
				ad["badAt"] = nil
			end
			ad["message"](ad["airborne"] and "Xebec - air play" or "Xebec - wall setup")
			return nil
		end
		function ad.apply(af, ag, ah, ai)
			ai = ai or os["clock"]()
			local aj = base()
			local ak = not ad.closed
				and p["autoSwitchXebec"] == true
				and q["botActive"]
				and q["wsConnected"]
				and ah
				and type(ag) == "table"
				and not ag["over"]
				and ag.spectating ~= true
				and ag["spectator"] ~= true
				and type(ag["match"]) == "table"
				and ag["match"]["phase"] == "play"
				and ag["match"]["kickoffHit"] ~= false
			if not ak or aj == "xebec_ssl" then
				if ad["active"] or ad["candidateAt"] then
					ad["release"]("Waiting", ai, 1)
				end
				q["effectiveBot"] = aj
				af[1] = ae[aj]
				ad["message"](
					(ad["closed"] or not p["autoSwitchXebec"]) and "Off"
						or aj == "xebec_ssl" and "Xebec selected"
						or "Waiting for active play"
				)
				return aj
			end
			if ag ~= ad["session"] or aj ~= ad["base"] then
				local al = ad["session"] ~= nil
				ad["release"]("Waiting for wall setup", ai, al and 1 or 0)
				ad["session"] = ag
				ad["base"] = aj
				ad["nextCheck"] = 0
			end
			if ai >= ad["nextCheck"] then
				if not ad["active"] and ad["lastCheckedAt"] and ai - ad.lastCheckedAt > 0.25 then
					ad["candidateAt"] = nil
					ad["candidateKind"] = nil
				end
				ad["lastCheckedAt"] = ai
				ad["nextCheck"] = ai + 0.05
				if not valid(af) then
					ad["release"]("Waiting for valid physics", ai, 1)
				elseif ad.active then
					local al = finish(af, ai)
					if al then
						ad["release"](al, ai, 2.5)
					end
				elseif ai < ad["cooldownUntil"] then
					ad["message"]("Cooldown")
				else
					local al, am, an = ad["setup"](af)
					ad["score"] = an or 0
					if al then
						if ad["candidateKind"] ~= al then
							ad.candidateAt = ai
							ad["candidateKind"] = al
						end
						ad["message"]("Checking " .. al:lower())
						if ai - ad["candidateAt"] >= 0.2 then
							ad["active"] = true
							ad["startedAt"] = ai
							ad["origin"] = aj
							ad["airborne"] = af[6] > 180
							ad["switches"] = ad["switches"] + 1
							ad["candidateAt"] = nil
							ad.candidateKind = nil
							ad["message"]("Xebec - " .. al:lower())
						end
					else
						ad["candidateAt"] = nil
						ad["candidateKind"] = nil
						ad["message"](am or "Waiting for wall setup")
					end
				end
			end
			local al = ad["active"] and "xebec_ssl" or aj
			q["effectiveBot"] = al
			af[1] = ae[al]
			return al
		end
		function ad.mount(af)
			ad["label"] = af:CreateText({ ["text"] = "Auto Switch: " .. ad["status"] })
			af:CreateToggle({
				["name"] = "Auto Switch to Xebec SSL",
				["value"] = p["autoSwitchXebec"] == true,
				["description"] = "Let Xebec SSL take promising wall and air plays, then return to your bot.",
				["callback"] = ad["setEnabled"],
			})
		end
		function ad.cleanup()
			ad.release("Off", os["clock"](), 0)
			ad["closed"] = true
		end
	end
	B = function()
		if not v["ready"] and os["clock"]() >= (v["retryAt"] or 0) then
			if discoverGameBindings() then
				local ae, af = pcall(function()
					if not q["predictor"] then
						local ae = findModule("BallPrediction")
						if ae then
							q["predictor"] = require(ae)["new"]()
						end
					end
					A["configure"]()
				end)
				if not ae then
					A["error"] = tostring(af)
				end
			end
		end
		if not v["ready"] then
			return nil
		end
		local ae, af = getGameObjects()
		local ag, ah, ai, aj, ak
		local al, am
		local an, ao, ap
		local aq, ar
		local as = {}
		local at = {}
		local N = nil
		if ae and ae["match"] and ae["match"]["cars"] then
			local O = ae["own"] or ae["index"] or 1
			local P = ae["match"]["cars"][O]
			al = P and (P["car"] or P)
			am = al and al.body
			aq = ae["match"]["ball"]
			ar = aq and aq["body"]
			if ae["view"] and ae["view"]["cars"] then
				N = ae["view"]["cars"][O]
			end
			if am and ar then
				local function validBody(Q)
					for R, S in ipairs({
						v["body"]["position"],
						v["body"]["velocity"],
						v["body"]["angular"],
						v["body"]["forward"],
						v["body"]["right"],
						v["body"]["up"],
					}) do
						local T = getVec3(Q[S])
						if not T or T.Magnitude ~= T["Magnitude"] or T["Magnitude"] > 10000000 then
							return false
						end
					end
					return true
				end
				local Q = true
				for R, S in ipairs({
					v["car"]["ground"],
					v["car"]["jumped"],
					v["car"]["doubled"],
					v["car"]["flipped"],
				}) do
					if type(al[S]) ~= "boolean" then
						Q = false
					end
				end
				if not validBody(am) or not validBody(ar) or not Q then
					q["activeControls"] = nil
					v["ready"] = false
					v["error"] = "Live physics layout changed"
					v["retryAt"] = os["clock"]() + 2
					noteClientError("compatibility", "Live physics layout failed validation; automation paused")
					return nil
				end
			end
			if am then
				ag, ah, ai, aj, ak = extractCarPhysics(al, am)
			end
			if ar then
				an = getVec3(ar[v["body"]["position"]])
					or getVec3(ar["CUVxcOJcOuIZ4tVqi6"])
					or getVec3(ar["pos"])
					or (
						aq["state"]
						and (
							getVec3(aq["state"][v["body"]["position"]])
							or getVec3(aq["state"].CUVxcOJcOuIZ4tVqi6)
							or getVec3(aq["state"]["pos"])
						)
					)
				ao = getVec3(ar[v.body["velocity"]])
					or getVec3(ar["W7MQP35knYCy1kL9ZpiKA"])
					or getVec3(ar.linVel)
					or getVec3(ar["vel"])
					or (
						aq["state"]
						and (
							getVec3(aq["state"][v["body"]["velocity"]])
							or getVec3(aq["state"]["W7MQP35knYCy1kL9ZpiKA"])
							or getVec3(aq["state"]["vel"])
						)
					)
				ap = getVec3(ar[v["body"]["angular"]])
					or getVec3(ar["Sa73AAQGxCuwmcgO4gq_x4lHCH"])
					or getVec3(ar["angVel"])
					or getVec3(ar["w"])
					or getVec3(ar["XrcQGFSxumtBTxFfaYi"])
					or (
						aq["state"]
						and (
							getVec3(aq["state"][v["body"]["angular"]])
							or getVec3(aq["state"]["angVel"])
							or getVec3(aq["state"]["w"])
						)
					)
			end
			local Q = al and al["team"]
			if Q == nil and P and P["team"] ~= nil then
				Q = P["team"]
			end
			if Q == nil then
				Q = ae["team"] or (O <= (ae["match"]["blue"] or 1) and 0 or 1)
			end
			q["team"] = Q
			for R, S in ipairs(ae["match"]["cars"]) do
				if R ~= O and S then
					local T = S["car"] or S
					local U = T["body"]
					if U then
						local V = T["team"]
						if V == nil and S["team"] ~= nil then
							V = S["team"]
						end
						if V == nil then
							V = (R <= (ae["match"]["blue"] or 1)) and 0 or 1
						end
						if V == q["team"] then
							table["insert"](as, T)
						else
							table["insert"](at, T)
						end
					end
				end
			end
		end
		if not ag or not an then
			local O = workspace:FindFirstChild("Bodies")
			if O then
				local P = workspace["CurrentCamera"]
				local Q = P and P["CFrame"]["Position"]
				local R, S = nil, math["huge"]
				for T, U in ipairs(O:GetChildren()) do
					if U:IsA("Model") and (U["Name"]:match("^Car%d+$") or U["Name"] == "Car") then
						local V = U:FindFirstChild("Body") or U["PrimaryPart"] or U:FindFirstChildWhichIsA("BasePart")
						if V and Q then
							local W = (V.Position - Q)["Magnitude"]
							if W < S then
								S = W
								R = V
							end
						end
					end
				end
				if R then
					ag = R["Position"]
					ah = R.AssemblyLinearVelocity
					ai = R["AssemblyAngularVelocity"]
					aj = R.CFrame["LookVector"]
					ak = R["CFrame"]["UpVector"]
				end
				local T = O:FindFirstChild("Ball") or O:FindFirstChildWhichIsA("BasePart")
				if T and not an then
					an = T["Position"]
					ao = T["AssemblyLinearVelocity"]
					ap = T.AssemblyAngularVelocity
				end
			end
		end
		if not ag or not an then
			return nil, nil, nil, nil, nil
		end
		ah = ah or Vector3["new"](0, 0, 0)
		ai = ai or Vector3.new(0, 0, 0)
		aj = aj or Vector3["new"](0, 0, 1)
		ak = ak or Vector3["new"](0, 1, 0)
		ao = ao or Vector3["new"](0, 0, 0)
		ap = ap or Vector3["new"](0, 0, 0)
		q["allyCount"] = #as
		q["oppCount"] = #at
		if #as == 0 and #at == 0 then
			q.matchFormat = "Freeplay Solo"
		elseif #as == 0 and #at == 1 then
			q.matchFormat = "1v1 Duel"
		elseif #as == 1 and #at == 2 then
			q["matchFormat"] = "2v2 Doubles"
		elseif #as == 2 and #at == 3 then
			q["matchFormat"] = "3v3 Standard"
		else
			q["matchFormat"] = string["format"]("%dv%d Match", #as + 1, #at)
		end
		local O = table["create"](34)
		if af and #af >= 34 then
			for P = 1, 34 do
				local Q = af[s[P]]
				O[P] = (Q and (Q["isActive"] == true or (Q["ticks"] or 0) == 0)) and 1 or 0
			end
		else
			for P = 1, 34 do
				O[P] = 1
			end
		end
		local P = {
			p["selectedBot"] == "xebec" and 2 or ((p["selectedBot"] == "mech" or p["selectedBot"] == "ggl") and 1 or 0),
			q["team"],
			0,
			ag["X"],
			ag["Y"],
			ag["Z"],
			ah["X"],
			ah["Y"],
			ah["Z"],
			ai["X"],
			ai["Y"],
			ai["Z"],
			aj["X"],
			aj["Y"],
			aj["Z"],
			ak["X"],
			ak["Y"],
			ak["Z"],
			(al and al["boost"]) or 33.33,
			(
				al
				and (
					al[v["car"]["ground"]] == true
					or (al["wheels"] and countWheelsInContact(al) >= 3)
					or al["f4AR71KdqlMF1AwadEwI"] == true
					or al["isOnGround"] == true
				)
			)
					and 1
				or 0,
			(
				al and (
					al[v["car"]["jumped"]] == true
					or al["SJJO0lMJ1E8xXolsw6HH7u"] == true
					or al["hasJumped"] == true
				)
			)
					and 1
				or 0,
			(
				al
				and (
					al[v["car"]["doubled"]] == true
					or al["llA9HBKKtHp0cwlEPtLK"] == true
					or al["hasDoubleJumped"] == true
				)
			)
					and 1
				or 0,
			(al and (al[v["car"]["flipped"]] == true or al["WmNCI1EudhvVIo"] == true or al["hasFlipped"] == true)) and 1
				or 0,
			(
				al
				and (
					al[v["car"]["sinceJump"]]
					or al["Gm4hu2U3uZcyGDR9AzOb7Y2w"]
					or al["bLcOtYuIlA6pNv3Yyr7D"]
					or al.qzn5sDXmumcdHZgFS2
					or al["airTime"]
				)
			) or 0,
			an["X"],
			an["Y"],
			an["Z"],
			ao["X"],
			ao["Y"],
			ao["Z"],
			ap["X"],
			ap["Y"],
			ap["Z"],
			#as,
		}
		for Q, R in ipairs(as) do
			local S, T, U, V, W = extractCarPhysics(R, R["body"])
			table["insert"](P, S["X"])
			table["insert"](P, S["Y"])
			table["insert"](P, S["Z"])
			table["insert"](P, T["X"])
			table["insert"](P, T["Y"])
			table["insert"](P, T["Z"])
			table["insert"](P, U["X"])
			table["insert"](P, U["Y"])
			table["insert"](P, U["Z"])
			table.insert(P, V["X"])
			table["insert"](P, V["Y"])
			table["insert"](P, V["Z"])
			table["insert"](P, W["X"])
			table["insert"](P, W["Y"])
			table["insert"](P, W["Z"])
			table["insert"](P, R["boost"] or 33.33)
			table["insert"](
				P,
				(
					R[v["car"].ground] == true
					or (R["wheels"] and countWheelsInContact(R) >= 3)
					or R.f4AR71KdqlMF1AwadEwI == true
					or R["isOnGround"] == true
				)
						and 1
					or 0
			)
			table["insert"](
				P,
				(R[v["car"]["jumped"]] == true or R["SJJO0lMJ1E8xXolsw6HH7u"] == true or R["hasJumped"] == true) and 1
					or 0
			)
		end
		table["insert"](P, #at)
		for Q, R in ipairs(at) do
			local S, T, U, V, W = extractCarPhysics(R, R["body"])
			table["insert"](P, S["X"])
			table["insert"](P, S["Y"])
			table["insert"](P, S["Z"])
			table["insert"](P, T["X"])
			table["insert"](P, T["Y"])
			table["insert"](P, T["Z"])
			table["insert"](P, U["X"])
			table["insert"](P, U["Y"])
			table.insert(P, U["Z"])
			table["insert"](P, V["X"])
			table["insert"](P, V["Y"])
			table["insert"](P, V["Z"])
			table["insert"](P, W["X"])
			table["insert"](P, W.Y)
			table["insert"](P, W["Z"])
			table["insert"](P, R["boost"] or 33.33)
			table.insert(
				P,
				(
					R[v["car"]["ground"]] == true
					or (R["wheels"] and countWheelsInContact(R) >= 3)
					or R["f4AR71KdqlMF1AwadEwI"] == true
					or R["isOnGround"] == true
				)
						and 1
					or 0
			)
			table["insert"](
				P,
				(R[v["car"]["jumped"]] == true or R.SJJO0lMJ1E8xXolsw6HH7u == true or R["hasJumped"] == true) and 1 or 0
			)
		end
		for Q = 1, 34 do
			table["insert"](P, O[Q])
		end
		ad["apply"](P, ae, al ~= nil and am ~= nil and ar ~= nil and isSessionAlive(ae))
		local Q = {
			["_telemetry"] = 2,
			["model"] = ad["active"] and "xebec_ssl" or b["selected"],
			["self"] = b["extra"](al, v["car"]),
			["allies"] = {},
			["opponents"] = {},
		}
		for R, S in ipairs(as) do
			Q["allies"][#Q["allies"] + 1] = b["extra"](S, v["car"])
		end
		for R, S in ipairs(at) do
			Q["opponents"][#Q["opponents"] + 1] = b["extra"](S, v["car"])
		end
		local R = {}
		if af then
			for S = 1, 34 do
				local T = af[s[S]]
				if not T or type(T["cooldown"]) ~= "number" or T["cooldown"] ~= T["cooldown"] then
					R = nil
					break
				end
				R[S] = math["clamp"](T["cooldown"], 0, 30)
			end
		else
			R = nil
		end
		if R then
			Q["pad_timers"] = R
		end
		P[#P + 1] = Q
		return P, al, an, af, aq, ae, N
	end
	local function connectWebSocket()
		if q["wsConnecting"] or (q["wsConnection"] and q.wsConnected) then
			return
		end
		if os["clock"]() - q["lastWsConnectAttempt"] < 2 then
			return
		end
		q["lastWsConnectAttempt"] = os["clock"]()
		q["wsConnecting"] = true
		task.spawn(function()
			local ae, af = pcall(function()
				local ae = p["wsUrl"]
				if not p.authSecret or p["authSecret"] == "none" then
					if getgenv and getgenv()["_TS_AUTH"] and getgenv()["_TS_AUTH"] ~= "none" then
						p["authSecret"] = getgenv()["_TS_AUTH"]
					else
						pcall(function()
							local af = game:HttpGet(p["bridgeUrl"] .. "/client")
							local ag = string.match(af, '_AUTH_TOKEN%s*=%s*"([^"]+)"')
								or string["match"](af, 'authSecret%s*=%s*"([^"]+)"')
							if ag and ag ~= "none" then
								p["authSecret"] = ag
							end
						end)
					end
				end
				if p["authSecret"] and p["authSecret"] ~= "none" then
					ae = ae .. "?auth=" .. p["authSecret"]
				end
				local af = (syn and syn["websocket"] and syn["websocket"]["connect"])
					or (WebSocket and WebSocket["connect"])
					or (websocket and websocket["connect"])
				return af(ae)
			end)
			q["wsConnecting"] = false
			if ae and af then
				q["wsConnection"] = af
				q["wsConnected"] = true
				q["bridgeOnline"] = true
				af["OnMessage"]:Connect(function(ag)
					if x > 0 then
						q["lastPingMs"] = math["floor"]((os["clock"]() - x) * 1000 + 0.5)
					end
					local ah, ai = pcall(function()
						return j:JSONDecode(ag)
					end)
					if ah and type(ai) == "table" then
						q.lastControlTime = os["clock"]()
						if #ai >= 8 then
							q["activeControls"] = {
								["throttle"] = ai[1],
								["steer"] = ai[2],
								["pitch"] = ai[3],
								["yaw"] = ai[4],
								["roll"] = ai[5],
								["jump"] = ai[6] == 1,
								["boost"] = ai[7] == 1,
								["handbrake"] = ai[8] == 1,
							}
						elseif ai["throttle"] ~= nil then
							q["activeControls"] = ai
						end
					end
				end)
				af["OnClose"]:Connect(function()
					q["wsConnected"] = false
					q.wsConnection = nil
					q["bridgeOnline"] = false
					q["activeControls"] = nil
				end)
			else
				q["wsConnected"] = false
				q["wsConnection"] = nil
			end
		end)
	end
	local ae = {
		["status"] = "Ready",
		["revision"] = 0,
		["lastCheck"] = 0,
		["controls"] = {},
		["colorControls"] = {},
		["kitControls"] = {},
	}
	do
		local af = require(findModule("Items"))
		local ag = require(findModule("Loadout"))
		local ah = require(findModule("Art"))
		local ai = {
			{ "car", "Car Body" },
			{ "wheel", "Wheels" },
			{ "decal", "Decal" },
			{ "finish", "Paint Finish" },
			{ "boost", "Boost Style" },
			{ "trail", "Trail" },
			{ "hat", "Topper" },
			{ "plate", "Plate" },
			{ "ball", "Ball Appearance" },
			{ "goal", "Goal Explosion" },
		}
		local function clone(aj)
			return j:JSONDecode(j:JSONEncode(aj))
		end
		function ae.gameCall(aj, ...)
			local ak = getthreadidentity or getidentity
			local al = setthreadidentity or setidentity
			local am = ak and ak()
			if am and al then
				al(2)
			end
			local an = table["pack"](pcall(aj, ...))
			if am and al then
				al(am)
			end
			if not an[1] then
				error(an[2], 0)
			end
			return table["unpack"](an, 2, an["n"])
		end
		ae["data"] = { ["enabled"] = false, ["slots"] = {}, ["colors"] = {}, ["kit"] = {}, ["presets"] = {} }
		ae["catalog"] = {}
		ae["settingsPath"] = "BLASHEY/garage.json"
		ae.originals = setmetatable({}, { ["__mode"] = "k" })
		ae["touched"] = setmetatable({}, { ["__mode"] = "k" })
		local aj = getgenv and getgenv()["XentralGarageSettings"]
		if type(aj) ~= "table" and type(readfile) == "function" then
			pcall(function()
				aj = j:JSONDecode(readfile(ae["settingsPath"]))
			end)
		end
		if type(aj) == "table" then
			ae["data"]["enabled"] = aj["enabled"] == true
			for ak, al in ipairs({ "slots", "colors", "kit", "presets" }) do
				if type(aj[al]) == "table" then
					ae["data"][al] = clone(aj[al])
				end
			end
		end
		for ak, al in ipairs(ai) do
			local am = al[1]
			local an = { "Equipped" }
			local ao = { ["Equipped"] = "" }
			local ap = {}
			if am == "decal" or am == "hat" or am == "plate" then
				an[#an + 1], ao["None"] = "None", "__none"
			end
			local aq = {}
			for ar, as in pairs(af["byId"]) do
				if as.kind == (af["SLOT_KIND"][am] or am) then
					local at = true
					if am == "car" then
						at = not ar:find("_pint_", 1, true) and ah["folder"]("Cars", as["art"]) ~= nil
					elseif am == "wheel" then
						at = ah["folder"]("Wheels", as["art"]) ~= nil
					end
					if at then
						aq[#aq + 1] = { ["id"] = ar, ["name"] = as["name"] or ar }
					end
				end
			end
			table["sort"](aq, function(ar, as)
				return ar["name"] == as["name"] and ar["id"] < as["id"] or ar["name"] < as["name"]
			end)
			for ar, as in ipairs(aq) do
				local at = as["name"]
				if ao[at] then
					at = at .. " (" .. as["id"] .. ")"
				end
				an[#an + 1], ao[at], ap[as["id"]] = at, as["id"], at
			end
			ae["catalog"][am] = { ["options"] = an, ["byLabel"] = ao, ["byId"] = ap }
		end
		function ae.persist()
			if getgenv then
				getgenv().XentralGarageSettings = clone(ae["data"])
			end
			if type(writefile) == "function" then
				pcall(function()
					if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder("BLASHEY") then
						makefolder("BLASHEY")
					end
					writefile(ae.settingsPath, j:JSONEncode(ae["data"]))
				end)
			end
		end
		function ae.message(ak)
			ae["status"] = ak
			if ae["label"] then
				pcall(function()
					ae.label:Set(ak)
				end)
			end
		end
		function ae.look(ak)
			local al = q["team"] == 1 and "orange" or "blue"
			local am = table["clone"](ag["idsFor"](al))
			for an, ao in ipairs(ai) do
				local ap = ao[1]
				local aq = ae["data"]["slots"][ap]
				if aq == "__none" then
					am[ap] = nil
				elseif aq and af["get"](aq) and af["get"](aq)["kind"] == af["SLOT_KIND"][ap] then
					am[ap] = aq
				end
			end
			local an = ag["look"](am, al)
			for ao, ap in ipairs({ "paint", "accent" }) do
				local aq = ae["data"]["colors"][ap]
				if type(aq) == "string" and aq:match("^%x%x%x%x%x%x$") then
					an[ap] = Color3["fromHex"](aq)
					an[ap == "paint" and "rawPaint" or "rawAccent"] = an[ap]
				end
			end
			for ao, ap in ipairs({ "spoiler", "hood", "splitter", "skirts", "diffuser", "exhaust", "roof" }) do
				local aq = tonumber(ae["data"]["kit"][ap])
				if aq and aq >= 0 and aq <= 3 then
					an[ap] = aq > 0 and math["floor"](aq) or nil
				end
			end
			return an, am
		end
		ae["audioTouched"] = setmetatable({}, { ["__mode"] = "k" })
		function ae.boostAudio()
			local ak = ae["audioTarget"]
			if ak and ak["boost"] and ak["boost"]["Parent"] then
				return ak
			end
			ae["audioTarget"] = nil
			local al = os["clock"]()
			if al < (ae["audioNextScan"] or 0) then
				return nil
			end
			ae["audioNextScan"] = al + 2
			if not ae["audioModule"] then
				local am = findModule("SoundFx")
				if am then
					local an, ao = pcall(require, am)
					if an then
						ae["audioModule"] = ao
					end
				end
			end
			local am = ae["audioModule"]
			if
				type(am) ~= "table"
				or type(am["setBoostStyle"]) ~= "function"
				or type(am.boostBase) ~= "function"
				or type(getgc) ~= "function"
			then
				return nil
			end
			local an
			for ao, ap in pairs(getgc(true)) do
				if type(ap) == "table" and getmetatable(ap) == am then
					local aq = rawget(ap, "boost")
					if typeof(aq) == "Instance" and aq:IsA("Sound") and aq["Parent"] then
						if an then
							ae.audioStatus = "Ambiguous sound instance"
							return nil
						end
						an = ap
					end
				end
			end
			ae["audioTarget"] = an
			return an
		end
		function ae.equippedBoost()
			local ak = q["team"] == 1 and "orange" or "blue"
			return ag["look"](ag["idsFor"](ak), ak)["boost"]
		end
		function ae.syncBoostSound(ak)
			local al = ae.boostAudio()
			if not al then
				ae["audioStatus"] = "Waiting for native boost audio"
				return false
			end
			local am = ae["audioModule"].boostBase(ak)
			if al["boostBase"] ~= am then
				if not ae["audioTouched"][al] then
					ae["audioTouched"][al] = { ["style"] = ae["equippedBoost"]() }
				end
				if al.boostStart then
					al["boostStart"]:Stop()
				end
				if al["boostEnd"] then
					al["boostEnd"]:Stop()
				end
				al:setBoostStyle(ak)
			end
			ae["audioStatus"] = "Synced"
			return true
		end
		function ae.restoreBoostSound()
			for ak, al in pairs(ae.audioTouched) do
				if ak["boost"] and ak["boost"]["Parent"] then
					local am, an = pcall(ae["equippedBoost"])
					if not am then
						an = al["style"]
					end
					if ak["boostStart"] then
						ak["boostStart"]:Stop()
					end
					if ak["boostEnd"] then
						ak["boostEnd"]:Stop()
					end
					ak:setBoostStyle(an)
				end
				ae["audioTouched"][ak] = nil
			end
			ae.audioStatus = "Equipped"
		end
		function ae.restoreNative(ak)
			local al = ae["originals"][ak]
			if not al or not ae["touched"][ak] then
				return
			end
			if ak["folder"] and ak["folder"]["Parent"] and ak["match"]["cars"][al["index"]] then
				ak:rebuildCar(al["index"], al["look"])
				if ak["ball"] and al["ball"] then
					ak["ball"]:setArt(al["ball"]["art"], al["ball"]["color"])
				end
				if al["tag"] and al["tag"]["Parent"] == nil and al["names"] then
					ak:setNames(al["names"], al["localIndex"], al["ownIndex"])
				end
			end
			ae["touched"][ak] = nil
		end
		function ae.applyNative(ak)
			local al = q["cachedMatchSession"]
			if not al or not al["view"] or not al["match"] then
				ae["message"]("Waiting for your car...")
				return false
			end
			local am, an = al["view"], al["own"] or al["index"] or 1
			local ao = al["match"].cars[an]
			if not ao or not am["cars"][an] then
				return false
			end
			if not ae.data["enabled"] or (q["presentation"] and q["presentation"]["hidden"]) then
				ae.restore(am)
				ae["message"]("Equipped cosmetics restored")
				return true
			end
			local ap = ae["touched"][am]
			if
				not ak
				and ap
				and ap["revision"] == ae["revision"]
				and ap["model"] == am["cars"][an]
				and ap["index"] == an
			then
				ae["syncBoostSound"](ap["boost"])
				return true
			end
			local aq, ar = ae["look"](al)
			local as = ao["car"] or ao
			local at, N = as["body"], as["halfExtents"]
			if not ae["originals"][am] then
				local O = ag["look"](nil, q["team"] == 1 and "orange" or "blue")
				ae["originals"][am] = {
					["index"] = an,
					["look"] = O,
					["ball"] = O["ball"],
					["names"] = al["names"],
					["tag"] = am["tags"] and am["tags"][an],
					["localIndex"] = am["localIndex"],
					["ownIndex"] = am["ownIndex"],
				}
			end
			local O = am["tags"] and am["tags"][an]
			am:rebuildCar(an, aq)
			if O and al["names"] then
				am:setNames(al["names"], am["localIndex"], am["ownIndex"])
			end
			if am["ball"] and aq["ball"] then
				am["ball"]:setArt(aq["ball"]["art"], aq["ball"]["color"])
			end
			assert(as["body"] == at and as.halfExtents == N, "Visual swap changed physics")
			ae["touched"][am] =
				{ ["revision"] = ae["revision"], ["model"] = am["cars"][an], ["index"] = an, ["boost"] = aq["boost"] }
			ae.syncBoostSound(aq["boost"])
			ae["lastApplied"] = {
				["body"] = aq["art"],
				["wheel"] = aq["wheel"],
				["boost"] = aq["boost"],
				["trail"] = aq["trail"],
				["physicsUnchanged"] = true,
			}
			local P = af["get"](ar["car"])
			ae["message"](
				"Cosmetics: "
					.. (P and P["name"] or aq["art"])
					.. (ar["decal"] and not aq["decal"] and " · decal is not compatible with this body" or "")
			)
			return true
		end
		function ae.restore(ak)
			return ae["gameCall"](function()
				ae["restoreNative"](ak)
				ae["restoreBoostSound"]()
			end)
		end
		function ae.apply(ak)
			return ae["gameCall"](ae["applyNative"], ak)
		end
		function ae.changed()
			ae["revision"] = ae["revision"] + 1
			ae["persist"]()
			local ak, al = pcall(ae["apply"], true)
			if not ak then
				ae["message"]("Could not apply cosmetics: " .. tostring(al))
			end
		end
		function ae.select(ak, al)
			local am = ae.catalog[ak]
			if not am or (al ~= "" and al ~= "__none" and not am["byId"][al]) then
				return false
			end
			ae["data"]["slots"][ak] = al ~= "" and al or nil
			ae.changed()
			return true
		end
		function ae.tick()
			if os["clock"]() - ae["lastCheck"] < 0.5 then
				return
			end
			ae["lastCheck"] = os["clock"]()
			if ae["colorPendingAt"] and os.clock() < ae["colorPendingAt"] then
				return
			end
			if ae["colorPendingAt"] then
				ae["colorPendingAt"] = nil
				ae["persist"]()
			end
			local ak, al = pcall(ae["apply"], false)
			if not ak then
				ae["message"]("Garage: " .. tostring(al))
			end
		end
		function ae.reset()
			ae["data"]["enabled"] = false
			ae["data"]["slots"], ae["data"]["colors"], ae["data"]["kit"] = {}, {}, {}
			for ak in pairs(ae["touched"]) do
				pcall(ae["restore"], ak)
			end
			ae["changed"]()
			ae["refresh"]()
		end
		function ae.savePreset(ak)
			ak = tostring(ak or ""):match("^%s*(.-)%s*$"):sub(1, 40)
			if ak == "" then
				return false
			end
			ae["data"]["presets"][ak] = clone({
				["slots"] = ae["data"]["slots"],
				["colors"] = ae["data"]["colors"],
				["kit"] = ae["data"]["kit"],
			})
			ae["persist"]()
			ae["refresh"]()
			ae.message("Saved preset: " .. ak)
			return true
		end
		function ae.loadPreset(ak)
			local al = ae["data"]["presets"][ak]
			if not al then
				return false
			end
			for am, an in ipairs({ "slots", "colors", "kit" }) do
				ae["data"][an] = clone(al[an] or {})
			end
			ae["data"]["enabled"] = true
			ae["changed"]()
			ae["refresh"]()
			return true
		end
		function ae.refresh()
			ae["refreshing"] = true
			for ak, al in pairs(ae["controls"]) do
				local am = ae["data"]["slots"][ak]
				local an = am == "__none" and "None" or ae["catalog"][ak]["byId"][am] or "Equipped"
				pcall(function()
					al:Set({ an })
				end)
			end
			local ak = ag["look"]()
			for al, am in pairs(ae["colorControls"]) do
				local an = ae["data"]["colors"][al]
				pcall(function()
					am:Set(an and Color3.fromHex(an) or ak[al])
				end)
			end
			for al, am in pairs(ae["kitControls"]) do
				local an = ae["data"]["kit"][al]
				pcall(function()
					am:Set({ an == nil and "Equipped" or an == 0 and "Off" or tostring(an) })
				end)
			end
			if ae.presetDropdown then
				local al = {}
				for am in pairs(ae["data"]["presets"]) do
					al[#al + 1] = am
				end
				table["sort"](al)
				if #al == 0 then
					al = { "No saved presets" }
				end
				pcall(function()
					ae["presetDropdown"]:Refresh(al)
				end)
			end
			if ae["toggle"] then
				pcall(function()
					ae["toggle"]:Set(ae["data"]["enabled"])
				end)
			end
			ae.refreshing = false
		end
		function ae.mount(ak)
			local al = ak:CreateTab({ ["name"] = "Garage", ["icon"] = 93364949241311 })
			ae["tab"] = al
			ae["label"] = al:CreateText({ ["text"] = "Cosmetics are only visible to you" })
			ae["toggle"] = al:CreateToggle({
				["name"] = "Enable Cosmetics",
				["value"] = ae["data"]["enabled"],
				["callback"] = function(am)
					if ae.refreshing then
						return
					end
					ae["data"]["enabled"] = am
					ae["changed"]()
				end,
			})
			for am, an in ipairs(ai) do
				local ao = an[1]
				local ap = ae["catalog"][ao]
				local aq = ae["data"]["slots"][ao]
				local ar = aq == "__none" and "None" or ap["byId"][aq] or "Equipped"
				ae["controls"][ao] = al:CreateDropdown({
					["name"] = an[2],
					["options"] = ap["options"],
					["currentOption"] = { ar },
					["multipleOptions"] = false,
					["flag"] = "Garage_" .. ao,
					["callback"] = function(as)
						if ae["refreshing"] then
							return
						end
						local at = type(as) == "table" and as[1] or as
						if ap["byLabel"][at] ~= nil then
							ae["select"](ao, ap["byLabel"][at])
						end
					end,
				})
			end
			for am, an in ipairs({ { "paint", "Body Color" }, { "accent", "Accent Color" } }) do
				local ao = an[1]
				local ap = ag["look"]()[ao]
				local aq = ae["data"]["colors"][ao] and Color3["fromHex"](ae["data"]["colors"][ao]) or ap
				ae["colorControls"][ao] = al:CreateColorPicker({
					["name"] = an[2],
					["color"] = aq,
					["value"] = aq,
					["currentColor"] = aq,
					["callback"] = function(ar)
						if ae["refreshing"] or typeof(ar) ~= "Color3" then
							return
						end
						ae["data"]["colors"][ao] = ar:ToHex()
						ae["revision"] = ae["revision"] + 1
						ae["colorPendingAt"] = os["clock"]() + 0.15
					end,
				})
			end
			al:CreateButton({
				["name"] = "Use Equipped Colors",
				["callback"] = function()
					ae["data"]["colors"] = {}
					ae["changed"]()
					ae["refresh"]()
				end,
			})
			for am, an in ipairs({ "spoiler", "hood", "splitter", "skirts", "diffuser", "exhaust", "roof" }) do
				ae["kitControls"][an] = al:CreateDropdown({
					["name"] = "Body Kit · " .. an,
					["options"] = { "Equipped", "Off", "1", "2", "3" },
					["currentOption"] = {
						ae["data"]["kit"][an] == nil and "Equipped"
							or ae["data"]["kit"][an] == 0 and "Off"
							or tostring(ae["data"]["kit"][an]),
					},
					["multipleOptions"] = false,
					["callback"] = function(ao)
						if ae["refreshing"] then
							return
						end
						local ap = type(ao) == "table" and ao[1] or ao
						ae["data"]["kit"][an] = ap == "Off" and 0 or tonumber(ap)
						ae["changed"]()
					end,
				})
			end
			ae["presetName"] = ae["presetName"] or "My Preset"
			al:CreateInput({
				["name"] = "Preset Name",
				["placeholder"] = "Name to save or load",
				["currentValue"] = ae["presetName"],
				["callback"] = function(am)
					ae["presetName"] = tostring(am)
				end,
			})
			local am = {}
			for an in pairs(ae["data"]["presets"]) do
				am[#am + 1] = an
			end
			table["sort"](am)
			if #am == 0 then
				am = { "No saved presets" }
			end
			ae["presetDropdown"] = al:CreateDropdown({
				["name"] = "Saved Presets",
				["options"] = am,
				["currentOption"] = { ae["data"]["presets"][ae.presetName] and ae["presetName"] or am[1] },
				["multipleOptions"] = false,
				["callback"] = function(an)
					if ae["refreshing"] then
						return
					end
					local ao = type(an) == "table" and an[1] or an
					if ae["data"]["presets"][ao] then
						ae.presetName = ao
						ae["loadPreset"](ao)
					end
				end,
			})
			al:CreateButton({
				["name"] = "Save Preset",
				["callback"] = function()
					ae["savePreset"](ae["presetName"])
				end,
			})
			al:CreateButton({
				["name"] = "Load Preset",
				["callback"] = function()
					if not ae["loadPreset"](ae["presetName"]) then
						ae["message"]("No preset named " .. ae["presetName"])
					end
				end,
			})
			al:CreateButton({
				["name"] = "Delete Preset",
				["callback"] = function()
					ae["data"].presets[ae["presetName"]] = nil
					ae["persist"]()
					ae["refresh"]()
					ae["message"]("Preset deleted")
				end,
			})
			al:CreateButton({
				["name"] = "Show Saved Presets",
				["callback"] = function()
					local an = {}
					for ao in pairs(ae["data"]["presets"]) do
						an[#an + 1] = ao
					end
					table["sort"](an)
					ae["message"](#an > 0 and table["concat"](an, " · ") or "No saved presets yet")
				end,
			})
			al:CreateButton({ ["name"] = "Reset Cosmetics", ["callback"] = ae["reset"] })
			ae["message"]("Choose your cosmetics below")
		end
		if D and type(D.goalStyleOf) == "function" then
			ae["originalGoalStyle"] = D["goalStyleOf"]
			ae["goalStyleWrapper"] = function(ak, al, ...)
				if
					ae["data"]["enabled"]
					and not (q["presentation"] and q["presentation"]["hidden"])
					and al ~= nil
					and al == (ak["own"] or ak["index"])
				then
					local am, an = pcall(ae["look"], ak)
					if am and an["goal"] then
						return an["goal"]
					end
				end
				return ae["originalGoalStyle"](ak, al, ...)
			end
			D["goalStyleOf"] = ae["goalStyleWrapper"]
		end
		function ae.cleanup()
			for ak in pairs(ae["touched"]) do
				pcall(ae.restore, ak)
			end
			pcall(ae["gameCall"], ae["restoreBoostSound"])
			if D and D["goalStyleOf"] == ae["goalStyleWrapper"] then
				D["goalStyleOf"] = ae["originalGoalStyle"]
			end
		end
	end
	q["garage"] = ae
	local af = {
		["hidden"] = false,
		["aliasEnabled"] = false,
		["alias"] = "BLASHEY",
		["hideKey"] = Enum["KeyCode"]["Insert"],
		["labels"] = {},
		["guis"] = {},
		["baseline"] = {},
		["connections"] = {},
		["candidates"] = {},
		["cursor"] = 1,
		["nextScan"] = 0,
		["closed"] = false,
	}
	q["presentation"] = af
	do
		local ag = { o:FindFirstChild("PlayerGui"), l }
		pcall(function()
			if gethui then
				ag[#ag + 1] = gethui()
			end
		end)
		local function connect(ah, ai)
			local aj = ah:Connect(ai)
			af["connections"][#af["connections"] + 1] = aj
			return aj
		end
		local function descendants(ah)
			local ai, aj = pcall(function()
				return ah:GetDescendants()
			end)
			return ai and aj or {}
		end
		function af.replace(ah)
			local ai = { o["Name"], o["DisplayName"] }
			table["sort"](ai, function(aj, ak)
				return #aj > #ak
			end)
			for aj, ak in ipairs(ai) do
				if ak ~= "" and (aj == 1 or ak ~= ai[1]) then
					local al = ak:gsub("(%W)", "%%%1")
					ah = ah:gsub("%f[%w_]" .. al .. "%f[^%w_]", function()
						return af["alias"]
					end)
				end
			end
			return ah
		end
		function af.updateLabel(ah, ai)
			if ai["busy"] or not ah["Parent"] then
				return
			end
			local aj = ah["Text"]
			if aj ~= ai["applied"] then
				ai.original = aj
			end
			local ak = (af["aliasEnabled"] and not af["hidden"]) and af["replace"](ai["original"]) or ai["original"]
			ai["applied"] = ak
			if aj ~= ak then
				ai["busy"] = true
				ah["Text"] = ak
				ai["busy"] = false
			end
		end
		function af.watchLabel(ah)
			if af["closed"] or af["labels"][ah] or not (ah:IsA("TextLabel") or ah:IsA("TextButton")) then
				return
			end
			if af["replace"](ah["Text"]) == ah["Text"] then
				return
			end
			local ai = { ["original"] = ah["Text"] }
			af["labels"][ah] = ai
			ai["destroy"] = ah["Destroying"]:Connect(function()
				ai["destroy"]:Disconnect()
				af["labels"][ah] = nil
			end)
			af["updateLabel"](ah, ai)
		end
		af["originalAttributes"] = {}
		for ah, ai in ipairs({ "SLName", "SLAnon", "SLMasked" }) do
			af["originalAttributes"][#af.originalAttributes + 1] = { ["name"] = ai, ["value"] = o:GetAttribute(ai) }
		end
		af["nameModules"] = {}
		local ah = o:FindFirstChild("PlayerScripts")
		if ah then
			for ai, aj in ipairs(ah:GetDescendants()) do
				if aj:IsA("ModuleScript") and aj["Name"] == "LocalNames" then
					local ak, al = pcall(require, aj)
					if
						ak
						and type(al) == "table"
						and type(al["set"]) == "function"
						and type(al["aliasOf"]) == "function"
					then
						local am = { ["userId"] = o["UserId"], ["name"] = o.Name }
						af["nameModules"][#af["nameModules"] + 1] =
							{ ["module"] = al, ["entry"] = am, ["previous"] = al["aliasOf"](am) }
					end
				end
			end
		end
		function af.applyNativeName()
			local ai = af["aliasEnabled"] and not af.hidden
			if af["nativeNameActive"] == ai and af["nativeNameValue"] == af["alias"] then
				return
			end
			af["nativeNameActive"] = ai
			af["nativeNameValue"] = af["alias"]
			ae["gameCall"](function()
				if ai then
					o:SetAttribute("SLName", af["alias"])
					o:SetAttribute("SLAnon", false)
					o:SetAttribute("SLMasked", true)
				else
					for aj, ak in ipairs(af["originalAttributes"]) do
						o:SetAttribute(ak["name"], ak["value"])
					end
				end
				for aj, ak in ipairs(af["nameModules"]) do
					ak["module"]["set"](ak["entry"], ai and af["alias"] or (ak["previous"] or ""))
				end
			end)
		end
		function af.refreshNames()
			af["applyNativeName"]()
			for ai, aj in pairs(af["labels"]) do
				pcall(af["updateLabel"], ai, aj)
			end
		end
		function af.setAlias(ai)
			ai = tostring(ai):gsub("[%c<>&]", ""):match("^%s*(.-)%s*$") or ""
			local aj = utf8["len"](ai)
			if not aj then
				return false
			end
			if aj > 32 then
				ai = ai:sub(1, (utf8["offset"](ai, 33) or #ai + 1) - 1)
			end
			af["alias"] = ai ~= "" and ai or "BLASHEY"
			af.refreshNames()
			return true
		end
		function af.registerGui(ai)
			if af["guis"][ai] or not ai:IsA("ScreenGui") then
				return
			end
			if not ai:FindFirstChild("BLASHEY") and not ai["Name"]:lower():find("blashey") then
				return
			end
			local aj = { ["enabled"] = ai["Enabled"] }
			af["guis"][ai] = aj
			aj["change"] = ai:GetPropertyChangedSignal("Enabled"):Connect(function()
				if af["hidden"] and ai["Enabled"] then
					aj["enabled"] = true
					ai["Enabled"] = false
				end
			end)
			aj["destroy"] = ai.Destroying:Connect(function()
				aj["change"]:Disconnect()
				aj["destroy"]:Disconnect()
				af["guis"][ai] = nil
			end)
			if af["hidden"] then
				ai["Enabled"] = false
			end
		end
		function af.captureGui()
			for ai, aj in ipairs(ag) do
				for ak, al in ipairs(descendants(aj)) do
					if al:IsA("ScreenGui") and not af["baseline"][al] then
						af["registerGui"](al)
					end
				end
			end
		end
		function af.setHidden(ai)
			if af["hidden"] == (ai == true) then
				return
			end
			af["hidden"] = ai == true
			for aj, ak in pairs(af["guis"]) do
				if aj["Parent"] then
					if af["hidden"] then
						ak["enabled"] = aj["Enabled"]
						aj.Enabled = false
					else
						aj["Enabled"] = ak["enabled"]
					end
				end
			end
			if af["hidden"] then
				if aa then
					aa["Parent"] = nil
				end
				if q["selfFlipScreenBadge"] then
					q["selfFlipScreenBadge"]["Visible"] = false
				end
				z["opponents"](nil, false)
				for aj in pairs(ae["touched"]) do
					pcall(ae["restore"], aj)
				end
			else
				ae.lastCheck = 0
			end
			af["refreshNames"]()
		end
		local ai = o:FindFirstChild("PlayerGui")
		if ai then
			local function addLabel(aj)
				if aj:IsA("TextLabel") or aj:IsA("TextButton") then
					af["candidates"][#af["candidates"] + 1] = aj
					af["watchLabel"](aj)
				end
			end
			for aj, ak in ipairs(ai:GetDescendants()) do
				addLabel(ak)
			end
			connect(ai["DescendantAdded"], function(aj)
				if not (aj:IsA("TextLabel") or aj:IsA("TextButton")) then
					return
				end
				task["defer"](function()
					if not af.closed and aj["Parent"] then
						addLabel(aj)
					end
				end)
			end)
		end
		for aj, ak in ipairs(ag) do
			for al, am in ipairs(descendants(ak)) do
				if am:IsA("ScreenGui") then
					af["baseline"][am] = true
				end
			end
			pcall(function()
				connect(ak.DescendantAdded, function(al)
					if not al:IsA("ScreenGui") and al["Name"] ~= "BLASHEY" then
						return
					end
					task["defer"](function()
						if af["closed"] then
							return
						end
						local am = al:IsA("ScreenGui") and al or al:FindFirstAncestorWhichIsA("ScreenGui")
						if
							am
							and (
								am:FindFirstChild("BLASHEY")
								or am["Name"]:lower():find("rayfield")
								or am["Name"]:lower():find("sirius")
							)
						then
							af["registerGui"](am)
						end
					end)
				end)
			end)
		end
		function af.tick()
			if af["closed"] then
				return
			end
			local aj = q["cachedMatchSession"]
			local ak = aj and (aj["own"] or aj["index"] or 1)
			local al = aj and aj["view"] and aj["view"]["tags"] and aj.view["tags"][ak]
			if al and al ~= af["lastTag"] then
				af["lastTag"] = al
				for am, an in ipairs(al:GetDescendants()) do
					af["watchLabel"](an)
				end
			end
			if af["aliasEnabled"] and not af["hidden"] and os["clock"]() >= af["nextScan"] then
				af["nextScan"] = os["clock"]() + 0.25
				for am = 1, 100 do
					local an = af["candidates"][af["cursor"]]
					if not an then
						local ao = {}
						for ap, aq in ipairs(af["candidates"]) do
							if aq["Parent"] then
								ao[#ao + 1] = aq
							end
						end
						af["candidates"] = ao
						af["cursor"] = 1
						break
					end
					af["cursor"] = af["cursor"] + 1
					if an["Parent"] then
						af["watchLabel"](an)
					end
				end
			end
		end
		function af.cleanup()
			af["closed"] = true
			af["aliasEnabled"] = false
			af["setHidden"](false)
			for aj, ak in ipairs(af["connections"]) do
				ak:Disconnect()
			end
			for aj, ak in pairs(af["labels"]) do
				ak["destroy"]:Disconnect()
				pcall(function()
					if aj["Text"] == ak["applied"] then
						aj["Text"] = ak["original"]
					end
				end)
			end
			af["applyNativeName"]()
			for aj, ak in pairs(af["guis"]) do
				ak["change"]:Disconnect()
				ak["destroy"]:Disconnect()
			end
			table["clear"](af["labels"])
			table["clear"](af["guis"])
			table["clear"](af["candidates"])
		end
		function af.mount(aj)
			aj:CreateText({ ["text"] = "Your hide key hides all BLASHEY visuals. Bot controls keep running." })
			aj:CreateDropdown({
				["name"] = "Hide Everything Key",
				["options"] = { "Insert", "End", "F10", "F11" },
				["currentOption"] = { af["hideKey"]["Name"] },
				["multipleOptions"] = false,
				["callback"] = function(ak)
					local al = type(ak) == "table" and ak[1] or ak
					if al and Enum["KeyCode"][al] then
						af["hideKey"] = Enum["KeyCode"][al]
					end
				end,
			})
			aj:CreateToggle({
				["name"] = "Local Name Spoof",
				["value"] = af["aliasEnabled"],
				["description"] = "Only changes your name on your screen",
				["callback"] = function(ak)
					af["aliasEnabled"] = ak
					af["refreshNames"]()
				end,
			})
			aj:CreateInput({
				["name"] = "Display Name",
				["placeholder"] = "Local name",
				["currentValue"] = af["alias"],
				["callback"] = function(ak)
					af["setAlias"](ak)
				end,
			})
		end
	end
	local ag = {
		["enabled"] = false,
		["size"] = 2,
		["mode"] = "normal",
		["lastCheck"] = 0,
		["lastScan"] = -math["huge"],
		["pending"] = false,
		["requestedAt"] = 0,
		["sawQueue"] = false,
		["failures"] = 0,
		["endedAt"] = nil,
		["status"] = "Off",
	}
	q.autoQueue = ag
	do
		local ah = { "Casual 1v1", "Casual 2v2", "Casual 3v3", "Ranked 1v1", "Ranked 2v2", "Ranked 3v3" }
		function ag.message(ai)
			if ag["status"] == ai then
				return
			end
			ag["status"] = ai
			if ag["label"] then
				pcall(function()
					ag["label"]:Set("Auto Queue: " .. ai)
				end)
			end
		end
		function ag.stop(ai)
			ag["enabled"] = false
			if ag["toggle"] then
				pcall(function()
					ag["toggle"]:Set(false)
				end)
			end
			ag["message"](ai)
		end
		function ag.discover()
			if os["clock"]() - ag["lastScan"] < 5 then
				return
			end
			ag["lastScan"] = os["clock"]()
			for ai, aj in ipairs(getgc(true)) do
				if
					type(aj) == "table"
					and type(rawget(aj, "queueProbe")) == "function"
					and typeof(rawget(aj, "gui")) == "Instance"
					and aj["gui"]["Parent"]
					and type(aj["callbacks"]) == "table"
					and type(aj["callbacks"]["playMatch"]) == "function"
				then
					ag["menu"] = aj
				elseif
					type(aj) == "table"
					and type(rawget(aj, "casualGo")) == "function"
					and type(rawget(aj, "party")) == "function"
					and type(rawget(aj, "rankedState")) == "function"
				then
					ag["picker"] = aj
				end
			end
		end
		function ag.tick()
			if not ag["enabled"] or os["clock"]() - ag["lastCheck"] < 1 then
				return
			end
			local ai = os["clock"]()
			ag["lastCheck"] = ai
			if not ag["menu"] or not ag.menu["gui"]["Parent"] then
				ag["discover"]()
			end
			local aj, ak = ag["menu"], ag["picker"]
			if not aj or not ak then
				ag["message"]("Waiting for game menu")
				return
			end
			local al = q["cachedMatchSession"]
			local am = al and al["match"] and al["match"]["phase"]
			if aj["inMatch"] then
				ag["pending"] = false
				ag["sawQueue"] = false
				ag["failures"] = 0
				if am == "over" or am == "finished" or (al and al["over"]) then
					ag["endedAt"] = ag["endedAt"] or ai
					ag["message"]("Match finished")
					if
						ai - ag["endedAt"] >= 5
						and not ag["leaving"]
						and type(aj["callbacks"]["toTitle"]) == "function"
					then
						ag["leaving"] = true
						ae["gameCall"](aj["callbacks"]["toTitle"])
					end
				else
					ag["endedAt"] = nil
					ag.leaving = false
					ag["message"]("Waiting for match to finish")
				end
				return
			end
			ag["leaving"] = false
			ag["endedAt"] = nil
			local an = o:FindFirstChild("PlayerGui")
			local ao = an and an:FindFirstChild("CarSoccerQueueChip")
			if ao and ao["Enabled"] then
				ag["pending"] = true
				ag["sawQueue"] = true
				ag.message("Searching")
				return
			end
			if ag["pending"] then
				if ag["sawQueue"] then
					ag["stop"]("Queue cancelled; stopped")
					return
				end
				if ai - ag.requestedAt < 30 then
					ag["message"]("Waiting for queue response")
					return
				end
				ag["stop"]("No queue confirmation; enable to retry")
				return
			end
			local ap, aq = ae["gameCall"](ak["party"])
			if tonumber(ap) and ap > 1 and not aq then
				ag["message"]("Only the party leader can queue")
				return
			end
			if tonumber(ap) and ap > ag["size"] then
				ag["message"]("Playlist too small for party")
				return
			end
			if ag["mode"] == "ranked" then
				local ar = ae["gameCall"](ak["rankedState"])
				if ar then
					ag["message"]("Ranked unavailable")
					return
				end
			end
			ag["pending"] = true
			ag["requestedAt"] = ai
			ag["sawQueue"] = false
			ag["message"]("Joining playlist")
			ae.gameCall(aj["callbacks"]["playMatch"], ag["size"], ag["mode"], { ag["size"] })
		end
		function ag.mount(ai)
			ag["label"] = ai:CreateText({ ["text"] = "Auto Queue: " .. ag["status"] })
			ai:CreateDropdown({
				["name"] = "Playlist",
				["options"] = ah,
				["currentOption"] = {
					(ag["mode"] == "ranked" and "Ranked " or "Casual ") .. ag["size"] .. "v" .. ag["size"],
				},
				["multipleOptions"] = false,
				["callback"] = function(aj)
					local ak = type(aj) == "table" and aj[1] or aj
					if table["find"](ah, ak) then
						ag["mode"] = ak:find("Ranked", 1, true) and "ranked" or "normal"
						ag["size"] = tonumber(ak:match("(%d)v%d")) or 2
					end
				end,
			})
			ag.toggle = ai:CreateToggle({
				["name"] = "Auto Queue",
				["value"] = ag["enabled"],
				["description"] = "Queue again after a match. Respects party and ranked restrictions.",
				["callback"] = function(aj)
					ag["enabled"] = aj
					ag["pending"] = false
					ag.sawQueue = false
					ag["message"](aj and "Waiting" or "Off")
				end,
			})
		end
	end
	local ah = {
		["mode"] = "Auto",
		["closed"] = false,
		["started"] = false,
		["pending"] = false,
		["generation"] = 0,
		["attempts"] = 0,
		["lastSent"] = -math["huge"],
		["status"] = "Auto",
		["sentOverride"] = false,
	}
	q.deviceReport = ah
	do
		local ai = { ["Auto"] = true, ["Keyboard"] = true, ["Gamepad"] = true, ["Touch"] = true }
		local aj = { ["keyboard"] = true, ["gamepad"] = true, ["touch"] = true, ["console"] = true }
		local function target()
			return ah["mode"] == "Keyboard" and "keyboard"
				or ah["mode"] == "Gamepad" and "gamepad"
				or ah["mode"] == "Touch" and "touch"
				or nil
		end
		function ah.message(ak)
			ah["status"] = ak
			if ah["label"] then
				pcall(function()
					ah["label"]:Set("Platform: " .. ak)
				end)
			end
		end
		local function active()
			local ak = q["cachedMatchSession"]
			if type(ak) ~= "table" or ak["over"] or ak["spectating"] == true or ak.spectator == true then
				return nil
			end
			local al = ak["own"] or ak["index"]
			if type(al) ~= "number" or not isSessionAlive(ak) then
				return nil
			end
			if ak ~= ah["session"] or al ~= ah["index"] then
				ah["generation"] = ah["generation"] + 1
				ah["pending"] = false
				ah["session"] = ak
				ah["index"] = al
				ah["original"] = nil
				ah["observed"] = nil
				ah["sentOverride"] = false
				ah["attempts"] = 0
				ah.lastSent = -math["huge"]
			end
			return ak, al
		end
		local function actual()
			local ak, al = pcall(function()
				return game:GetService("GuiService"):IsTenFootInterface()
			end)
			if ak and al == true then
				return "console"
			end
			if type(J) == "table" and type(J["device"]) == "function" then
				local am, an = pcall(J["device"])
				if am and aj[an] then
					return an
				end
			end
			local am, an = pcall(function()
				return k:GetLastInputType()["Name"]
			end)
			if am and type(an) == "string" then
				if an:sub(1, 7) == "Gamepad" then
					return "gamepad"
				end
				if an == "Touch" then
					return "touch"
				end
				if an == "Keyboard" or an:sub(1, 5) == "Mouse" then
					return "keyboard"
				end
			end
			return ah["original"]
		end
		function ah.restore()
			if not ah["sentOverride"] or not active() or not ah["event"] then
				return
			end
			if not ah["sentOverride"] then
				return
			end
			local ak = actual()
			if not aj[ak] then
				return
			end
			local al = pcall(function()
				ah["event"]:FireServer({ ["kind"] = "device", ["device"] = ak })
			end)
			if al then
				ah["sentOverride"] = false
				ah["observed"] = ak
			end
		end
		function ah.request()
			if ah["closed"] or not ah.started or ah["mode"] == "Auto" or ah["pending"] then
				return
			end
			if not active() then
				ah["message"]("Waiting for a match")
				return
			end
			if not ah["original"] or not ah["event"] then
				ah["message"]("Waiting for scoreboard")
				return
			end
			local ak = target()
			if ah["observed"] == ak then
				ah["message"](ah["mode"] .. " (reported)")
				return
			end
			if ah["attempts"] >= 3 then
				ah["message"]("Game is overriding platform; select again")
				return
			end
			ah["pending"] = true
			local al = ah["generation"]
			task["delay"](math["max"](0.1, 1 - (os["clock"]() - ah["lastSent"])), function()
				if ah["closed"] or al ~= ah["generation"] then
					return
				end
				ah["pending"] = false
				if not active() or al ~= ah["generation"] or ah["mode"] == "Auto" then
					return
				end
				local am = target()
				if ah["observed"] == am or ah["attempts"] >= 3 then
					return
				end
				ah["attempts"] = ah.attempts + 1
				ah["lastSent"] = os["clock"]()
				local an = pcall(function()
					ah["event"]:FireServer({ ["kind"] = "device", ["device"] = am })
				end)
				if an then
					ah.sentOverride = true
					ah["message"]("Waiting for confirmation")
				else
					ah["message"]("Unavailable")
				end
			end)
		end
		function ah.setMode(ak)
			if not ai[ak] then
				return false
			end
			ah["generation"] = ah["generation"] + 1
			ah["pending"] = false
			ah["attempts"] = 0
			ah["mode"] = ak
			if ak == "Auto" then
				ah["restore"]()
				ah.message("Auto")
			else
				ah["request"]()
			end
			return true
		end
		function ah.start()
			if ah["started"] or ah["closed"] then
				return
			end
			local ak = n:FindFirstChild("Match")
			local al = ak and ak:FindFirstChild("Event")
			if not al or not al:IsA("RemoteEvent") then
				ah["message"]("Unavailable")
				return
			end
			ah["started"] = true
			ah["event"] = al
			ah["connection"] = al["OnClientEvent"]:Connect(function(am)
				local an = pcall(function()
					if type(am) ~= "table" or am.kind ~= "scoreboard" or type(am["rows"]) ~= "table" then
						return
					end
					local an, ao = active()
					if not an then
						return
					end
					for ap, aq in pairs(am["rows"]) do
						if type(aq) == "table" and aq["index"] == ao and aj[aq["device"]] then
							if not ah["original"] then
								ah["original"] = aq["device"]
							end
							ah.observed = aq["device"]
							if ah["mode"] ~= "Auto" then
								ah["request"]()
							end
							return
						end
					end
				end)
				if not an then
					ah["message"]("Unavailable")
				end
			end)
			if ah["mode"] ~= "Auto" then
				ah["message"]("Waiting for scoreboard")
			end
		end
		function ah.cleanup()
			ah["generation"] = ah.generation + 1
			ah["pending"] = false
			ah["restore"]()
			ah.closed = true
			if ah["connection"] then
				ah["connection"]:Disconnect()
			end
		end
		function ah.mount(ak)
			ah["label"] = ak:CreateText({ ["text"] = "Platform: " .. ah["status"] })
			ak:CreateDropdown({
				["name"] = "Platform",
				["options"] = { "Auto", "Keyboard", "Gamepad", "Touch" },
				["currentOption"] = { ah["mode"] },
				["multipleOptions"] = false,
				["description"] = "Changes the device reported on the scoreboard",
				["callback"] = function(al)
					ah["setMode"](type(al) == "table" and al[1] or al)
				end,
			})
		end
	end
	local ai = {
		["ready"] = false,
		["closed"] = false,
		["pending"] = false,
		["lastGood"] = nil,
		["status"] = "Settings: session only",
	}
	q["settings"] = ai
	do
		local aj = {
			"antiAfk",
			"smartBallcam",
			"smartBoostCam",
			"kickoffCameraFidget",
			"autoSwitchXebec",
			"autoSkipReplay",
			"humanAssistMode",
			"useNativeHook",
			"horsedashEnabled",
			"showVisualizer",
			"showBallPrediction",
			"showBallWidth",
			"showBounceMarkers",
			"showLandingMarker",
			"showCarHitbox",
			"showBoostPads",
			"showFlipIndicator",
			"showOpponentOverhead",
			"showDebugVisuals",
			"showTargetBeam",
		}
		local ak = {
			["predDuration"] = { 1, 3.5 },
			["predStepTicks"] = { 1, 120 },
			["predOpacity"] = { 0, 100 },
			["visTransparency"] = { 0, 1 },
		}
		local al = { "toggleKey", "guiToggleKey", "visToggleKey", "nextoKey", "mechKey", "xebecKey", "horsedashKey" }
		local am = { "car", "wheel", "decal", "finish", "boost", "trail", "hat", "plate", "ball", "goal" }
		local an = { "spoiler", "hood", "splitter", "skirts", "diffuser", "exhaust", "roof" }
		local ao = tostring(o["UserId"]):gsub("[^%d]", "")
		ai["path"] = "BLASHEY/settings-" .. (ao ~= "" and ao or "default") .. ".json"
		ai["backup"] = ai["path"]:gsub("%.json$", ".backup.json")
		local ap, aq = nil, false
		local function group(ar)
			return type(ar) == "table" and ar or {}
		end
		local function finite(ar)
			return type(ar) == "number" and ar == ar and math["abs"](ar) < math["huge"]
		end
		local function text(ar, as)
			return type(ar) == "string" and #ar <= as and not ar:find("[%z\001-\008\011\012\014-\031]")
		end
		local function keyName(ar)
			local as, at = pcall(function()
				return ar["Name"]
			end)
			return as and type(at) == "string" and (at:match("([%w_]+)$") or at) or nil
		end
		local function keyValue(ar)
			if type(ar) ~= "string" or not ar:match("^[%w_]+$") or ar == "Unknown" then
				return nil
			end
			local as, at = pcall(function()
				return Enum["KeyCode"][ar]
			end)
			return as and at or nil
		end
		local function look(ar)
			ar = group(ar)
			local as = { ["slots"] = {}, ["colors"] = {}, ["kit"] = {} }
			for at, N in ipairs(am) do
				local O = group(ar["slots"])[N]
				if text(O, 160) then
					as["slots"][N] = O
				end
			end
			for at, N in ipairs({ "paint", "accent" }) do
				local O = group(ar["colors"])[N]
				if type(O) == "string" and O:match("^%x%x%x%x%x%x$") then
					as["colors"][N] = O
				end
			end
			for at, N in ipairs(an) do
				local O = group(ar["kit"])[N]
				if finite(O) and O == math["floor"](O) and O >= 0 and O <= 3 then
					as["kit"][N] = O
				end
			end
			return as
		end
		local function garage(ar)
			ar = group(ar)
			local as = look(ar)
			as["enabled"] = ar["enabled"] == true
			as["presets"] = {}
			local at = 0
			for N, O in pairs(group(ar["presets"])) do
				if at >= 100 then
					break
				end
				if text(N, 128) and N ~= "" and type(O) == "table" then
					as["presets"][N] = look(O)
					at = at + 1
				end
			end
			return as
		end
		local function decode(ar)
			if type(ar) ~= "string" or #ar > 256 * 1024 then
				return nil
			end
			local as, at = pcall(function()
				return j:JSONDecode(ar)
			end)
			return as and type(at) == "table" and at["schema"] == 1 and at or nil
		end
		local function read(ar)
			if type(readfile) ~= "function" then
				return nil
			end
			local as, at = pcall(readfile, ar)
			if not as then
				return nil
			end
			return decode(at), at
		end
		ap, ai["lastGood"] = read(ai["path"])
		if not ap then
			ap, ai["lastGood"] = read(ai.backup)
		end
		if not ap and getgenv then
			local ar = getgenv()["BLASHEYSettings"]
			if type(ar) == "table" and ar["schema"] == 1 and ar["userId"] == o["UserId"] then
				ap = ar
			end
		end
		if not ap then
			ai["lastGood"] = nil
		end
		if ap then
			local ar = group(ap["config"])
			for as, at in ipairs(aj) do
				if type(ar[at]) == "boolean" then
					p[at] = ar[at]
				end
			end
			for as, at in pairs(ak) do
				if finite(ar[as]) then
					p[as] = math["clamp"](ar[as], at[1], at[2])
				end
			end
			if
				ar["afterGoal"] == "Stop"
				or ar["afterGoal"] == "Return to own half"
				or ar["afterGoal"] == "Horsedash"
			then
				p["afterGoal"] = ar["afterGoal"]
			end
			if ar["targetRateHz"] == 60 or ar.targetRateHz == 120 then
				p["targetRateHz"] = ar["targetRateHz"]
			end
			if ar["selectedBot"] == "mech" or ar["selectedBot"] == "nexto" or ar["selectedBot"] == "xebec" then
				p.selectedBot = ar["selectedBot"]
			end
			for as, at in ipairs(al) do
				local N = keyValue(ar[at])
				if N then
					p[at] = N
				end
			end
			if type(ap["botActive"]) == "boolean" then
				q["botActive"] = ap["botActive"]
			end
			local as = group(ap["presentation"])
			if text(as["alias"], 256) then
				af["setAlias"](as["alias"])
			end
			if type(as["aliasEnabled"]) == "boolean" then
				af["aliasEnabled"] = as["aliasEnabled"]
			end
			if table["find"]({ "Insert", "End", "F10", "F11" }, as["hideKey"]) then
				af["hideKey"] = keyValue(as["hideKey"]) or af["hideKey"]
			end
			aq = as.hidden == true
			local at = group(ap["autoQueue"])
			ag["enabled"] = at["enabled"] == true
			if at["size"] == 1 or at["size"] == 2 or at["size"] == 3 then
				ag["size"] = at["size"]
			end
			if at["mode"] == "normal" or at["mode"] == "ranked" then
				ag["mode"] = at["mode"]
			end
			ag["status"] = ag["enabled"] and "Waiting" or "Off"
			if type(ap["garage"]) == "table" then
				ae["data"] = garage(ap["garage"])
			end
			if text(ap.presetName, 128) then
				ae["presetName"] = ap["presetName"]
			end
			if
				ap["deviceMode"] == "Auto"
				or ap["deviceMode"] == "Keyboard"
				or ap["deviceMode"] == "Gamepad"
				or ap.deviceMode == "Touch"
			then
				ah["mode"] = ap["deviceMode"]
			end
		elseif type(g) == "boolean" then
			q["botActive"] = g
		end
		function ai.snapshot()
			local ar = {}
			for as, at in ipairs(aj) do
				ar[at] = p[at] == true
			end
			for as, at in pairs(ak) do
				ar[as] = math["clamp"](p[as], at[1], at[2])
			end
			for as, at in ipairs(al) do
				ar[at] = keyName(p[at])
			end
			ar["selectedBot"] = p["selectedBot"]
			ar["targetRateHz"] = p["targetRateHz"]
			ar.afterGoal = p["afterGoal"]
			return {
				["schema"] = 1,
				["userId"] = o["UserId"],
				["config"] = ar,
				["botActive"] = q["botActive"] == true,
				["presentation"] = {
					["alias"] = af["alias"],
					["aliasEnabled"] = af["aliasEnabled"] == true,
					["hideKey"] = keyName(af.hideKey),
					["hidden"] = af["hidden"] == true,
				},
				["autoQueue"] = { ["enabled"] = ag["enabled"] == true, ["size"] = ag["size"], ["mode"] = ag["mode"] },
				["garage"] = garage(ae["data"]),
				["presetName"] = ae["presetName"] or "My Preset",
				["deviceMode"] = ah["mode"],
			}
		end
		function ai.message(ar)
			ai["status"] = ar
			if ai["label"] then
				pcall(function()
					ai["label"]:Set(ar)
				end)
			end
		end
		function ai.flush()
			if not ai["ready"] or ai["closed"] then
				return false
			end
			local ar = ai["snapshot"]()
			if getgenv then
				getgenv()["BLASHEYSettings"] = ar
			end
			local as, at = pcall(function()
				return j:JSONEncode(ar)
			end)
			if not as or #at > 256 * 1024 then
				ai["message"]("Settings: could not save")
				return false
			end
			if type(writefile) ~= "function" or type(readfile) ~= "function" then
				ai["message"]("Settings: session only (executor file access unavailable)")
				return false
			end
			local N = pcall(function()
				if type(makefolder) == "function" then
					if type(isfolder) ~= "function" or not isfolder("BLASHEY") then
						makefolder("BLASHEY")
					end
				end
				if ai["lastGood"] then
					writefile(ai["backup"], ai["lastGood"])
				end
				writefile(ai["path"], at)
				if not ai["lastGood"] then
					writefile(ai.backup, at)
				end
			end)
			if N then
				ai["lastGood"] = at
				ai["message"]("Settings: saved automatically")
			else
				ai["message"]("Settings: session only (file save failed)")
			end
			return N
		end
		function ai.schedule()
			if not ai["ready"] or ai["closed"] or ai["pending"] then
				return
			end
			ai["pending"] = true
			task["delay"](0.25, function()
				ai["pending"] = false
				if not ai["closed"] then
					ai["flush"]()
				end
			end)
		end
		local function wrap(ar)
			return setmetatable({}, {
				["__index"] = function(as, at)
					local N = ar[at]
					if type(N) ~= "function" then
						return N
					end
					return function(O, P, ...)
						if at == "CreateTab" then
							return wrap(N(ar, P, ...))
						end
						if type(P) == "table" and type(P["callback"]) == "function" then
							P = table.clone(P)
							local Q = P["callback"]
							P["callback"] = function(...)
								local R = table["pack"](Q(...))
								ai["schedule"]()
								return table["unpack"](R, 1, R["n"])
							end
						end
						return N(ar, P, ...)
					end
				end,
			})
		end
		ai["wrapWindow"] = wrap
		local function observe(ar, as)
			local at = ar[as]
			ar[as] = function(...)
				local N = table["pack"](at(...))
				ai.schedule()
				return table["unpack"](N, 1, N["n"])
			end
		end
		observe(af, "setHidden")
		observe(af, "setAlias")
		observe(ag, "stop")
		observe(ah, "setMode")
		ae["persist"] = ai["schedule"]
		function ai.start()
			af["refreshNames"]()
			af["setHidden"](aq)
			ah.start()
			ai["ready"] = true
			ai["flush"]()
			pcall(function()
				local ar = o["OnTeleport"]:Connect(function()
					ai["flush"]()
				end)
				table["insert"](q.connections, ar)
			end)
		end
		function ai.close()
			if ai["closed"] then
				return
			end
			ai["flush"]()
			ai["closed"] = true
			ai["pending"] = false
		end
	end
	local aj = nil
	local ak = pcall(function()
		aj = loadstring(game:HttpGet("https://sirius.menu/gen2"))()
	end)
	if not ak or not aj then
		pcall(function()
			aj = loadstring(game:HttpGet("https://sirius.menu/gen2"))()
		end)
	end
	local al = nil
	local am = {}
	if aj then
		_G["XentralRayfield"] = aj
		pcall(function()
			al = aj:CreateWindow({
				["name"] = "BLASHEY",
				["subtitle"] = "https://blashey.xyz/",
				["sidebarLayout"] = true,
				["theme"] = "cobalt",
				["profile"] = "BLASHEY",
				["showName"] = "BLASHEY",
				["configuration"] = { ["autoSave"] = false, ["autoLoad"] = false },
			})
			al = ai["wrapWindow"](al)
			_G["XentralWindow"] = al
			local an = al:CreateTab({ ["name"] = "Automation", ["icon"] = 93364949241311 })
			am["botToggle"] = an:CreateToggle({
				["name"] = "Enable Bot (F6)",
				["description"] = "Turn bot control on or off",
				["value"] = q["botActive"],
				["callback"] = function(ao)
					q["botActive"] = ao
					ad.manual()
					if al and al["Notify"] then
						al:Notify({
							["title"] = "BLASHEY",
							["content"] = ao and "Bot enabled" or "Bot disabled",
							["duration"] = 1.5,
						})
					end
				end,
			})
			b["mount"](an, function(ao)
				p["selectedBot"] = ao
				ad["manual"]()
				q["activeControls"] = nil
				ai["schedule"]()
			end, function()
				return q["botActive"] == true
			end, function(ao)
				q["botActive"] = ao
				q["activeControls"] = nil
				ad["manual"]()
				if am["botToggle"] then
					pcall(function()
						am["botToggle"]:Set(ao)
					end)
				end
				ai.schedule()
			end, function(ao, ap)
				if al and al["Toast"] then
					al:Toast({ ["title"] = ao, ["subtitle"] = ap, ["duration"] = 2, ["position"] = "Bottom" })
				end
			end)
			ad.mount(an)
			an:CreateDropdown({
				["name"] = "After Goals",
				["options"] = { "Return to own half", "Stop", "Horsedash" },
				["currentOption"] = { p["afterGoal"] },
				["multipleOptions"] = false,
				["callback"] = function(ao)
					local ap = type(ao) == "table" and ao[1] or ao
					if ap == "Stop" or ap == "Return to own half" or ap == "Horsedash" then
						p["afterGoal"] = ap
						C:reset()
						ai["schedule"]()
					end
				end,
			})
			an:CreateToggle({
				["name"] = "Anti-AFK",
				["value"] = p["antiAfk"],
				["description"] = "Moves briefly after 10 seconds without input while bot control is off.",
				["callback"] = function(ao)
					p["antiAfk"] = ao == true
					C["lastInput"] = os["clock"]()
					C:reset()
					ai["schedule"]()
				end,
			})
			an:CreateToggle({
				["name"] = "Smart Ballcam",
				["value"] = p["smartBallcam"],
				["description"] = "Runs only while the bot is playing. Car cam for dribbles, bumps and boost.",
				["callback"] = function(ao)
					p["smartBallcam"] = ao == true
					ai["schedule"]()
				end,
			})
			an:CreateToggle({
				["name"] = "Car Cam for Boost",
				["value"] = p["smartBoostCam"],
				["description"] = "Look toward available boost pads when committed to a pickup. Requires Smart Ballcam.",
				["callback"] = function(ao)
					p["smartBoostCam"] = ao == true
					ai["schedule"]()
				end,
			})
			an:CreateToggle({
				["name"] = "Kickoff Camera Fidget",
				["value"] = p["kickoffCameraFidget"],
				["description"] = "Brief camera switches during the kickoff countdown. Requires Smart Ballcam.",
				["callback"] = function(ao)
					p["kickoffCameraFidget"] = ao == true
					ai["schedule"]()
				end,
			})
			an:CreateToggle({
				["name"] = "Horsedash",
				["value"] = p["horsedashEnabled"],
				["description"] = "Hold the Horsedash key on flat ground; release to return control.",
				["callback"] = function(ao)
					p["horsedashEnabled"] = ao == true
					C:reset()
					ai["schedule"]()
				end,
			})
			an:CreateDropdown({
				["name"] = "Horsedash Key",
				["options"] = { "H", "G", "J", "K", "L", "V", "B", "N" },
				["currentOption"] = { p["horsedashKey"]["Name"] },
				["multipleOptions"] = false,
				["callback"] = function(ao)
					local ap = type(ao) == "table" and ao[1] or ao
					if table.find({ "H", "G", "J", "K", "L", "V", "B", "N" }, ap) then
						p["horsedashKey"] = Enum["KeyCode"][ap]
						C:reset()
						ai["schedule"]()
					end
				end,
			})
			am["skipToggle"] = an:CreateToggle({
				["name"] = "Skip Replays",
				["description"] = "Automatically skip goal replays",
				["value"] = p["autoSkipReplay"],
				["callback"] = function(ao)
					p["autoSkipReplay"] = ao
				end,
			})
			am["assistToggle"] = an:CreateToggle({
				["name"] = "Manual Override",
				["description"] = "Use WASD to temporarily take control",
				["value"] = p["humanAssistMode"],
				["callback"] = function(ao)
					p["humanAssistMode"] = ao
				end,
			})
			local ao = al:CreateTab({ ["name"] = "Visuals", ["icon"] = 93364949241311 })
			am["visToggle"] = ao:CreateToggle({
				["name"] = "Show Visuals (F8)",
				["description"] = "Show or hide all overlays",
				["value"] = p.showVisualizer,
				["callback"] = function(ap)
					p["showVisualizer"] = ap
					if not ap and aa then
						aa["Parent"] = nil
					end
				end,
			})
			am["predToggle"] = ao:CreateToggle({
				["name"] = "Ball Prediction",
				["description"] = "Show the predicted ball path",
				["value"] = p["showBallPrediction"],
				["callback"] = function(ap)
					p["showBallPrediction"] = ap
				end,
			})
			am["predSlider"] = ao:CreateSlider({
				["name"] = "Prediction Length (Seconds)",
				["range"] = { 1, 3.5 },
				["increment"] = 0.5,
				["currentOption"] = p.predDuration,
				["callback"] = function(ap)
					p["predDuration"] = ap
				end,
			})
			ao:CreateSlider({
				["name"] = "Prediction Opacity (%)",
				["range"] = { 0, 100 },
				["increment"] = 5,
				["currentOption"] = p["predOpacity"],
				["callback"] = function(ap)
					p["predOpacity"] = ap
				end,
			})
			am["hitboxToggle"] = ao:CreateToggle({
				["name"] = "Car Hitbox",
				["description"] = "Show your car hitbox",
				["value"] = p["showCarHitbox"],
				["callback"] = function(ap)
					p.showCarHitbox = ap
				end,
			})
			am["padsToggle"] = ao:CreateToggle({
				["name"] = "Boost Pads",
				["description"] = "Show boost pad availability and timers",
				["value"] = p.showBoostPads,
				["callback"] = function(ap)
					p["showBoostPads"] = ap
				end,
			})
			am.laserToggle = ao:CreateToggle({
				["name"] = "Ball Line",
				["description"] = "Draw a line from your car to the ball",
				["value"] = p["showTargetBeam"],
				["callback"] = function(ap)
					p["showTargetBeam"] = ap
				end,
			})
			am["flipToggle"] = ao:CreateToggle({
				["name"] = "Flip Indicator",
				["description"] = "Show your flip availability and timer",
				["value"] = p["showFlipIndicator"],
				["callback"] = function(ap)
					p["showFlipIndicator"] = ap
				end,
			})
			am["oppOverheadToggle"] = ao:CreateToggle({
				["name"] = "Opponent Boost and Flip",
				["description"] = "Show boost and flip status on opponent nametags",
				["value"] = p["showOpponentOverhead"],
				["callback"] = function(ap)
					p["showOpponentOverhead"] = ap
				end,
			})
			am.debugVisToggle = ao:CreateToggle({
				["name"] = "Extra Visuals",
				["description"] = "Show goal outlines and the ball line",
				["value"] = p["showDebugVisuals"],
				["callback"] = function(ap)
					p["showDebugVisuals"] = ap
				end,
			})
			local ap, aq = pcall(ae["mount"], al)
			if not ap then
				noteClientError("garage controls", aq)
			end
			local ar = al:CreateTab({ ["name"] = "Match Info", ["icon"] = 93364949241311 })
			am["formatLabel"] = ar:CreateText({ ["text"] = "Match Format: Detecting..." })
			am["teamLabel"] = ar:CreateText({ ["text"] = "Assigned Team: Blue" })
			am["rosterLabel"] = ar:CreateText({ ["text"] = "Roster: 0 Allies | 0 Opponents" })
			am["pingLabel"] = ar:CreateText({ ["text"] = "Bridge Ping: 0 ms" })
			local as = al:CreateTab({ ["name"] = "Settings", ["icon"] = 93364949241311 })
			ai["label"] = as:CreateText({ ["text"] = ai["status"] })
			af["mount"](as)
			ah["mount"](as)
			ag["mount"](an)
			am["rateDropdown"] = as:CreateDropdown({
				["name"] = "Update Rate",
				["options"] = { "120 Hz", "60 Hz" },
				["currentOption"] = { tostring(p["targetRateHz"]) .. " Hz" },
				["multipleOptions"] = false,
				["flag"] = "RateDropdown",
				["callback"] = function(at)
					local N = type(at) == "table" and at[1] or at
					if N and N:find("60") then
						p.targetRateHz = 60
					else
						p["targetRateHz"] = 120
					end
				end,
			})
			am["unloadBtn"] = as:CreateButton({
				["name"] = "Unload",
				["callback"] = function()
					if _G["TurboSoccerBotCleanup"] then
						_G["TurboSoccerBotCleanup"]()
					end
				end,
			})
		end)
	end
	af["captureGui"]()
	ai.start()
	local function getActiveReplayObj()
		for an, ao in ipairs(getgc(true)) do
			if type(ao) == "table" and rawget(ao, "skipVotes") and rawget(ao, "skipPrompt") then
				return ao
			end
		end
		return nil
	end
	local function triggerReplaySkip(an)
		if not p["autoSkipReplay"] then
			return
		end
		pcall(function()
			local ao = game:GetService("ReplicatedStorage")
			local ap = ao and ao:FindFirstChild("Match")
			local aq = ap and ap:FindFirstChild("Event")
			if aq and aq:IsA("RemoteEvent") then
				aq:FireServer({ ["kind"] = "skipReplay" })
			end
		end)
		pcall(function()
			local ao = getActiveReplayObj()
			if ao then
				if not ao["voted"] then
					if ao["onSkip"] then
						pcall(function()
							ao["onSkip"]()
						end)
					end
					if ao["skip"] then
						pcall(function()
							ao:skip()
						end)
					end
				end
				if ao["skipButton"] and typeof(firesignal) == "function" then
					pcall(function()
						firesignal(ao["skipButton"]["Activated"])
					end)
				end
				if ao["repag"] and ao["repag"]["corner"] and typeof(firesignal) == "function" then
					local ap = ao["repag"].corner:FindFirstChild("Skip", true)
					local aq = ap and ap:FindFirstChild("Face")
					if aq then
						pcall(function()
							firesignal(aq["Activated"])
						end)
					end
				end
			end
		end)
		if an and an["Enabled"] then
			pcall(function()
				for ao, ap in ipairs(an:GetDescendants()) do
					if (ap:IsA("TextButton") or ap:IsA("ImageButton")) and typeof(firesignal) == "function" then
						firesignal(ap["Activated"])
						firesignal(ap["MouseButton1Click"])
					end
				end
			end)
		end
		pcall(function()
			local ao = game:GetService("VirtualInputManager")
			if ao then
				ao:SendKeyEvent(true, Enum["KeyCode"]["Space"], false, game)
				task["delay"](0.04, function()
					ao:SendKeyEvent(false, Enum["KeyCode"].Space, false, game)
				end)
			end
		end)
	end
	local function bindReplayWatcher()
		local an = o:FindFirstChild("PlayerGui")
		if not an then
			return
		end
		local function runActiveSkipLoop(ao)
			task["spawn"](function()
				for ap = 1, 30 do
					if not ao or not ao.Enabled or not p["autoSkipReplay"] then
						break
					end
					local aq = getActiveReplayObj()
					if aq and aq["voted"] then
						break
					end
					triggerReplaySkip(ao)
					task["wait"](0.05)
				end
			end)
		end
		local function watchGui(ao)
			if ao["Name"] == "CarSoccerReplay" then
				local ap = ao:GetPropertyChangedSignal("Enabled"):Connect(function()
					if ao["Enabled"] and p["autoSkipReplay"] then
						runActiveSkipLoop(ao)
					end
				end)
				table["insert"](q.connections, ap)
				if ao["Enabled"] and p["autoSkipReplay"] then
					runActiveSkipLoop(ao)
				end
			end
		end
		for ao, ap in ipairs(an:GetChildren()) do
			watchGui(ap)
		end
		local ao = an["ChildAdded"]:Connect(function(ao)
			watchGui(ao)
		end)
		table.insert(q["connections"], ao)
	end
	task["spawn"](bindReplayWatcher)
	connectWebSocket()
	local an = i["Heartbeat"]:Connect(function(an)
		local ao = os["clock"]()
		if not q["wsConnected"] then
			connectWebSocket()
		end
		q.frameCount = q["frameCount"] + 1
		if p["autoSkipReplay"] and (q["frameCount"] % 15 == 0) then
			local ap = o:FindFirstChild("PlayerGui")
			local aq = ap and ap:FindFirstChild("CarSoccerReplay")
			if aq and aq["Enabled"] then
				triggerReplaySkip(aq)
			end
		end
		local ap, aq, ar, as, at, N, O, P = pcall(B)
		if not ap then
			noteClientError("game state", aq)
			aq = nil
		end
		if not aq then
			ad["invalidate"]("Waiting for game")
		end
		if aq and p["showVisualizer"] and not af["hidden"] then
			local Q, R = pcall(update3DVisualizer, ar, as, at, N, O, P)
			if not Q then
				noteClientError("visuals", R)
			end
		end
		ae["tick"]()
		local Q, R = pcall(af["tick"])
		if not Q then
			noteClientError("presentation", R)
		end
		local S, T = pcall(ag["tick"])
		if not S then
			ag["stop"]("Stopped: game menu changed")
			noteClientError("auto queue", T)
		end
		local U, V =
			pcall(z["opponents"], O, p["showVisualizer"] and p.showOpponentOverhead and v["ready"] and not af["hidden"])
		if not U then
			noteClientError("nametag telemetry", V)
		end
		if q["frameCount"] % 30 == 0 and am["formatLabel"] then
			pcall(function()
				am["formatLabel"]:Set("Match Format: " .. q["matchFormat"])
				am["teamLabel"]:Set(
					string["format"]("Assigned Team: %s", q["team"] == 0 and "Blue 🔵" or "Orange 🟠")
				)
				am["rosterLabel"]:Set(
					string["format"]("Roster: %d Allies | %d Opponents", q["allyCount"], q["oppCount"])
				)
				am["pingLabel"]:Set(string["format"]("Bridge Ping: %d ms", q["lastPingMs"]))
			end)
		end
		local W = (ao - (q.lastPhysicsTickTime or 0)) < 0.05
		if not W and q["botActive"] and aq and O and O["match"]["phase"] == "play" and not O.replaying then
			q["dtAccumulator"] = (q["dtAccumulator"] or 0) + an
			local X = 1 / p["targetRateHz"]
			local Y = 0
			while q.dtAccumulator >= X and Y < 4 do
				q["dtAccumulator"] = q.dtAccumulator - X
				Y = Y + 1
				if q.wsConnected and q["wsConnection"] then
					x = ao
					local Z = j:JSONEncode(aq)
					pcall(function()
						q["wsConnection"]:Send(Z)
					end)
				end
			end
			if q["dtAccumulator"] > X * 2 then
				q.dtAccumulator = 0
			end
		end
	end)
	table["insert"](q["connections"], an)
	local ao = k["InputBegan"]:Connect(function(ao, ap)
		if ao.KeyCode == af["hideKey"] and not k:GetFocusedTextBox() then
			af["setHidden"](not af["hidden"])
			return
		end
		if ap or k:GetFocusedTextBox() then
			return
		end
		if
			ao["KeyCode"] == p.toggleKey
			or ao["KeyCode"] == Enum["KeyCode"]["F1"]
			or ao["KeyCode"] == Enum["KeyCode"]["F2"]
			or ao["KeyCode"] == Enum["KeyCode"]["F3"]
		then
			ad["manual"]()
		end
		if ao["KeyCode"] == p["toggleKey"] then
			q["botActive"] = not q["botActive"]
			if am["botToggle"] and am["botToggle"]["Set"] then
				am["botToggle"]:Set(q["botActive"])
			end
		elseif ao["KeyCode"] == Enum["KeyCode"]["F1"] then
			b["quick"](1)
		elseif ao["KeyCode"] == Enum["KeyCode"]["F2"] then
			b["quick"](2)
		elseif ao["KeyCode"] == Enum["KeyCode"]["F3"] then
			b["quick"](3)
		elseif ao["KeyCode"] == p["visToggleKey"] then
			p["showVisualizer"] = not p["showVisualizer"]
			if am["visToggle"] and am["visToggle"]["Set"] then
				am["visToggle"]:Set(p["showVisualizer"])
			end
			if not p["showVisualizer"] and aa then
				aa["Parent"] = nil
			end
		end
		if
			ao["KeyCode"] == p["toggleKey"]
			or ao["KeyCode"] == Enum["KeyCode"]["F1"]
			or ao["KeyCode"] == Enum["KeyCode"]["F2"]
			or ao.KeyCode == Enum["KeyCode"]["F3"]
			or ao["KeyCode"] == p["visToggleKey"]
		then
			ai.schedule()
		end
	end)
	table["insert"](q["connections"], ao)
	_G.TurboSoccerBotCleanup = function()
		C:reset()
		b["close"]()
		ai["close"]()
		ad["cleanup"]()
		ah["cleanup"]()
		ag["enabled"] = false
		pcall(af["cleanup"])
		pcall(z["cleanup"])
		pcall(ae["cleanup"])
		pcall(M["cleanup"])
		for ap, aq in ipairs(q["connections"]) do
			pcall(function()
				aq:Disconnect()
			end)
		end
		if q["wsConnection"] then
			pcall(function()
				q["wsConnection"]:Close()
			end)
		end
		if D and F then
			D["update"] = F
		end
		if D and G then
			D["new"] = G
		end
		if q["cachedMatchSession"] and rawget(q.cachedMatchSession, "_botTickHooked") then
			q["cachedMatchSession"]["onTick"] = rawget(q["cachedMatchSession"], "_botPrevOnTick")
			q["cachedMatchSession"]._botTickHooked = nil
			q["cachedMatchSession"]["_botPrevOnTick"] = nil
		end
		if D and H then
			D["destroy"] = H
		end
		if D and I then
			D["finish"] = I
		end
		for ap, aq in pairs(v["tickHooks"]) do
			if ap["onTick"] == aq["wrapper"] then
				ap["onTick"] = aq["previous"]
			end
			if rawget(ap, "_botInstanceId") == E then
				ap["_botTickHooked"], ap["_botPrevOnTick"], ap["_botInstanceId"] = nil, nil, nil
			end
		end
		if J and K then
			J["read"] = K
		end
		if aa then
			pcall(function()
				aa:Destroy()
			end)
		end
		if q.selfFlipScreenBadge then
			pcall(function()
				q["selfFlipScreenBadge"]:Destroy()
			end)
		end
		for ap, aq in ipairs(workspace:GetDescendants()) do
			if aq["Name"] == "TurboNametagExtension" or aq["Name"] == "TurboOpponentDock" then
				pcall(function()
					aq:Destroy()
				end)
			end
		end
		if _G["XentralRayfield"] and _G["XentralRayfield"]["Destroy"] then
			pcall(function()
				_G["XentralRayfield"]:Destroy()
			end)
		end
		if al then
			pcall(function()
				al:Destroy()
			end)
		end
		pcall(function()
			destroyClutter(gethui and gethui())
		end)
		destroyClutter(o:FindFirstChild("PlayerGui"))
		pcall(function()
			destroyClutter(l)
		end)
		_G["XentralRayfield"] = nil
		_G["XentralWindow"] = nil
		_G.TurboSoccerBotCleanup = nil
		_G["TurboSoccerState"] = nil
	end
	return { ["success"] = true }
end
local function bloxxClient(aa)
	if game["GameId"] ~= 10769066324 and game["PlaceId"] ~= 110443603443743 then
		error("BLASHEY: unsupported Bloxx League place")
	end
	local ab = game:GetService("Players")
	local ac = game:GetService("RunService")
	local ad = game:GetService("HttpService")
	local ae = game:GetService("UserInputService")
	local af = game:GetService("ReplicatedStorage")
	local ag = ab["LocalPlayer"]
	local ah = _G
	if type(getgenv) == "function" then
		local ai, aj = pcall(getgenv)
		if ai and type(aj) == "table" then
			ah = aj
		end
	end
	local ai = ah["_BLASHEY_BLOXX_RUNTIME"] or _G["BloxLeagueState"]
	if ai then
		ai["closed"] = true
	end
	if ai and type(ai["cleanup"]) == "function" then
		pcall(ai["cleanup"])
	elseif type(_G.BloxLeagueBotCleanup) == "function" then
		pcall(_G["BloxLeagueBotCleanup"])
	end
	if _G.TurboSoccerBotCleanup then
		pcall(_G["TurboSoccerBotCleanup"])
	end
	local function unloadWindow(aj)
		if not aj then
			return
		end
		pcall(function()
			if type(aj["Unload"]) == "function" then
				aj:Unload()
			elseif type(aj["Destroy"]) == "function" then
				aj:Destroy()
			end
		end)
		pcall(function()
			if typeof(aj["screenGui"]) == "Instance" then
				aj["screenGui"]:Destroy()
			end
		end)
	end
	local function removeOrphanUI()
		if type(getgc) == "function" then
			local aj, ak = pcall(getgc, true)
			if aj and type(ak) == "table" then
				for al, am in pairs(ak) do
					if type(am) == "table" then
						local an, ao = rawget(am, "main"), rawget(am, "screenGui")
						if
							typeof(an) == "Instance"
							and typeof(ao) == "Instance"
							and ao:IsA("ScreenGui")
							and an["Name"] == "BLASHEY"
						then
							unloadWindow(am)
						end
					end
				end
			end
		end
		local aj = { game:GetService("CoreGui"), ag:FindFirstChild("PlayerGui") }
		if gethui then
			local ak, al = pcall(gethui)
			if ak and al then
				aj[#aj + 1] = al
			end
		end
		for ak, al in ipairs(aj) do
			for am, an in ipairs(al:GetDescendants()) do
				if
					an:IsA("ScreenGui")
					and (an:GetAttribute("BLASHEYProduct") == "bloxx-league" or an:FindFirstChild("BLASHEY"))
				then
					pcall(function()
						an:Destroy()
					end)
				end
			end
		end
	end
	removeOrphanUI()
	local aj = {
		["afterGoal"] = "Return to own half",
		["antiAfk"] = false,
		["smartBallcam"] = false,
		["smartBoostCam"] = true,
		["kickoffCameraFidget"] = false,
		["horsedashEnabled"] = true,
		["horsedashKey"] = "H",
		["bot"] = "mech",
		["enabled"] = false,
		["hitbox"] = true,
		["ballLine"] = false,
		["flip"] = true,
		["hidden"] = false,
		["prediction"] = false,
		["bounces"] = false,
		["predOpacity"] = 100,
		["pads"] = false,
		["opponents"] = true,
		["skipReplay"] = true,
		["autoQueue"] = false,
		["playlist"] = "casual2v2",
		["wsUrl"] = "ws://127.0.0.1:8787/ws",
		["authSecret"] = (getgenv and getgenv()["_TS_AUTH"]) or "none",
	}
	local ak = {
		["version"] = "4.2.0-bloxx",
		["game"] = "bloxx-league",
		["closed"] = false,
		["connected"] = false,
		["sent"] = 0,
		["received"] = 0,
		["lastReply"] = 0,
		["lastSend"] = 0,
		["lastConnect"] = -math["huge"],
		["connections"] = {},
		["errors"] = 0,
		["status"] = "Starting",
	}
	_G["BloxLeagueState"] = ak
	ah._BLASHEY_BLOXX_RUNTIME = ak
	local function toast(al, am)
		if ak["closed"] or aj["hidden"] or not ak["window"] then
			return
		end
		local an, ao = pcall(function()
			ak["window"]:Toast({ ["title"] = al, ["subtitle"] = am, ["duration"] = 1.5, ["position"] = "Bottom" })
		end)
		if an then
			ak["toastCount"] = (ak["toastCount"] or 0) + 1
			ak["lastToast"] = al
		else
			ak["toastError"] = tostring(ao)
		end
	end
	local al = aa["input"]
	local am = aa["prediction"]
	local an, ao = al["Read"], am.Step
	assert(type(an) == "function" and type(ao) == "function", "BLASHEY: native API changed")
	local ap = {
		{ 0, -4240, 70 },
		{ -1792, -4184, 70 },
		{ 1792, -4184, 70 },
		{ -3072, -4096, 73 },
		{ 3072, -4096, 73 },
		{ -940, -3308, 70 },
		{ 940, -3308, 70 },
		{ 0, -2816, 70 },
		{ -3584, -2484, 70 },
		{ 3584, -2484, 70 },
		{ -1788, -2300, 70 },
		{ 1788, -2300, 70 },
		{ -2048, -1036, 70 },
		{ 0, -1024, 70 },
		{ 2048, -1036, 70 },
		{ -3584, 0, 73 },
		{ -1024, 0, 70 },
		{ 1024, 0, 70 },
		{ 3584, 0, 73 },
		{ -2048, 1036, 70 },
		{ 0, 1024, 70 },
		{
			2048,
			1036,
			70,
		},
		{ -1788, 2300, 70 },
		{ 1788, 2300, 70 },
		{ -3584, 2484, 70 },
		{ 3584, 2484, 70 },
		{ 0, 2816, 70 },
		{ -940, 3310, 70 },
		{ 940, 3308, 70 },
		{ -3072, 4096, 73 },
		{ 3072, 4096, 73 },
		{ -1792, 4184, 70 },
		{ 1792, 4184, 70 },
		{ 0, 4240, 70 },
	}
	local aq = { ["prediction"] = nil, ["arena"] = nil, ["nextScan"] = 0, ["padMap"] = nil, ["error"] = nil }
	do
		local function finite(ar)
			return type(ar) == "number" and ar == ar and math["abs"](ar) < math["huge"]
		end
		local function vec(ar)
			return ar ~= nil and finite(ar["X"]) and finite(ar["Y"]) and finite(ar["Z"]) and ar["Magnitude"] < 10000000
		end
		local function shape(ar)
			return type(ar) == "table"
				and rawget(ar, "arena")
				and type(ar["LocalCar"]) == "function"
				and type(ar["Step"]) == "function"
				and type(ar["arena"]) == "table"
				and type(ar["arena"]["cars"]) == "table"
				and ar["arena"]["ball"]
				and type(ar["arena"]["ball"]["GetState"]) == "function"
				and type(ar["arena"]["boostPads"]) == "table"
		end
		function aq.discover(ar)
			if ar < aq["nextScan"] then
				return aq.prediction ~= nil
			end
			aq["nextScan"] = ar + 2
			local as = (debug and debug["getupvalues"]) or getupvalues
			if type(getconnections) ~= "function" or type(as) ~= "function" then
				aq["error"] = "Executor discovery API unavailable"
				return false
			end
			local at
			for g, h in ipairs(getconnections(ac["PreRender"])) do
				if type(h["Function"]) == "function" then
					local i, j = pcall(as, h.Function)
					if i and type(j) == "table" then
						for k, l in pairs(j) do
							if shape(l) and rawget(l, "localCarId") ~= nil then
								if at and at ~= l then
									aq["error"] = "Ambiguous local simulation"
									return false
								end
								at = l
							end
						end
					end
				end
			end
			if not at then
				aq["prediction"] = nil
				aq["arena"] = nil
				aq["error"] = "Waiting for a match"
				return false
			end
			if at ~= aq["prediction"] or at["arena"] ~= aq["arena"] then
				aq["padMap"] = nil
			end
			aq["prediction"] = at
			aq["arena"] = at["arena"]
			aq["error"] = nil
			return true
		end
		function aq.validateState(ar)
			if
				type(ar) ~= "table"
				or not vec(ar["pos"])
				or not vec(ar["vel"])
				or not vec(ar["angVel"])
				or type(ar["rot"]) ~= "table"
				or not vec(ar["rot"]["forward"])
				or not vec(ar["rot"]["up"])
			then
				return false
			end
			return math["abs"](ar["rot"]["forward"]["Magnitude"] - 1) < 0.02
				and math["abs"](ar["rot"]["up"]["Magnitude"] - 1) < 0.02
				and math["abs"](ar["rot"]["forward"]:Dot(ar["rot"]["up"])) < 0.02
		end
		function aq.mapPads(ar)
			if #ar ~= 34 then
				return nil, "Unsupported arena boost layout"
			end
			local as, at = {}, {}
			for g, h in ipairs(ap) do
				local i, j = nil, math["huge"]
				for k, l in ipairs(ar) do
					if l["pos"] and vec(l["pos"]) then
						local m, n = l["pos"]["X"] - h[1], l["pos"]["Y"] - h[2]
						local o = m * m + n * n
						if o < j then
							j = o
							i = k
						end
					end
				end
				if not i or j > 32 * 32 or as[i] then
					return nil, "Boost locations do not match standard arena"
				end
				as[i] = true
				at[g] = i
			end
			return at
		end
		local function append(ar, as, at, g)
			for h, i in ipairs({ as["pos"], as["vel"], as["angVel"], as["rot"]["forward"], as.rot["up"] }) do
				ar[#ar + 1] = i["X"]
				ar[#ar + 1] = i["Y"]
				ar[#ar + 1] = i["Z"]
			end
			ar[#ar + 1] = as["boost"]
			ar[#ar + 1] = as["isOnGround"] and 1 or 0
			ar[#ar + 1] = as["hasJumped"] and 1 or 0
			if g then
				ar[#ar + 1] = as["hasDoubleJumped"] and 1 or 0
				ar[#ar + 1] = as["hasFlipped"] and 1 or 0
				ar[#ar + 1] = as["airTimeSinceJump"]
			end
		end
		local function validCar(ar)
			if not aq.validateState(ar) or not finite(ar["boost"]) or ar["boost"] < 0 or ar["boost"] > 100.01 then
				return false
			end
			for as, at in ipairs({ "isOnGround", "hasJumped", "hasDoubleJumped", "hasFlipped", "isDemoed" }) do
				if type(ar[at]) ~= "boolean" then
					return false
				end
			end
			return finite(ar["airTimeSinceJump"]) and ar.airTimeSinceJump >= 0
		end
		function aq.packet(ar)
			local as, at = aq["prediction"], aq["arena"]
			if not as or not at or as.arena ~= at or not finite(as["tick"]) or not finite(as["localCarId"]) then
				return nil, "Waiting for local car"
			end
			if at["gameMode"] ~= "FOOTBALL" or math.abs((at["tickTime"] or 0) - 1 / 120) > 0.00001 then
				return nil, "Standard soccer mode required"
			end
			local g = as:LocalCar()
			if not g or g["id"] ~= as["localCarId"] or (g["team"] ~= 0 and g["team"] ~= 1) then
				return nil, "No owned car"
			end
			local h = g:GetState()
			if not validCar(h) then
				return nil, "Car state changed"
			end
			if h["isDemoed"] then
				return nil, "Respawning"
			end
			local i = at["ball"]:GetState()
			if type(i) ~= "table" or not vec(i["pos"]) or not vec(i["vel"]) or not vec(i["angVel"]) then
				return nil, "Ball state changed"
			end
			local j, k = {}, {}
			local l = false
			for m, n in ipairs(at["cars"]) do
				if n == g then
					l = true
				else
					if n["team"] ~= 0 and n["team"] ~= 1 then
						return nil, "Invalid team"
					end
					local o = n:GetState()
					if not validCar(o) then
						return nil, "Other car state changed"
					end
					if not o["isDemoed"] then
						local p = n.team == g["team"] and j or k
						p[#p + 1] = { ["car"] = n, ["state"] = o }
					end
				end
			end
			if not l or #j > 2 or #k > 3 then
				return nil, "Unsupported roster"
			end
			if not aq["padMap"] then
				local m, n = aq["mapPads"](at["boostPads"])
				if not m then
					return nil, n
				end
				aq["padMap"] = m
			end
			local m = { ar == "xebec" and 2 or ar == "nexto" and 0 or 1, g["team"], 0 }
			append(m, h, g, true)
			for n, o in ipairs({ i["pos"], i["vel"], i["angVel"] }) do
				m[#m + 1] = o["X"]
				m[#m + 1] = o["Y"]
				m[#m + 1] = o["Z"]
			end
			m[#m + 1] = #j
			for n, o in ipairs(j) do
				append(m, o["state"], o["car"], false)
			end
			m[#m + 1] = #k
			for n, o in ipairs(k) do
				append(m, o["state"], o.car, false)
			end
			for n, o in ipairs(aq["padMap"]) do
				local p = at["boostPads"][o]
				if type(p["isActive"]) ~= "boolean" or not finite(p["cooldown"]) then
					return nil, "Boost state changed"
				end
				m[#m + 1] = p["isActive"] and 1 or 0
			end
			local n = {
				["_telemetry"] = 2,
				["model"] = b["selected"],
				["self"] = b["extra"](h),
				["allies"] = {},
				["opponents"] = {},
				["pad_timers"] = {},
			}
			for o, p in ipairs(j) do
				n["allies"][#n["allies"] + 1] = b["extra"](p["state"])
			end
			for o, p in ipairs(k) do
				n["opponents"][#n["opponents"] + 1] = b["extra"](p["state"])
			end
			for o, p in ipairs(aq.padMap) do
				n["pad_timers"][o] = math["clamp"](at["boostPads"][p]["cooldown"], 0, 30)
			end
			m[#m + 1] = n
			return m, h, g, i
		end
	end
	ak["adapter"] = aq
	local ar = "BLASHEY/bloxx-settings-" .. ag["UserId"] .. ".json"
	local as = {
		"enabled",
		"hitbox",
		"ballLine",
		"flip",
		"hidden",
		"prediction",
		"bounces",
		"pads",
		"opponents",
		"skipReplay",
		"autoQueue",
		"horsedashEnabled",
		"antiAfk",
		"smartBallcam",
		"smartBoostCam",
		"kickoffCameraFidget",
	}
	local at = d["new"]()
	ak["driving"] = at
	at:bindFocus(ae, ak["connections"])
	at:bindActivity(ae, ak["connections"])
	local g = false
	local function snapshot()
		local h = {
			["schema"] = 1,
			["bot"] = aj["bot"],
			["playlist"] = aj["playlist"],
			["predOpacity"] = aj["predOpacity"],
			["afterGoal"] = aj["afterGoal"],
			["horsedashKey"] = aj["horsedashKey"],
		}
		for i, j in ipairs(as) do
			h[j] = aj[j]
		end
		return h
	end
	local function save()
		if type(writefile) ~= "function" then
			return
		end
		pcall(function()
			if type(makefolder) == "function" then
				pcall(makefolder, "BLASHEY")
			end
			local h = ad:JSONEncode(snapshot())
			if type(readfile) == "function" then
				local i, j = pcall(readfile, ar)
				if i then
					local k, l = pcall(ad["JSONDecode"], ad, j)
					if k and type(l) == "table" and l["schema"] == 1 then
						writefile(ar .. ".backup", j)
					end
				end
			end
			writefile(ar, h)
		end)
	end
	local function scheduleSave()
		if g or ak["closed"] then
			return
		end
		g = true
		task["delay"](0.25, function()
			g = false
			if not ak["closed"] then
				save()
			end
		end)
	end
	function ak.setVisual(h, i)
		if ak["closed"] then
			return false
		end
		for j, k in ipairs({ "hitbox", "ballLine", "flip", "prediction", "bounces", "pads", "opponents" }) do
			if h == k and type(i) == "boolean" then
				aj[h] = i
				scheduleSave()
				return true
			end
		end
		return false
	end
	if type(readfile) == "function" then
		for h, i in ipairs({
			ar,
			ar .. ".backup",
		}) do
			local j, k = pcall(readfile, i)
			local l, m = false, nil
			if j and type(k) == "string" and #k < 32768 then
				l, m = pcall(ad["JSONDecode"], ad, k)
			end
			if l and type(m) == "table" and m["schema"] == 1 then
				if m["bot"] == "mech" or m["bot"] == "nexto" or m["bot"] == "xebec" then
					aj["bot"] = m.bot
				end
				if
					m["afterGoal"] == "Stop"
					or m["afterGoal"] == "Return to own half"
					or m["afterGoal"] == "Horsedash"
				then
					aj["afterGoal"] = m["afterGoal"]
				end
				if
					table.find({
						"H",
						"G",
						"J",
						"K",
						"L",
						"V",
						"B",
						"N",
					}, m["horsedashKey"])
				then
					aj["horsedashKey"] = m["horsedashKey"]
				end
				if type(m["playlist"]) == "string" and #m["playlist"] < 32 then
					aj["playlist"] = m["playlist"]
				end
				if type(m["predOpacity"]) == "number" and m["predOpacity"] >= 0 and m["predOpacity"] <= 100 then
					aj["predOpacity"] = m.predOpacity
				end
				for n, o in ipairs(as) do
					if type(m[o]) == "boolean" then
						aj[o] = m[o]
					end
				end
				break
			end
		end
	end
	local h =
		{ ["available"] = false, ["status"] = "Loading", ["nextUpdate"] = 0, ["attempted"] = false, ["requests"] = 0 }
	ak["matchAutomation"] = h
	local i
	local j, k
	local function message(l)
		h["status"] = l
	end
	local function playlist(l)
		for m, n in ipairs(h["playlists"] or {}) do
			if n["id"] == l then
				return n
			end
		end
	end
	local function applySkip()
		if not i then
			return
		end
		i["settings"].Current["skipGoalReplay"] = aj["skipReplay"]
		k = aj["skipReplay"]
	end
	local function found()
		return i and i["search"]["IsFound"]()
	end
	local function cancelOwned()
		if i and h["ownsSearch"] and not h["teleporting"] and not found() then
			pcall(i["menu"]["OnQueue"], "")
		end
		h["ownsSearch"] = false
	end
	function h.setSkip(l)
		if ak["closed"] or type(l) ~= "boolean" then
			return
		end
		aj["skipReplay"] = l
		applySkip()
		scheduleSave()
		toast(l and "Auto Skip Replays on" or "Auto Skip Replays off")
	end
	function h.setPlaylist(l)
		if ak["closed"] or not playlist(l) then
			return false
		end
		if aj.playlist == l then
			return true
		end
		cancelOwned()
		aj["playlist"] = l
		h.attempted = false
		h["due"] = nil
		scheduleSave()
		return true
	end
	function h.setQueue(l)
		if ak["closed"] or type(l) ~= "boolean" then
			return
		end
		if aj["autoQueue"] == l then
			return
		end
		aj["autoQueue"] = l
		h["attempted"] = false
		h["due"] = nil
		if not l then
			cancelOwned()
		end
		scheduleSave()
		message(l and "Waiting for lobby or match end" or "Off")
		toast(l and "Auto Queue on" or "Auto Queue off")
	end
	function h.onQueueResponse(l, m, n, o, p)
		if ak["closed"] then
			return
		end
		if type(p) == "string" and p ~= "" then
			h["matchFound"] = true
			message("Match found")
		elseif type(p) == "string" then
			h.matchFound = false
		end
		if type(l) == "string" then
			h["queued"] = l
			if l ~= "" then
				if l ~= aj["playlist"] then
					h["ownsSearch"] = false
				end
				message("Searching")
			elseif h["attempted"] and not h["matchFound"] then
				message("Queue stopped - toggle Auto Queue to retry")
				h["ownsSearch"] = false
			end
		end
	end
	function h.initialize()
		local l = aa["client"]
		local o = require(l["Settings"])
		local p = require(af["Shared"]["Playlists"])
		local q = require(l["MainMenu"])
		local r = require(l["EndScreen"])
		local s = require(l["SearchTicker"])
		local t = require(l["MenuStage"])
		local u = require(l["PlayMenu"])
		assert(
			type(o["Current"]) == "table"
				and type(p["ALL"]) == "table"
				and type(q["OnQueue"]) == "function"
				and type(s["IsFound"]) == "function"
				and type(u["OnSearch"]) == "function",
			"Native matchmaking API unavailable"
		)
		i = { ["settings"] = o, ["menu"] = q, ["ending"] = r, ["search"] = s, ["stage"] = t, ["play"] = u }
		h["playlists"] = p["ALL"]
		if not playlist(aj["playlist"]) then
			aj["playlist"] = p["ALL"][1] and p.ALL[1]["id"] or "casual2v2"
		end
		j = o["Current"]["skipGoalReplay"]
		applySkip()
		local v = af:FindFirstChild("Queue")
		if v and v:IsA("RemoteEvent") then
			ak["connections"][#ak["connections"] + 1] = v.OnClientEvent:Connect(h["onQueueResponse"])
		end
		h.available = true
		message(aj["autoQueue"] and "Waiting for lobby or match end" or "Off")
	end
	function h.update(l)
		if ak["closed"] or l < h.nextUpdate then
			return
		end
		h["nextUpdate"] = l + 0.25
		if not h["available"] then
			return
		end
		applySkip()
		if not aj["autoQueue"] then
			message("Off")
			return
		end
		if h["teleporting"] or found() or h["matchFound"] then
			message("Match found")
			return
		end
		if i["ending"].Private == true then
			message("Waiting - private match")
			h["due"] = nil
			return
		end
		if i["ending"]["Spectating"] == true then
			message("Waiting - spectating")
			return
		end
		local o = i["ending"]["IsOpen"] == true or i["stage"]["IsShown"] == true
		if not o then
			h["attempted"] = false
			h["ownsSearch"] = false
			h["due"] = nil
			message("Waiting for match end")
			return
		end
		if i.ending["Leader"] ~= true then
			message("Waiting for party leader")
			return
		end
		if i.ending["Searching"] == true or (h["queued"] and h["queued"] ~= "") then
			message("Searching")
			return
		end
		if h["attempted"] then
			if l - (h["requestedAt"] or l) > 15 and h["queued"] == nil then
				message("No queue confirmation - toggle to retry")
			end
			return
		end
		local p = playlist(aj["playlist"])
		if not p then
			message("Choose a playlist")
			return
		end
		if p.ranked and ag["AccountAge"] < 7 then
			message("Ranked requires a 7-day-old account")
			return
		end
		h["due"] = h["due"] or l + 2
		if l < h["due"] then
			message("Queueing shortly")
			return
		end
		h["attempted"] = true
		h.ownsSearch = true
		h["requestedAt"] = l
		h["queued"] = nil
		local q, r = pcall(i["play"]["OnSearch"], { p })
		if not q then
			h["ownsSearch"] = false
			h["error"] = tostring(r)
			message("Queue request failed - toggle to retry")
			return
		end
		h["requests"] = h["requests"] + 1
		message("Requesting " .. p["label"] .. " " .. p["size"])
		toast("Searching for a match", p["label"] .. " " .. p["size"])
	end
	function h.mount(l)
		l:CreateToggle({
			["name"] = "Auto Skip Replays",
			["value"] = aj["skipReplay"],
			["description"] = "Uses the game's automatic replay-skip vote.",
			["callback"] = function(o)
				if ak.uiReady then
					h["setSkip"](o)
				end
			end,
		})
		if not h["available"] then
			l:CreateText({ ["text"] = "Auto Queue unavailable: native menu API changed." })
			return
		end
		local o, p = {}, {}
		local q
		for r, s in ipairs(h["playlists"]) do
			local t = s["label"] .. " " .. s["size"]
			o[#o + 1] = t
			p[t] = s["id"]
			if s["id"] == aj["playlist"] then
				q = t
			end
		end
		l:CreateDropdown({
			["name"] = "Playlist",
			["options"] = o,
			["currentOption"] = { q },
			["multipleOptions"] = false,
			["callback"] = function(r)
				if not ak["uiReady"] then
					return
				end
				local s = type(r) == "table" and r[1] or r
				if p[s] then
					h["setPlaylist"](p[s])
				end
			end,
		})
		l:CreateToggle({
			["name"] = "Auto Queue",
			["value"] = aj["autoQueue"],
			["description"] = "Searches in the lobby or after a public match. Private matches stay untouched.",
			["callback"] = function(r)
				if ak["uiReady"] then
					h["setQueue"](r)
				end
			end,
		})
		h["label"] = l:CreateText({ ["text"] = "Auto Queue: " .. h.status })
		l:CreateText({ ["text"] = "Settings carry over when your executor auto-runs the loader after teleport." })
	end
	function h.cleanup()
		cancelOwned()
		if i and i["settings"].Current["skipGoalReplay"] == k then
			i["settings"]["Current"]["skipGoalReplay"] = j
		end
	end
	local l, o = pcall(h.initialize)
	if not l then
		h["error"] = tostring(o)
		message("Unavailable")
	end
	local function status(p)
		ak["status"] = p
	end
	local function fail(p)
		ak["controls"] = nil
		ak["errors"] = ak["errors"] + 1
		ak.lastError = tostring(p)
	end
	local function canControl()
		local p = aq.prediction and aq["prediction"]:LocalCar()
		return not ak["closed"]
			and aj.enabled
			and ak["connected"]
			and ak["controls"]
			and os["clock"]() - ak["lastReply"] < 0.25
			and os["clock"]() - (ak["lastSample"] or 0) < 0.25
			and p
			and p["state"]
			and not p["state"]["isDemoed"]
	end
	local function controls(p)
		local q = {}
		for r, s in ipairs({ "throttle", "steer", "pitch", "yaw", "roll" }) do
			local t = p[r] ~= nil and p[r] or p[s]
			if type(t) ~= "number" or t ~= t or math["abs"](t) > 1.001 then
				return nil
			end
			q[s] = math["clamp"](t, -1, 1)
		end
		for r, s in ipairs({ "jump", "boost", "handbrake" }) do
			local t = p[r + 5]
			if t == nil then
				t = p[s]
			end
			if t ~= true and t ~= false and t ~= 0 and t ~= 1 then
				return nil
			end
			q[s] = t == true or t == 1
		end
		return q
	end
	ak.buildPacket = function()
		return aq["packet"](aj["bot"])
	end
	function ak.setBot(p, q)
		if ak["closed"] then
			return false
		end
		if p ~= "mech" and p ~= "nexto" and p ~= "xebec" then
			return false
		end
		if aj["bot"] == p then
			return true
		end
		aj.bot = p
		ak["controls"] = nil
		scheduleSave()
		if not q then
			toast(b["label"]() .. (aj["enabled"] and " playing" or " selected"))
		end
		return true
	end
	function ak.setEnabled(p, q)
		if ak["closed"] then
			return
		end
		p = p == true
		if aj.enabled == p then
			return
		end
		aj["enabled"] = p
		ak["controls"] = nil
		scheduleSave()
		if ak["botToggle"] then
			pcall(function()
				ak["botToggle"]:Set(p)
			end)
		end
		if not q then
			toast(b["label"]() .. (p and " playing" or " paused"))
		end
	end
	local function connect()
		if ak["closed"] or ak["connected"] or ak.connecting or os["clock"]() - ak["lastConnect"] < 2 then
			return
		end
		ak["lastConnect"] = os["clock"]()
		ak["connecting"] = true
		task["spawn"](function()
			local p, q = pcall(function()
				assert(type(aj["authSecret"]) == "string" and #aj["authSecret"] >= 10, "Bridge session missing")
				local p = (WebSocket and WebSocket["connect"])
					or (websocket and websocket["connect"])
					or (syn and syn["websocket"] and syn["websocket"]["connect"])
				assert(type(p) == "function", "Executor WebSocket API unavailable")
				return p(aj["wsUrl"] .. "?auth=" .. aj["authSecret"])
			end)
			ak["connecting"] = false
			if ak["closed"] then
				if p and q then
					pcall(function()
						q:Close()
					end)
				end
				return
			end
			if not p then
				status("Waiting for bridge")
				return
			end
			ak["ws"] = q
			ak["connected"] = true
			ak["controls"] = nil
			ak["connections"][#ak["connections"] + 1] = q["OnMessage"]:Connect(function(r)
				if ak["closed"] or ak["ws"] ~= q then
					return
				end
				local s, t = pcall(ad["JSONDecode"], ad, r)
				local u = s and type(t) == "table" and controls(t)
				if u then
					ak["controls"] = u
					ak["lastReply"] = os["clock"]()
					ak["received"] = ak["received"] + 1
				else
					fail("Invalid bridge controls")
				end
			end)
			ak["connections"][#ak["connections"] + 1] = q["OnClose"]:Connect(function()
				if ak["ws"] == q then
					ak["connected"] = false
					ak["controls"] = nil
					ak["ws"] = nil
				end
			end)
		end)
	end
	local function sampleAndSend()
		local p, q, r, s, t = pcall(aq.packet, aj["bot"])
		if not p then
			fail(q)
			return
		end
		if not q then
			ak["controls"] = nil
			status(r)
			return
		end
		ak["lastSample"] = os["clock"]()
		ak["packet"] = q
		ak["ownState"] = r
		ak["ownCar"] = s
		ak["ballState"] = t
		status(aj["enabled"] and (ak.connected and "Playing - " .. b["label"]() or "Waiting for bridge") or "Bot off")
		if aj["enabled"] and ak["connected"] and ak["ws"] and not aq["arena"]:IsBallScored() then
			local u = pcall(function()
				ak["ws"]:Send(ad:JSONEncode(q))
			end)
			if u then
				ak["sent"] = ak["sent"] + 1
				ak["lastSend"] = os["clock"]()
			else
				ak["controls"] = nil
			end
		end
	end
	local function assistedControls()
		local p = aq.prediction
		if ak["closed"] or not p or not aq["arena"] then
			return nil
		end
		local q = aq["arena"]:IsBallScored()
		local r = aj["horsedashEnabled"] and ae:IsKeyDown(Enum["KeyCode"][aj["horsedashKey"]])
		local s = aj.antiAfk and not aj["enabled"] and at:isIdle(os["clock"]())
		if not r and not s and not (aj["enabled"] and q) then
			at:reset()
			return nil
		end
		local t = p:LocalCar()
		if not t or not t["state"] then
			return nil
		end
		local u = t:GetState()
		local v, w = 0, 0
		if r or (q and aj["enabled"] and aj.afterGoal == "Horsedash") then
			for x, y in ipairs(u["wheelsWithContact"] or {}) do
				if y then
					if x <= 2 then
						v = v + 1
					else
						w = w + 1
					end
				end
			end
		end
		return at:choose({
			["session"] = p,
			["tick"] = p["tick"],
			["now"] = os["clock"](),
			["team"] = t["team"],
			["horseProfile"] = "bloxx",
			["botEnabled"] = aj["enabled"],
			["horseHeld"] = r,
			["horseEnabled"] = aj["horsedashEnabled"],
			["antiAfk"] = aj["antiAfk"],
			["focusedText"] = ae:GetFocusedTextBox() ~= nil,
			["goal"] = q,
			["blocked"] = game:GetService("GuiService")["MenuIsOpen"]
				or h["teleporting"]
				or (i and (i["menu"].IsOpen or i["ending"]["IsOpen"])),
			["afterGoal"] = aj["afterGoal"],
			["ground"] = u["isOnGround"],
			["demo"] = u["isDemoed"],
			["pos"] = u["pos"],
			["velocity"] = u["vel"],
			["forward"] = u["rot"]["forward"],
			["right"] = u["rot"]["right"],
			["up"] = u["rot"]["up"],
			["front"] = v,
			["rear"] = w,
			["flip"] = not u.hasFlipped and not u["hasDoubleJumped"],
		})
	end
	local p = function(...)
		local p = assistedControls()
		if p then
			return {
				["throttle"] = p[1],
				["steer"] = p[2],
				["pitch"] = p[3],
				["yaw"] = p[4],
				["roll"] = p[5],
				["jump"] = p[6] == 1,
				["boost"] = p[7] == 1,
				["handbrake"] = p[8] == 1,
			}
		end
		if canControl() then
			local q = ak["controls"]
			return {
				["throttle"] = q["throttle"],
				["steer"] = q["steer"],
				["pitch"] = q.pitch,
				["yaw"] = q["yaw"],
				["roll"] = q["roll"],
				["jump"] = q["jump"],
				["boost"] = q["boost"],
				["handbrake"] = q["handbrake"],
			}
		end
		return an(...)
	end
	local q = function(q, r, ...)
		if q == aq["prediction"] and not ak["closed"] then
			sampleAndSend()
		end
		return ao(q, r, ...)
	end
	al["Read"] = p
	am["Step"] = q
	local r = Instance["new"]("Folder")
	r["Name"] = "BLASHEYBloxxVisuals"
	r.Parent = workspace
	local s = Instance["new"]("Part")
	s["Anchored"] = true
	s["CanCollide"] = false
	s["CanTouch"] = false
	s["CanQuery"] = false
	s["Transparency"] = 1
	s["CastShadow"] = false
	s["Parent"] = r
	local t = Instance["new"]("SelectionBox")
	t.Adornee = s
	t["Color3"] = Color3["fromRGB"](70, 220, 245)
	t["LineThickness"] = 0.025
	t["SurfaceTransparency"] = 1
	t["Parent"] = s
	local u = Instance["new"]("BillboardGui")
	u["Size"] = UDim2["fromOffset"](100, 18)
	u["StudsOffset"] = Vector3["new"](0, 2.5, 0)
	u["AlwaysOnTop"] = true
	u["Adornee"] = s
	u["Parent"] = s
	local v = Instance["new"]("TextLabel")
	v["Size"] = UDim2["fromScale"](1, 1)
	v.BackgroundColor3 = Color3["fromRGB"](9, 25, 60)
	v["BackgroundTransparency"] = 0.45
	v["TextStrokeTransparency"] = 0.4
	v["TextColor3"] = Color3["fromRGB"](200, 255, 255)
	v["Font"] = Enum["Font"]["GothamBold"]
	v["TextSize"] = 11
	v["Parent"] = u
	local w = Instance["new"]("Attachment")
	w["Parent"] = s
	local x = Instance["new"]("Part")
	x["Anchored"] = true
	x["Transparency"] = 1
	x["CanCollide"] = false
	x["CanTouch"] = false
	x["CanQuery"] = false
	x["Size"] = Vector3["one"]
	x["Parent"] = r
	local y = Instance["new"]("Attachment")
	y["Parent"] = x
	local z = Instance["new"]("Beam")
	z["Attachment0"] = w
	z["Attachment1"] = y
	z["Width0"] = 0.05
	z["Width1"] = 0.05
	z["FaceCamera"] = true
	z["Color"] = ColorSequence["new"](Color3["fromRGB"](70, 220, 245))
	z["Parent"] = s
	local function world(A)
		return Vector3["new"](A["X"], A["Z"], A["Y"]) / 20
	end
	local function direction(A)
		return Vector3["new"](A["X"], A["Z"], A["Y"])
	end
	local A = {
		["tags"] = {},
		["pads"] = {},
		["segments"] = {},
		["markers"] = {},
		["nextTelemetry"] = 0,
		["nextTags"] = 0,
		["nextPrediction"] = 0,
	}
	ak["extras"] = A
	local B = Color3["fromRGB"](70, 220, 245)
	local C = Color3.fromRGB(255, 177, 70)
	local function part(D, E)
		local F = Instance["new"]("Part")
		F["Name"] = D
		F["Anchored"] = true
		F["CanCollide"] = false
		F["CanTouch"] = false
		F["CanQuery"] = false
		F["CastShadow"] = false
		F["Transparency"] = 1
		F["Size"] = Vector3["one"]
		F["Parent"] = E
		return F
	end
	local function label(D, E)
		local F = Instance["new"]("BillboardGui")
		F.Size = UDim2["fromOffset"](110, E or 24)
		F["AlwaysOnTop"] = true
		F["Adornee"] = D
		F["Enabled"] = false
		F["Parent"] = D
		local G = Instance["new"]("TextLabel")
		G["Size"] = UDim2["fromScale"](1, 1)
		G["BackgroundTransparency"] = 0.2
		G["BackgroundColor3"] = Color3["fromRGB"](9, 25, 60)
		G["TextColor3"] = B
		G["Font"] = Enum["Font"]["GothamBold"]
		G.TextSize = 12
		G["Parent"] = F
		return F, G
	end
	local function copy(D, E)
		if type(D) ~= "table" then
			return D
		end
		E = E or {}
		if E[D] then
			return E[D]
		end
		local F = {}
		E[D] = F
		for G, H in pairs(D) do
			F[G] = copy(H, E)
		end
		return F
	end
	local function ready(D)
		return D["isOnGround"]
			or (
				not D["hasDoubleJumped"]
				and not D["hasFlipped"]
				and (not D["hasJumped"] or (D.airTimeSinceJump or 0) < 1.25)
			)
	end
	local function flipStatus(D)
		if D["isOnGround"] then
			return "FLIP READY"
		end
		if not ready(D) then
			return "NO FLIP"
		end
		if not D.hasJumped then
			return "FLIP READY"
		end
		return string["format"]("FLIP %.1fs", math["max"](0, 1.25 - (D["airTimeSinceJump"] or 0)))
	end
	A["flipStatus"] = flipStatus
	local function discoverTags()
		local D = (debug and debug["getupvalues"]) or getupvalues
		if type(D) ~= "function" then
			return
		end
		local E = ag["PlayerScripts"]:FindFirstChild("Client")
		E = E and E:FindFirstChild("Nameplates")
		if not E then
			return
		end
		local F = require(E)
		if type(F["Add"]) ~= "function" then
			return
		end
		for G, H in pairs(D(F["Add"])) do
			if type(H) == "table" then
				for I, J in pairs(H) do
					if
						type(J) == "table"
						and typeof(J["Gui"]) == "Instance"
						and J["Gui"]:IsA("BillboardGui")
						and typeof(J["Name"]) == "Instance"
						and J["Name"]:IsA("TextLabel")
					then
						A["nativeTags"] = H
						return
					end
				end
			end
		end
	end
	local function telemetry(D, E)
		if D < A["nextTelemetry"] then
			return
		end
		A["nextTelemetry"] = D + 0.05
		if D >= A["nextTags"] then
			A.nextTags = D + 1
			discoverTags()
		end
		local F = aq["arena"]
		local G = {}
		if F and ak["ownCar"] then
			for H, I in ipairs(F["cars"]) do
				if I ~= ak.ownCar and I["team"] ~= ak["ownCar"]["team"] then
					local J = I:GetState()
					local K = A["nativeTags"] and A["nativeTags"][I["id"]]
					if K and K["Gui"]["Parent"] and K["Name"]["Parent"] then
						local L = A["tags"][I["id"]]
						if L and L.native ~= K then
							L["text"]:Destroy()
							L = nil
						end
						if not L then
							local M = Instance["new"]("TextLabel")
							M["Name"] = "BLASHEYStatus"
							M["AnchorPoint"] = Vector2.new(0.5, 0)
							M["Position"] = UDim2["fromOffset"](512, 108)
							M["Size"] = UDim2["fromOffset"](520, 20)
							M["BackgroundColor3"] = Color3["fromRGB"](9, 25, 60)
							M["BackgroundTransparency"] = 0.5
							M["FontFace"] = K["Name"]["FontFace"]
							M["TextSize"] = 20
							M["TextColor3"] = K["Name"].TextColor3
							M["TextStrokeTransparency"] = 0.2
							M["ZIndex"] = K["Name"]["ZIndex"] + 1
							M["Parent"] = K["Name"]["Parent"]
							L = { ["native"] = K, ["text"] = M }
							A["tags"][I["id"]] = L
						end
						G[I["id"]] = true
						L["text"]["Visible"] = E and aj["opponents"] and not J["isDemoed"]
						L["text"]["Text"] =
							string["format"]("BOOST %d  |  %s", math["floor"](J["boost"] + 0.5), flipStatus(J))
					end
				end
			end
		end
		for H, I in pairs(A["tags"]) do
			if not G[H] then
				I["text"]:Destroy()
				A["tags"][H] = nil
			end
		end
		local H = 0
		local I = {}
		local J = workspace["CurrentCamera"]
		if F then
			for K, L in ipairs(F["boostPads"]) do
				H = K
				local M = A["pads"][K]
				if not M then
					local N = part("PadStatus", r)
					local O, P = label(N)
					O["Size"] = UDim2.fromOffset(44, 18)
					O["MaxDistance"] = 140
					P["BackgroundTransparency"] = 0.65
					P.TextStrokeTransparency = 0.2
					M = { ["part"] = N, ["gui"] = O, ["text"] = P }
					A["pads"][K] = M
				end
				M["part"]["Position"] = world(L["pos"]) + Vector3["new"](0, 1.2, 0)
				M["gui"]["Enabled"] = false
				M["text"]["Text"] = string["format"]("%.1fs", math["max"](0, L["cooldown"]))
				M["text"].TextColor3 = C
				if E and aj["pads"] and not L["isActive"] and J then
					local N = (M["part"]["Position"] - J["CFrame"]["Position"])["Magnitude"]
					local O, P = J:WorldToViewportPoint(M["part"]["Position"])
					if N < (L["isBig"] and 140 or 55) and P and O["Z"] > 0 then
						I[#I + 1] = { ["entry"] = M, ["distance"] = N, ["screen"] = O }
					end
				end
			end
		end
		for K = #A["pads"], H + 1, -1 do
			A["pads"][K]["part"]:Destroy()
			A["pads"][K] = nil
		end
		table["sort"](I, function(K, L)
			return K["distance"] < L["distance"]
		end)
		local K = {}
		for L, M in ipairs(I) do
			if #K >= 4 then
				break
			end
			local N = false
			for O, P in ipairs(K) do
				if math["abs"](M["screen"]["X"] - P["X"]) < 54 and math["abs"](M["screen"]["Y"] - P["Y"]) < 24 then
					N = true
					break
				end
			end
			if not N then
				M["entry"]["gui"]["Enabled"] = true
				K[#K + 1] = M.screen
			end
		end
	end
	local function hidePrediction()
		c["hide"](A.segments)
	end
	local function drawPrediction(D)
		if D < (A["nextDraw"] or 0) then
			return
		end
		A["nextDraw"] = D + 1 / 30
		local E = A["path"]
		if not E or D - E["started"] > 0.5 then
			hidePrediction()
			return
		end
		local F = D - E["started"]
		local G = A["display"] or {}
		A["display"] = G
		table["clear"](G)
		G[1] = ak["ballState"]["pos"]
		for H = 2, #E["points"] do
			if E["points"][H]["time"] >= F then
				G[#G + 1] = E["points"][H]["pos"]
			end
		end
		c["draw"](A.segments, r, G, world, aj["predOpacity"], E["scored"], 0.05)
	end
	local function prediction(D, E)
		if not E or not aj["prediction"] or not ak["ballState"] then
			A["job"] = nil
			A["path"] = nil
			hidePrediction()
			return
		end
		local F = aq["arena"]
		if not F or F["gameMode"] ~= "FOOTBALL" then
			hidePrediction()
			return
		end
		if D >= (A["nextMutators"] or 0) or A["sourceArena"] ~= F then
			A["nextMutators"] = D + 1
			local G = ad:JSONEncode(F["mutators"])
			if A["sourceArena"] ~= F or G ~= A["mutatorSignature"] then
				local H = require(af["Shared"]["Sim"]["Arena"])
				A["sim"] = H["New"]({ ["tickRate"] = 120, ["mutators"] = copy(F["mutators"]) })
				A["sourceArena"] = F
				A.mutatorSignature = G
				A["job"] = nil
				A["path"] = nil
			end
		end
		local G = ak["ballState"]
		local H = A["job"] or A["path"]
		if H then
			local I = D - H["started"]
			local J = math["clamp"](math["floor"](I / 0.05) + 1, 1, #H["points"])
			local K = H["points"][J]
			if I > 0.5 or (K["pos"] - G["pos"])["Magnitude"] > 160 or (K["vel"] - G["vel"])["Magnitude"] > 450 then
				A["job"] = nil
				A["path"] = nil
				A["nextPrediction"] = 0
				hidePrediction()
			end
		end
		if not A["job"] and D >= A.nextPrediction then
			local I = A["sim"]
			I["ball"]:SetState(copy(G))
			I.tickCount = 0
			I["freezeGroundedBallFrom"] = nil
			A["job"] = {
				["started"] = D,
				["tick"] = 0,
				["points"] = { { ["time"] = 0, ["pos"] = G["pos"], ["vel"] = G["vel"] } },
				["previous"] = G["vel"],
				["bounce"] = false,
			}
		end
		local I = A["job"]
		if I then
			local J = os["clock"]()
			local K = 0
			repeat
				A["sim"]:Step(1)
				I["tick"] = I["tick"] + 1
				K = K + 1
				local L = A["sim"]["ball"]:GetState()
				if (L["vel"] - I["previous"])["Magnitude"] > 45 then
					I["bounce"] = true
				end
				I["previous"] = L["vel"]
				if I["tick"] % 6 == 0 then
					I["points"][#I["points"] + 1] =
						{ ["time"] = I["tick"] / 120, ["pos"] = L["pos"], ["vel"] = L.vel, ["bounce"] = I["bounce"] }
					I["bounce"] = false
				end
				local M = A["sim"]:IsBallScored()
				if I["tick"] >= 360 or M then
					I["scored"] = M == true
					if I["points"][#I.points]["time"] < I["tick"] / 120 then
						I["points"][#I["points"] + 1] =
							{ ["time"] = I["tick"] / 120, ["pos"] = L["pos"], ["vel"] = L["vel"] }
					end
					A["path"] = I
					A["job"] = nil
					A["nextPrediction"] = D + 0.08
					break
				end
			until K >= 36 or os["clock"]() - J >= 0.0005
			A["predictionMs"] = (os["clock"]() - J) * 1000
			A["maxPredictionMs"] = math["max"](A["maxPredictionMs"] or 0, A["predictionMs"])
		end
		drawPrediction(D)
	end
	function A.update(D)
		local E = not aj["hidden"] and ak["lastSample"] and D - ak["lastSample"] < 0.25
		local F, G = pcall(telemetry, D, E)
		if not F then
			A["telemetryError"] = tostring(G)
		end
		F, G = pcall(prediction, D, E)
		if not F then
			A.predictionError = tostring(G)
			A["job"] = nil
			A["path"] = nil
			hidePrediction()
			A["nextPrediction"] = D + 2
		end
	end
	function A.hide()
		hidePrediction()
		for D, E in pairs(A["tags"]) do
			E["text"]["Visible"] = false
		end
		for D, E in ipairs(A["pads"]) do
			E["gui"]["Enabled"] = false
		end
	end
	function A.destroy()
		for D, E in pairs(A["tags"]) do
			pcall(function()
				E["text"]:Destroy()
			end)
		end
		A["tags"] = {}
		A["job"] = nil
		A["path"] = nil
		A["sim"] = nil
		A["nativeTags"] = nil
	end
	local function visuals()
		local D, E, F = ak["ownState"], ak["ownCar"], ak.ballState
		local G = not aj["hidden"] and D ~= nil and ak["lastSample"] and os.clock() - ak["lastSample"] < 0.25
		t["Visible"] = G and aj["hitbox"]
		u["Enabled"] = G and aj["flip"]
		z["Enabled"] = G and aj["ballLine"]
		if not G then
			return
		end
		local H = D["pos"]
		local I = E["config"]
		if I and I["hitboxPosOffset"] then
			local J = I["hitboxPosOffset"]
			H = H + D["rot"]["forward"] * J["X"] + D["rot"]["right"] * J["Y"] + D.rot["up"] * J["Z"]
		end
		local J = I and I["hitboxSize"]
		s["Size"] = J and Vector3["new"](J["Y"], J["Z"], J["X"]) / 20 or Vector3["new"](4.2, 1.8, 5.9)
		local K = world(H)
		s.CFrame = CFrame["lookAt"](K, K + direction(D["rot"]["forward"]), direction(D["rot"]["up"]))
		v.Text = A["flipStatus"](D)
		x["Position"] = world(F["pos"])
	end
	local D = {}
	local function hide(E)
		aj["hidden"] = E == true
		for F, G in pairs(D) do
			pcall(function()
				F["Enabled"] = not aj["hidden"] and G
			end)
		end
		visuals()
		A.hide()
		scheduleSave()
	end
	local E = {}
	local function initializeUI()
		local F, G = pcall(function()
			local F = game:HttpGet("https://sirius.menu/gen2")
			if ak.closed or ah["_BLASHEY_BLOXX_RUNTIME"] ~= ak then
				return
			end
			local G = loadstring(F)()
			local H = G:CreateWindow({
				["name"] = "BLASHEY",
				["subtitle"] = "https://blashey.xyz/",
				["sidebarLayout"] = true,
				["theme"] = "cobalt",
				["profile"] = "BLASHEY",
				["showName"] = "BLASHEY",
				["configuration"] = { ["autoSave"] = false, ["autoLoad"] = false },
			})
			if ak.closed or ah["_BLASHEY_BLOXX_RUNTIME"] ~= ak then
				unloadWindow(H)
				return
			end
			ak["window"] = H
			if typeof(H["screenGui"]) == "Instance" then
				H["screenGui"]:SetAttribute("BLASHEYProduct", "bloxx-league")
				D[H.screenGui] = true
			end
			local I = H:CreateTab({ ["name"] = "Automation" })
			E["toggle"] = I:CreateToggle({
				["name"] = "Enable Bot (F6)",
				["value"] = aj["enabled"],
				["callback"] = function(J)
					if ak["uiReady"] then
						ak["setEnabled"](J)
					end
				end,
			})
			ak["botToggle"] = E.toggle
			I:CreateDropdown({
				["name"] = "After Goals",
				["options"] = { "Return to own half", "Stop", "Horsedash" },
				["currentOption"] = { aj["afterGoal"] },
				["multipleOptions"] = false,
				["callback"] = function(J)
					local K = type(J) == "table" and J[1] or J
					if K == "Stop" or K == "Return to own half" or K == "Horsedash" then
						aj["afterGoal"] = K
						at:reset()
						scheduleSave()
					end
				end,
			})
			I:CreateToggle({
				["name"] = "Anti-AFK",
				["value"] = aj.antiAfk,
				["callback"] = function(J)
					aj["antiAfk"] = J == true
					at["lastInput"] = os["clock"]()
					at:reset()
					scheduleSave()
				end,
			})
			I:CreateToggle({
				["name"] = "Smart Ballcam",
				["value"] = aj["smartBallcam"],
				["description"] = "Runs only while the bot is playing.",
				["callback"] = function(J)
					aj["smartBallcam"] = J == true
					scheduleSave()
				end,
			})
			I:CreateToggle({
				["name"] = "Car Cam for Boost",
				["value"] = aj["smartBoostCam"],
				["description"] = "Requires Smart Ballcam.",
				["callback"] = function(J)
					aj["smartBoostCam"] = J == true
					scheduleSave()
				end,
			})
			I:CreateToggle({
				["name"] = "Kickoff Camera Fidget",
				["value"] = aj.kickoffCameraFidget,
				["description"] = "Brief kickoff switches when the local car and ball are stationary. Requires Smart Ballcam.",
				["callback"] = function(J)
					aj["kickoffCameraFidget"] = J == true
					scheduleSave()
				end,
			})
			I:CreateToggle({
				["name"] = "Horsedash",
				["value"] = aj["horsedashEnabled"],
				["callback"] = function(J)
					aj["horsedashEnabled"] = J == true
					at:reset()
					scheduleSave()
				end,
			})
			I:CreateDropdown({
				["name"] = "Horsedash Key",
				["options"] = { "H", "G", "J", "K", "L", "V", "B", "N" },
				["currentOption"] = { aj["horsedashKey"] },
				["multipleOptions"] = false,
				["callback"] = function(J)
					local K = type(J) == "table" and J[1] or J
					if table["find"]({ "H", "G", "J", "K", "L", "V", "B", "N" }, K) then
						aj["horsedashKey"] = K
						at:reset()
						scheduleSave()
					end
				end,
			})
			b["mount"](I, function(J)
				ak["setBot"](J, true)
				aj["bot"] = J
				ak.controls = nil
				scheduleSave()
			end, function()
				return aj["enabled"] == true
			end, function(J)
				ak["setEnabled"](J, true)
			end, function(J, K)
				toast(J, K)
			end)
			E["status"] = I:CreateText({ ["text"] = "Bloxx League - connecting" })
			I:CreateText({ ["text"] = "Insert hides all visuals." })
			h["mount"](I)
			local J = H:CreateTab({ ["name"] = "Visuals" })
			for K, L in ipairs({
				{ "hitbox", "Car Hitbox" },
				{ "ballLine", "Ball Snapline" },
				{ "flip", "Flip Status" },
				{ "prediction", "Ball Prediction" },
				{ "pads", "Nearby Boost Respawn Timers" },
				{ "opponents", "Opponent Boost & Flip (Nametags)" },
			}) do
				local M = L[1]
				J:CreateToggle({
					["name"] = L[2],
					["value"] = aj[M],
					["callback"] = function(N)
						if ak["uiReady"] then
							ak.setVisual(M, N)
						end
					end,
				})
			end
			J:CreateSlider({
				["name"] = "Prediction Opacity (%)",
				["range"] = { 0, 100 },
				["increment"] = 5,
				["currentOption"] = aj["predOpacity"],
				["callback"] = function(K)
					if ak["uiReady"] then
						aj["predOpacity"] = K
						scheduleSave()
					end
				end,
			})
			local K = H:CreateTab({ ["name"] = "Settings" })
			K:CreateText({ ["text"] = "Bloxx League" })
			K:CreateText({ ["text"] = "Settings save separately from Turbo Soccer." })
			K:CreateText({ ["text"] = "https://blashey.xyz/" })
			K:CreateToggle({
				["name"] = "Hide All (Insert)",
				["value"] = aj["hidden"],
				["callback"] = function(L)
					if ak["uiReady"] then
						hide(L)
					end
				end,
			})
			local L = K:CreateButton({
				["name"] = "Unload",
				["callback"] = function()
					ak["cleanup"]()
				end,
			})
			ak["unloadButton"] = L
			hide(aj["hidden"])
			toast("BLASHEY ready", "F1-F3: your assigned bots  |  F6: toggle control")
			ak["uiReady"] = true
		end)
		if not F then
			ak["uiError"] = tostring(G)
		end
	end
	function ak.handleInput(F, G)
		if ae:GetFocusedTextBox() then
			return
		end
		if F["KeyCode"] == Enum["KeyCode"]["Insert"] then
			hide(not aj["hidden"])
			return
		end
		if G then
			return
		end
		if F["KeyCode"] == Enum["KeyCode"]["F6"] then
			ak.setEnabled(not aj["enabled"])
			if E["toggle"] then
				pcall(function()
					E["toggle"]:Set(aj.enabled)
				end)
			end
		elseif F["KeyCode"] == Enum["KeyCode"]["F1"] then
			b["quick"](1)
		elseif F["KeyCode"] == Enum["KeyCode"]["F2"] then
			b["quick"](2)
		elseif F["KeyCode"] == Enum.KeyCode["F3"] then
			b["quick"](3)
		end
	end
	ak["connections"][#ak["connections"] + 1] = ae["InputBegan"]:Connect(ak["handleInput"])
	local F = 0
	local G = f["new"]()
	ak["smartCamera"] = G
	local H = { ["nextAt"] = 0 }
	function H.update(I)
		if not aj["smartBallcam"] or not aj["enabled"] then
			G:suspend(aj["smartBallcam"] and "Waiting for bot" or "Off")
			return
		end
		if I < H["nextAt"] then
			return
		end
		H["nextAt"] = I + 0.05
		if not H["module"] and I >= (H.retryAt or 0) then
			H["retryAt"] = I + 5
			local J = aa["client"] and aa["client"]:FindFirstChild("Camera")
			if J then
				local K, L = pcall(require, J)
				if K and type(L) == "table" and type(L["FollowBall"]) == "boolean" then
					H["module"] = L
				end
			end
		end
		local J = H["module"]
		if not J then
			G["status"] = "Camera unavailable"
			return
		end
		if J.LookStick and J["LookStick"]["Magnitude"] > 0.2 then
			G:manual(I)
		end
		local K = aq["prediction"]
		local L = aq["arena"]
		local M = K and K:LocalCar()
		local N = M ~= nil
			and L ~= nil
			and not h["teleporting"]
			and not (i and (i["menu"]["IsOpen"] or i["ending"]["IsOpen"]))
			and not game:GetService("GuiService")["MenuIsOpen"]
			and not ae:GetFocusedTextBox()
			and at["focused"]
		local O = N and M:GetState()
		local P = N and L["ball"]:GetState()
		N = N and not O["isDemoed"] and not L:IsBallScored()
		local Q = {}
		local R = false
		if N then
			R = P["pos"]["X"] * P["pos"]["X"] + P["pos"]["Y"] * P["pos"]["Y"] < 60 * 60
				and P["vel"]["Magnitude"] < 1
				and O["vel"]["Magnitude"] < 60
				and O.pos["Z"] < 100
			for S, T in ipairs(L["cars"]) do
				if T ~= M and T["team"] ~= M.team then
					local U = T:GetState()
					if not U["isDemoed"] then
						Q[#Q + 1] = U["pos"]
					end
				end
			end
		end
		local S = {}
		if N and aj["smartBoostCam"] then
			for T, U in ipairs(L["boostPads"]) do
				S[#S + 1] = {
					["key"] = T,
					["pos"] = U["pos"],
					["active"] = U["isActive"] == true,
					["big"] = U["isBig"] == true,
				}
			end
		end
		G:update(
			J,
			"FollowBall",
			{
				["enabled"] = aj["smartBallcam"],
				["botEnabled"] = aj["enabled"],
				["valid"] = N,
				["now"] = I,
				["phase"] = R and "countdown" or "play",
				["fidget"] = aj.kickoffCameraFidget,
				["pos"] = N and O["pos"],
				["ball"] = N and P["pos"],
				["forward"] = N and O["rot"]["forward"],
				["right"] = N and O["rot"]["right"],
				["up"] = N and O["rot"]["up"],
				["velocity"] = N and O["vel"],
				["ballVelocity"] = N and P["vel"],
				["ground"] = N and O["isOnGround"],
				["opponents"] = Q,
				["boost"] = N and O["boost"],
				["pads"] = S,
				["boostCamera"] = aj.smartBoostCam,
				["team"] = N and M["team"],
			}
		)
	end
	ak["connections"][#ak["connections"] + 1] = ac["Heartbeat"]:Connect(function()
		if ak["closed"] then
			return
		end
		local I = os["clock"]()
		connect()
		local J, K = pcall(function()
			aq["discover"](I)
			if I - (ak["lastSample"] or 0) > 0.05 then
				sampleAndSend()
			end
			visuals()
			A["update"](I)
			h["update"](I)
			H["update"](I)
		end)
		if not J then
			fail(K)
		end
		if I - F > 1 then
			F = I
			if E["status"] then
				pcall(function()
					E.status:Set(ak["status"])
				end)
			end
			if h["label"] then
				pcall(function()
					h["label"]:Set("Auto Queue: " .. h["status"])
				end)
			end
		end
	end)
	ak["connections"][#ak["connections"] + 1] = ag["OnTeleport"]:Connect(function(I)
		save()
		if I == Enum["TeleportState"]["Started"] or I == Enum["TeleportState"].InProgress then
			h["teleporting"] = true
		elseif I == Enum.TeleportState["Failed"] then
			h["teleporting"] = false
			h.matchFound = false
		end
	end)
	function ak.cleanup()
		if ak["cleaned"] then
			return
		end
		ak["cleaned"] = true
		at:reset()
		b["close"]()
		save()
		ak["closed"] = true
		aj.enabled = false
		ak["controls"] = nil
		pcall(h["cleanup"])
		pcall(function()
			G:restoreAll()
		end)
		if al["Read"] == p then
			al["Read"] = an
		end
		if am["Step"] == q then
			am["Step"] = ao
		end
		for I, J in ipairs(ak["connections"]) do
			pcall(function()
				J:Disconnect()
			end)
		end
		if ak["ws"] then
			pcall(function()
				ak["ws"]:Close()
			end)
		end
		unloadWindow(ak["window"])
		for I in pairs(D) do
			pcall(function()
				I:Destroy()
			end)
		end
		pcall(A["destroy"])
		pcall(function()
			r:Destroy()
		end)
		if _G["BloxLeagueState"] == ak then
			_G["BloxLeagueBotCleanup"] = nil
			_G["BloxLeagueState"] = nil
		end
		if ah._BLASHEY_BLOXX_RUNTIME == ak then
			ah["_BLASHEY_BLOXX_RUNTIME"] = nil
		end
	end
	_G["BloxLeagueBotCleanup"] = ak["cleanup"]
	task["spawn"](initializeUI)
	return { ["success"] = true }
end
local aa = _G
if type(getgenv) == "function" then
	local ab, ac = pcall(getgenv)
	if ab and type(ac) == "table" then
		aa = ac
	end
end
local ab = aa["_BLASHEY_STARTUP"]
if ab then
	ab["cancelled"] = true
end
local ac = { ["status"] = "Waiting for game", ["cancelled"] = false }
aa["_BLASHEY_STARTUP"] = ac
local ad = os["clock"]() + 120
local ae = game:GetService("Players")
local af = game:GetService("ReplicatedStorage")
local ag = nil
local ah = 0
local ai = false
local function child(aj, ak)
	return aj and aj:FindFirstChild(ak)
end
local function stopProbe()
	if ag and ag["thread"] and not ag["done"] and type(task["cancel"]) == "function" then
		pcall(task["cancel"], ag.thread)
	end
	ag = nil
end
local function inspect()
	if not game:IsLoaded() then
		return nil
	end
	local aj = ae["LocalPlayer"]
	local ak = child(aj, "PlayerScripts")
	if not ak or not child(aj, "PlayerGui") then
		return nil
	end
	if game["GameId"] == 10769066324 or game["PlaceId"] == 110443603443743 then
		local al = child(ak, "Client")
		local am = child(al, "Input")
		local an = child(child(child(af, "Shared"), "Net"), "Prediction")
		if not am or not an or not am:IsA("ModuleScript") or not an:IsA("ModuleScript") then
			return "bloxx"
		end
		return "bloxx", { ["player"] = aj, ["client"] = al, ["inputModule"] = am, ["predictionModule"] = an }
	end
	local al = child(ak, "Client")
	if child(al, "MatchSession") then
		return "turbo", { ["player"] = aj }
	end
	for am, an in ipairs(ak:GetChildren()) do
		if child(child(an, "Client"), "MatchSession") and child(child(an, "Shared"), "Sim") then
			return "turbo", { ["player"] = aj }
		end
	end
	return nil
end
while os["clock"]() < ad do
	if ac["cancelled"] or aa["_BLASHEY_STARTUP"] ~= ac then
		stopProbe()
		return { ["success"] = false, ["cancelled"] = true }
	end
	local aj, ak = inspect()
	if ak then
		if aj == "bloxx" then
			if ag and (ag["inputModule"] ~= ak["inputModule"] or ag.predictionModule ~= ak["predictionModule"]) then
				stopProbe()
			end
			if not ag and os["clock"]() >= ah then
				local al = ak
				ag = al
				al["thread"] = task["spawn"](function()
					al["ok"] = pcall(function()
						al["input"] = require(al.inputModule)
						al["prediction"] = require(al["predictionModule"])
						assert(
							type(al["input"]) == "table"
								and type(al["input"]["Read"]) == "function"
								and type(al.prediction) == "table"
								and type(al["prediction"]["Step"]) == "function"
						)
					end)
					al.done = true
				end)
			end
			if ag and ag["done"] then
				if ag["ok"] then
					ak = ag
				else
					stopProbe()
					ah = os["clock"]() + 2
					ak = nil
				end
			else
				ak = nil
			end
		end
		if ak then
			ac["status"] = "Starting"
			local al, am = pcall(aj == "bloxx" and bloxxClient or turboClient, ak)
			ac["status"] = al and "Ready" or "Failed"
			if aa["_BLASHEY_STARTUP"] == ac then
				aa["_BLASHEY_STARTUP"] = nil
			end
			if al then
				return am
			end
			warn("[BLASHEY] Client could not start: " .. tostring(am))
			return { ["success"] = false }
		end
	else
		stopProbe()
	end
	if not ai then
		ai = true
		warn("[BLASHEY] Waiting for the game client to load (up to 120 seconds)...")
	end
	task["wait"](0.5)
end
stopProbe()
ac["status"] = "Timed out"
if aa._BLASHEY_STARTUP == ac then
	aa["_BLASHEY_STARTUP"] = nil
end
warn("[BLASHEY] Game client did not become ready within 120 seconds. Join a supported game and run the loader again.")
return { ["success"] = false, ["timeout"] = true }

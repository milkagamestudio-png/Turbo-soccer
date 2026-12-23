-- Milka: Turbo Soccer
-- Basé sur Nightline Research: Turbo Soccer / Nightline UI (Night Studios, etherealhub.cc), CC BY-NC-SA 4.0.
-- flyguy (adventure-gpt, MIT), Nexto/Necto (Rolv-Arild, CC BY-NC-SA 4.0), Wolvot (memik.0), Ripple (Rolv-Arild; Luau port from Catware). Usage non commercial.

local MILKA_LIB_URL = "https://raw.githubusercontent.com/milkagamestudio-png/Turbo-soccer/refs/heads/main/Milka_Library.lua"

local MODULES = {}
MODULES['nexto'] = function(...)

local Nexto = {}

local LAYOUT = {
	{"qp0w", 4096}, {"qp0b", 128}, {"qp2w", 16384}, {"qp2b", 128},
	{"kv0w", 3072}, {"kv0b", 128}, {"kv2w", 16384}, {"kv2b", 128},
}
for blk = 0, 1 do
	for _, n in {
		{"norm1.weight", 128}, {"norm1.bias", 128}, {"norm2.weight", 128}, {"norm2.bias", 128},
		{"attention.in_proj_weight", 49152}, {"attention.in_proj_bias", 384},
		{"attention.out_proj.weight", 16384}, {"attention.out_proj.bias", 128},
		{"norm3.weight", 128}, {"norm3.bias", 128},
		{"linear1.weight", 65536}, {"linear1.bias", 512}, {"linear2.weight", 65536}, {"linear2.bias", 128},
	} do table.insert(LAYOUT, {"b" .. blk .. "." .. n[1], n[2]}) end
end
table.insert(LAYOUT, {"headw", 11520})
table.insert(LAYOUT, {"headb", 90})
table.insert(LAYOUT, {"lut", 720})

local function b64decode(s)
	local map = {}
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do map[string.byte(chars, i)] = i - 1 end
	s = s:gsub("[^%w%+/=]", "")
	local n = #s
	local out = buffer.create(n // 4 * 3)
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(s, i, i + 3)
		local x = map[a] * 262144 + map[b] * 4096 + (map[c] or 0) * 64 + (map[d] or 0)
		buffer.writeu8(out, o, x // 65536) o += 1
		if c ~= 61 then buffer.writeu8(out, o, (x // 256) % 256) o += 1 end
		if d ~= 61 then buffer.writeu8(out, o, x % 256) o += 1 end
	end
	return out, o
end

function Nexto.load(b64)
	local dec = (crypt and crypt.base64decode) or base64_decode
	local buf
	if dec then
		local ok, bytes = pcall(dec, b64)
		if ok and type(bytes) == "string" then buf = buffer.fromstring(bytes) end
	end
	if not buf then buf = b64decode(b64) end
	local W, off = {}, 0
	for _, e in LAYOUT do
		local t = table.create(e[2])
		for i = 1, e[2] do t[i] = buffer.readf32(buf, off) off += 4 end
		W[e[1]] = t
	end
	assert(off == buffer.len(buf), "weights file has the wrong size")
	Nexto.W = W

	local lut = {}
	for a = 1, 90 do
		local r = {}
		for k = 1, 8 do r[k] = W.lut[(a - 1) * 8 + k] end
		lut[a] = r
	end
	Nexto.Actions = lut
	return Nexto
end

local function linear(W, b, x, nin, nout, out, relu)
	for o = 1, nout do
		local s = b[o]
		local base = (o - 1) * nin
		for i = 1, nin, 4 do
			local k = base + i
			s += W[k] * x[i] + W[k + 1] * x[i + 1] + W[k + 2] * x[i + 2] + W[k + 3] * x[i + 3]
		end
		if relu and s < 0 then s = 0 end
		out[o] = s
	end
	return out
end

local function linearAt(W, b, row0, x, nin, nout, out)
	for o = 1, nout do
		local r = row0 + o - 1
		local s = b[r + 1]
		local base = r * nin
		for i = 1, nin, 4 do
			local k = base + i
			s += W[k] * x[i] + W[k + 1] * x[i + 1] + W[k + 2] * x[i + 2] + W[k + 3] * x[i + 3]
		end
		out[o] = s
	end
	return out
end

local nz = table.create(24, 0)
local function linearSparse(W, b, x, nin, nout, out, relu)
	local cnt = 0
	for i = 1, nin do if x[i] ~= 0 then cnt += 1 nz[cnt] = i end end
	for o = 1, nout do
		local s = b[o]
		local base = (o - 1) * nin
		for k = 1, cnt do local i = nz[k] s += W[base + i] * x[i] end
		if relu and s < 0 then s = 0 end
		out[o] = s
	end
	return out
end
local function layerNorm(x, w, b, n, out)
	local mu = 0
	for i = 1, n do mu += x[i] end
	mu /= n
	local var = 0
	for i = 1, n do local d = x[i] - mu var += d * d end
	local inv = 1 / math.sqrt(var / n + 1e-5)
	for i = 1, n do out[i] = (x[i] - mu) * inv * w[i] + b[i] end
	return out
end

local u, ebar, sc = table.create(128, 0), table.create(128, 0), {}
local SCALE = 1 / math.sqrt(32)
local function attend(Q, inW, inB, Es, N, out, attn)
	for h = 0, 3 do
		local h0 = h * 32
		for i = 1, 128 do u[i] = 0 end
		for d = 1, 32 do
			local qd = Q[h0 + d] * SCALE
			local base = (128 + h0 + d - 1) * 128
			for i = 1, 128, 4 do
				local k = base + i
				u[i] += qd * inW[k] u[i + 1] += qd * inW[k + 1] u[i + 2] += qd * inW[k + 2] u[i + 3] += qd * inW[k + 3]
			end
		end
		local mx = -math.huge
		for j = 1, N do
			local e, s = Es[j], 0
			for i = 1, 128, 4 do s += u[i] * e[i] + u[i + 1] * e[i + 1] + u[i + 2] * e[i + 2] + u[i + 3] * e[i + 3] end
			sc[j] = s
			if s > mx then mx = s end
		end
		local sum = 0
		for j = 1, N do local x = math.exp(sc[j] - mx) sc[j] = x sum += x end
		for i = 1, 128 do ebar[i] = 0 end
		for j = 1, N do
			local w, e = sc[j] / sum, Es[j]
			if attn then attn[j] += w / 4 end
			for i = 1, 128, 4 do
				ebar[i] += w * e[i] ebar[i + 1] += w * e[i + 1] ebar[i + 2] += w * e[i + 2] ebar[i + 3] += w * e[i + 3]
			end
		end
		for d = 1, 32 do
			local r = 256 + h0 + d - 1
			local base, s = r * 128, inB[r + 1]
			for i = 1, 128, 4 do
				local k = base + i
				s += inW[k] * ebar[i] + inW[k + 1] * ebar[i + 1] + inW[k + 2] * ebar[i + 2] + inW[k + 3] * ebar[i + 3]
			end
			out[h0 + d] = s
		end
	end
end

local t1, t2 = table.create(512, 0), table.create(128, 0)
local E, EN = {}, {}
local function rows(list, n) for j = #list + 1, n do list[j] = table.create(128, 0) end return list end

function Nexto.forward(q, kv, pause)
	local W = Nexto.W
	local N = #kv
	local x = linear(W.qp2w, W.qp2b, linear(W.qp0w, W.qp0b, q, 32, 128, table.create(128, 0), true), 128, 128, table.create(128, 0), true)
	rows(E, N) rows(EN, N)
	for j = 1, N do
		linear(W.kv2w, W.kv2b, linearSparse(W.kv0w, W.kv0b, kv[j], 24, 128, t2, true), 128, 128, E[j], true)
		if pause and j % 4 == 0 then pause() end
	end
	local attn = table.create(N, 0)
	local qn, Q, out = table.create(128, 0), table.create(128, 0), table.create(128, 0)
	for blk = 0, 1 do
		local p = "b" .. blk .. "."
		local inW, inB = W[p .. "attention.in_proj_weight"], W[p .. "attention.in_proj_bias"]
		layerNorm(x, W[p .. "norm1.weight"], W[p .. "norm1.bias"], 128, qn)
		linearAt(inW, inB, 0, qn, 128, 128, Q)
		local n2w, n2b = W[p .. "norm2.weight"], W[p .. "norm2.bias"]
		for j = 1, N do layerNorm(E[j], n2w, n2b, 128, EN[j]) end
		attend(Q, inW, inB, EN, N, out, blk == 1 and attn or nil)
		linear(W[p .. "attention.out_proj.weight"], W[p .. "attention.out_proj.bias"], out, 128, 128, t2, false)
		for i = 1, 128 do x[i] += t2[i] end
		layerNorm(x, W[p .. "norm3.weight"], W[p .. "norm3.bias"], 128, qn)
		if pause then pause() end
		linear(W[p .. "linear1.weight"], W[p .. "linear1.bias"], qn, 128, 512, t1, true)
		linear(W[p .. "linear2.weight"], W[p .. "linear2.bias"], t1, 512, 128, t2, false)
		for i = 1, 128 do x[i] += t2[i] end
	end
	for i = 1, 128 do if x[i] < 0 then x[i] = 0 end end
	local logits = linear(W.headw, W.headb, x, 128, 90, table.create(90, 0), false)
	return logits, attn
end

function Nexto.pick(logits, beta)
	beta = beta or 1
	if beta >= 1 then
		local best, bi = -math.huge, 1
		for i = 1, #logits do if logits[i] > best then best, bi = logits[i], i end end
		return bi
	end
	local k = beta <= 0 and 0 or math.log((beta + 1) / (1 - beta)) / math.log(3)
	local mx = -math.huge
	for i = 1, #logits do if logits[i] * k > mx then mx = logits[i] * k end end
	local sum, ps = 0, {}
	for i = 1, #logits do ps[i] = math.exp(logits[i] * k - mx) sum += ps[i] end
	local r = math.random() * sum
	for i = 1, #logits do r -= ps[i] if r <= 0 then return i end end
	return #logits
end
Nexto.linear, Nexto.linearAt, Nexto.layerNorm, Nexto.linearSparse, Nexto.attend = linear, linearAt, layerNorm, linearSparse, attend

local POS, VEL, FW, UP, ANG = 6, 9, 12, 15, 18
local VECS = {POS, VEL, FW, UP, ANG}
local function put(r, i, v) r[i], r[i + 1], r[i + 2] = v.X, v.Y, v.Z end
local function hasFlip(car)
	if car.isOnGround then return 1 end
	if car.hasDoubleJumped or car.hasFlipped then return 0 end
	return (car.airTimeSinceJump or 0) < 1.25 and 1 or 0
end
Nexto.put, Nexto.hasFlip, Nexto.VECS = put, hasFlip, VECS

local function finish(r, invert)
	if invert then for _, i in VECS do r[i], r[i + 1] = -r[i], -r[i + 1] end end
	for i = 6, 11 do r[i] /= 2300 end
	for i = 18, 20 do r[i] /= 5.5 end
	return r
end

function Nexto.observe(w, prev, invert)
	local car, body = w.car, w.car.body
	local me = table.create(24, 0)
	me[1], me[2] = 1, 1
	put(me, POS, body.pos) put(me, VEL, body.vel) put(me, FW, body.fwd) put(me, UP, body.up) put(me, ANG, body.angVel)
	me[21] = (car.boost or 0) / 100
	me[22] = car.isDemoed and 1 or 0
	me[23] = car.isOnGround and 1 or 0
	me[24] = hasFlip(car)
	finish(me, invert)
	local kv, names = {me}, {"you"}
	local ball = table.create(24, 0)
	ball[4] = 1
	put(ball, POS, w.ball.body.pos) put(ball, VEL, w.ball.body.vel) put(ball, ANG, w.ball.body.angVel)
	table.insert(kv, finish(ball, invert)) table.insert(names, "ball")
	for i, p in w.pads.pads do
		local r = table.create(24, 0)
		r[5] = 1
		put(r, POS, p.pos)
		r[21] = p.isBig and 1 or 0.12
		r[22] = p.isActive and 1 or 0
		table.insert(kv, finish(r, invert)) table.insert(names, (p.isBig and "big boost " or "small boost ") .. i)
	end

	for _, grp in {{w.teammates, 2, "teammate"}, {w.opponents, 3, "opponent"}} do
		for _, oc in grp[1] or {} do
			local ob, r = oc.body, table.create(24, 0)
			r[grp[2]] = 1
			put(r, POS, ob.pos) put(r, VEL, ob.vel) put(r, FW, ob.fwd) put(r, UP, ob.up) put(r, ANG, ob.angVel)
			r[21] = (oc.boost or 0) / 100
			r[22] = oc.isDemoed and 1 or 0
			r[23] = oc.isOnGround and 1 or 0
			r[24] = hasFlip(oc)
			table.insert(kv, finish(r, invert)) table.insert(names, grp[3])
		end
	end
	local q = table.create(32, 0)
	for i = 1, 24 do q[i] = me[i] end
	for i = 1, 8 do q[24 + i] = prev[i] end

	local qx, qy, qz = q[POS], q[POS + 1], q[POS + 2]
	local th = math.atan2(q[FW], q[FW + 1])
	local ct, st = math.cos(th), math.sin(th)
	for _, r in kv do
		r[POS] -= qx r[POS + 1] -= qy r[POS + 2] -= qz
		for _, i in VECS do
			local x, y = r[i], r[i + 1]
			r[i], r[i + 1] = ct * x - st * y, st * x + ct * y
		end
	end
	return q, kv, names
end

function Nexto.decide(w, prev, invert, beta, pause)
	local q, kv, names = Nexto.observe(w, prev, invert)
	local logits, attn = Nexto.forward(q, kv, pause)
	local idx = Nexto.pick(logits, beta)
	local mx, sum = -math.huge, 0
	for i = 1, 90 do if logits[i] > mx then mx = logits[i] end end
	for i = 1, 90 do sum += math.exp(logits[i] - mx) end
	return {action = Nexto.Actions[idx], index = idx, confidence = math.exp(logits[idx] - mx) / sum,
		attn = attn, names = names, logits = logits, entities = #kv}
end
Nexto.Name = "Nexto"

return Nexto

end
MODULES['necto'] = function(...)

return function(Nexto)
	local Necto = {Name = "Necto"}
	local linear, linearAt = Nexto.linear, Nexto.linearAt
	local put, hasFlip, VECS = Nexto.put, Nexto.hasFlip, Nexto.VECS
	local SIZES = {4096, 128, 16384, 128, 3072, 128, 16384, 128, 49152, 384, 16384, 128, 32768, 256, 32768, 128, 1536, 12}
	local KEYS = {"qp0w", "qp0b", "qp2w", "qp2b", "kv0w", "kv0b", "kv2w", "kv2b", "inW", "inB", "outW", "outB",
		"l1w", "l1b", "l2w", "l2b", "headw", "headb"}

	function Necto.load(b64)
		local dec = (crypt and crypt.base64decode) or base64_decode
		local buf = buffer.fromstring(dec(b64))
		local W, off = {}, 0
		for k, n in SIZES do
			local t = table.create(n)
			for i = 1, n do t[i] = buffer.readf32(buf, off) off += 4 end
			W[KEYS[k]] = t
		end
		assert(off == buffer.len(buf), "Necto weights have the wrong size")
		Necto.W = W
		return Necto
	end

	local linearSparse, attend = Nexto.linearSparse, Nexto.attend
	local t1, t2 = table.create(256, 0), table.create(128, 0)
	local E = {}
	function Necto.forward(q, kv, pause)
		local W, N = Necto.W, #kv
		local x = linear(W.qp2w, W.qp2b, linear(W.qp0w, W.qp0b, q, 32, 128, table.create(128, 0), true), 128, 128, table.create(128, 0), true)
		local Q = linearAt(W.inW, W.inB, 0, x, 128, 128, table.create(128, 0))
		for j = #E + 1, N do E[j] = table.create(128, 0) end
		for j = 1, N do
			linear(W.kv2w, W.kv2b, linearSparse(W.kv0w, W.kv0b, kv[j], 24, 128, t2, true), 128, 128, E[j], true)
			if pause and j % 4 == 0 then pause() end
		end
		local out, attn = table.create(128, 0), table.create(N, 0)
		attend(Q, W.inW, W.inB, E, N, out, attn)
		linear(W.outW, W.outB, out, 128, 128, t2, false)
		for i = 1, 128 do x[i] += t2[i] end
		linear(W.l1w, W.l1b, x, 128, 256, t1, true)
		linear(W.l2w, W.l2b, t1, 256, 128, t2, false)
		for i = 1, 128 do x[i] += t2[i] if x[i] < 0 then x[i] = 0 end end
		return linear(W.headw, W.headb, x, 128, 12, table.create(12, 0), false), attn
	end

	local boostTimers, demoTimer = {}, 0
	function Necto.reset() boostTimers, demoTimer = {}, 0 end

	function Necto.observe(w, prev, invert)
		local kv, names = {}, {}
		local ball = table.create(24, 0)
		ball[4] = 1
		put(ball, 6, w.ball.body.pos) put(ball, 9, w.ball.body.vel) put(ball, 18, w.ball.body.angVel)
		table.insert(kv, ball) table.insert(names, "ball")
		local car, body = w.car, w.car.body
		local me = table.create(24, 0)
		me[1], me[2] = 1, 1
		put(me, 6, body.pos) put(me, 9, body.vel) put(me, 12, body.fwd) put(me, 15, body.up) put(me, 18, body.angVel)
		me[21] = (car.boost or 0) / 100
		if demoTimer <= 0 then demoTimer = 3 else demoTimer = math.max(demoTimer - 8 / 120, 0) end
		me[22] = demoTimer / 10
		me[23] = car.isOnGround and 1 or 0
		me[24] = hasFlip(car)
		table.insert(kv, me) table.insert(names, "you")
		for i, p in w.pads.pads do
			local r = table.create(24, 0)
			r[5] = 1
			put(r, 6, p.pos)
			r[21] = p.isBig and 1 or 0.12
			local active = p.isActive and 1 or 0
			local t = boostTimers[i] or 0
			if active == 1 and t == 0 then t = p.isBig and 1 or 0.4 end
			t *= active
			r[22] = t
			boostTimers[i] = math.max(t - 8 / 1200, 0)
			table.insert(kv, r) table.insert(names, (p.isBig and "big boost " or "small boost ") .. i)
		end
		for _, grp in {{w.teammates, 2, "teammate"}, {w.opponents, 3, "opponent"}} do
			for _, oc in grp[1] or {} do
				local ob, r = oc.body, table.create(24, 0)
				r[grp[2]] = 1
				put(r, 6, ob.pos) put(r, 9, ob.vel) put(r, 12, ob.fwd) put(r, 15, ob.up) put(r, 18, ob.angVel)
				r[21] = (oc.boost or 0) / 100
				r[22] = oc.isDemoed and 0.3 or 0
				r[23] = oc.isOnGround and 1 or 0
				r[24] = hasFlip(oc)
				table.insert(kv, r) table.insert(names, grp[3])
			end
		end
		for _, r in kv do
			if invert then for _, i in VECS do r[i], r[i + 1] = -r[i], -r[i + 1] end end
			for i = 6, 11 do r[i] /= 2300 end
			for i = 18, 20 do r[i] /= 5.5 end
		end
		local q = table.create(32, 0)
		for i = 1, 24 do q[i] = me[i] end
		for i = 1, 8 do q[24 + i] = prev[i] end
		for _, r in kv do for i = 6, 11 do r[i] -= q[i] end end
		return q, kv, names
	end

	local HEADS = {{1, 3}, {4, 6}, {7, 8}, {9, 10}, {11, 12}}
	function Necto.decide(w, prev, invert, beta, pause)
		local q, kv, names = Necto.observe(w, prev, invert)
		local logits, attn = Necto.forward(q, kv, pause)
		local pick, conf = {}, 1
		for h, r in HEADS do
			local sub = {}
			for i = r[1], r[2] do table.insert(sub, logits[i]) end
			local k = Nexto.pick(sub, beta)
			local mx, sum = -math.huge, 0
			for _, v in sub do if v > mx then mx = v end end
			for _, v in sub do sum += math.exp(v - mx) end
			conf *= math.exp(sub[k] - mx) / sum
			pick[h] = k - 1
		end
		local th, st, jump, boost, hb = pick[1] - 1, pick[2] - 1, pick[3], pick[4], pick[5]
		local action = {th, st, th, st * (1 - hb), st * hb, jump, boost, hb}
		return {action = action, index = pick[1] * 48 + pick[2] * 16 + jump * 8 + boost * 4 + hb * 2 + 1, confidence = conf,
			attn = attn, names = names, logits = logits, entities = #kv}
	end

	return Necto
end

end
MODULES['flyguy'] = function(...)

return function(Nexto)
	local Fly = {Name = "flyguy"}

	local ACTIONS = {}
	for _, th in {-1, 0, 1} do for _, st in {-1, 0, 1} do for _, bo in {0, 1} do for _, hb in {0, 1} do
		if not (bo == 1 and th ~= 1) then table.insert(ACTIONS, {bo == 1 and 1 or th, st, 0, st, 0, 0, bo, hb}) end
	end end end end
	for _, pi in {-1, 0, 1} do for _, ya in {-1, 0, 1} do for _, ro in {-1, 0, 1} do for _, ju in {0, 1} do for _, bo in {0, 1} do
		if not (ju == 1 and ya ~= 0) and not (pi == 0 and ro == 0 and ju == 0) then
			local hb = (ju == 1 and (pi ~= 0 or ya ~= 0 or ro ~= 0)) and 1 or 0
			table.insert(ACTIONS, {bo, ya, pi, ya, ro, ju, bo, hb})
		end
	end end end end end
	assert(#ACTIONS == 90)
	Fly.Actions = ACTIONS
	local LAYOUT = {
		{"in_crow", "i4"}, {"in_ci", "u2"}, {"in_w", "f4"}, {"in_b", "f4"}, {"g0", "f4"}, {"t0", "f4"},
	}
	for k = 0, 2 do
		for _, e in {{"crow", "i4"}, {"ci", "u2"}, {"w", "f4"}, {"g", "f4"}, {"t", "f4"}, {"d", "i4"}} do
			table.insert(LAYOUT, {("h%d_%s"):format(k, e[1]), e[2]})
		end
	end
	for _, e in {{"dn", "i4"}, {"ow", "f4"}, {"ob", "f4"}} do table.insert(LAYOUT, e) end
	local SIZES = {16895, 270304, 270304, 16894, 16894, 16894,
		16895, 771482, 771482, 46393, 46393, 46393,
		46394, 2569085, 2569085, 37748, 37748, 37748,
		37749, 347491, 347491, 1332, 1332, 1332,
		1332, 119880, 90}
	local N0, OBS = 16894, 517
	local HOPN = {46393, 37748, 1332}

	local B, T = {}, {}
	function Fly.load(b64)
		local dec = (crypt and crypt.base64decode) or base64_decode
		local buf = buffer.fromstring(dec(b64))
		local off = 0
		for i, e in LAYOUT do
			local name, kind, n = e[1], e[2], SIZES[i]
			local width = kind == "u2" and 2 or 4
			if n > 200000 then
				local b = buffer.create(n * width)
				buffer.copy(b, 0, buf, off, n * width)
				B[name] = b
			else
				local t = table.create(n)
				local rd = kind == "f4" and buffer.readf32 or kind == "i4" and buffer.readi32 or buffer.readu16
				for j = 1, n do t[j] = rd(buf, off + (j - 1) * width) end
				T[name] = t
			end
			off += n * width
		end
		assert(off == buffer.len(buf), "flyguy weights have the wrong size")
		return Fly
	end

	local drive, h0 = table.create(N0, 0), table.create(N0, 0)
	local zs = {table.create(HOPN[1], 0), table.create(HOPN[2], 0), table.create(HOPN[3], 0)}
	local hs = {table.create(HOPN[1], 0), table.create(HOPN[2], 0), table.create(HOPN[3], 0)}
	Fly.lastSteps = 0
	Fly.ghost = false
	Fly.lastFiring = 0

	function Fly.forward(x, pause)
		local inCrow, inW, inB, g0, t0 = T.in_crow, B.in_w, T.in_b, T.g0, T.t0
		local inCi = B.in_ci
		local readf, readu = buffer.readf32, buffer.readu16
		for r = 1, N0 do
			local a, b = inCrow[r], inCrow[r + 1] - 1
			local s = inB[r]
			for j = a, b do s += readf(inW, j * 4) * x[readu(inCi, j * 2) + 1] end
			drive[r] = s
			local v = g0[r] * s - t0[r]
			h0[r] = v > 0 and v or 0
			if pause and r % 2048 == 0 then pause() end
		end
		local h, steps, firing = h0, 0, 0
		for k = 1, 3 do
			local p = "h" .. (k - 1) .. "_"
			local crow, ci, w = T[p .. "crow"], B[p .. "ci"], B[p .. "w"]
			local gain, thr, drow = T[p .. "g"], T[p .. "t"], T[p .. "d"]
			local z, n = zs[k], HOPN[k]
			for i = 1, n do z[i] = 0 end
			for s = 1, #crow - 1 do
				local v = h[s]
				if v > 0 then
					firing += 1
					local a, b = crow[s], crow[s + 1] - 1
					for j = a, b do
						local t = readu(ci, j * 2) + 1
						z[t] += readf(w, j * 4) * v
					end
					steps += b - a + 1
					if pause and firing % 64 == 0 then pause() end
				end
			end
			local out = hs[k]
			for i = 1, n do
				local d = drow[i]
				local zi = z[i]
				if d >= 0 then zi += drive[d + 1] end
				local v = gain[i] * zi - thr[i]
				out[i] = v > 0 and v or 0
			end
			h = out
		end
		Fly.lastSteps, Fly.lastFiring = steps, firing
		local dn, ow, ob = T.dn, T.ow, T.ob
		local nd = #dn
		local logits = table.create(90, 0)
		for a = 1, 90 do
			local s, base = ob[a], (a - 1) * nd
			for i = 1, nd do
				local v = h[dn[i] + 1]
				if v > 0 then s += ow[base + i] * v end
			end
			logits[a] = s
		end
		return logits
	end

	local FX, FY, FZ = 4096, 5120, 2044
	local DIST, VEL, BVEL, ANG, BANG = 5000, 2300, 6000, 5.5, 6
	local BALL_R, GRAV, REST, DRAG = 92.75, 650, 0.6, 0.03
	local PADS = {{0, -4240}, {-1792, -4184}, {1792, -4184}, {-3072, -4096}, {3072, -4096}, {-940, -3308}, {940, -3308},
		{0, -2816}, {-3584, -2484}, {3584, -2484}, {-1788, -2300}, {1788, -2300}, {-2048, -1036}, {2048, -1036}, {0, -1024},
		{-3584, 0}, {-1024, 0}, {1024, 0}, {3584, 0}, {0, 1024}, {-2048, 1036}, {2048, 1036}, {-1788, 2300}, {1788, 2300},
		{-3584, 2484}, {3584, 2484}, {0, 2816}, {-940, 3308}, {940, 3308}, {-3072, 4096}, {3072, 4096}, {-1792, 4184},
		{1792, 4184}, {0, 4240}}
	local PADZ = {}
	for i, p in PADS do PADZ[i] = (math.abs(p[1]) == 3072 or math.abs(p[1]) == 3584) and math.abs(p[2]) ~= 2484 and 73 or 70 end
	local COOLDOWN = {}
	for i = 1, 34 do COOLDOWN[i] = PADZ[i] == 73 and 10 or 4 end

	local padMap, padMapInvert = nil, nil
	local function mapPads(w, invert)
		if padMap and padMapInvert == invert then return padMap end
		padMap, padMapInvert = {}, invert
		for i, p in PADS do
			local x, y = p[1], p[2]
			if invert then x, y = -x, -y end
			local best, bd = nil, math.huge
			for j, gp in w.pads.pads do
				local d = math.abs(gp.pos.X - x) + math.abs(gp.pos.Y - y)
				if d < bd then best, bd = j, d end
			end
			padMap[i] = best
		end
		return padMap
	end
	Fly.resetPads = function() padMap = nil end

	local function fold(x, lim)
		local m = (x + lim) % (4 * lim)
		return m < 2 * lim and m - lim or 3 * lim - m
	end

	local x = table.create(OBS, 0)
	function Fly.observe(w, prev, invert)
		for i = 1, OBS do x[i] = 0 end
		local car, b = w.car, w.car.body
		local m = invert and -1 or 1
		local function v3(v) return v.X * m, v.Y * m, v.Z end
		local px, py, pz = v3(b.pos)
		local vx, vy, vz = v3(b.vel)
		local ax, ay, az = v3(b.angVel)
		local fx, fy, fz = v3(b.fwd)
		local ux, uy, uz = v3(b.up)
		local rx, ry, rz = uy * fz - uz * fy, uz * fx - ux * fz, ux * fy - uy * fx
		local function loc(a, bb, c) return fx * a + fy * bb + fz * c, rx * a + ry * bb + rz * c, ux * a + uy * bb + uz * c end
		local i = 0
		local function put(...) for _, v in {...} do i += 1 x[i] = v end end
		put(px / FX, py / FY, pz / FZ, vx / VEL, vy / VEL, vz / VEL, ax / ANG, ay / ANG, az / ANG, fx, fy, fz, ux, uy, uz)
		local lx, ly, lz = loc(vx, vy, vz) put(lx / VEL, ly / VEL, lz / VEL)
		lx, ly, lz = loc(ax, ay, az) put(lx / ANG, ly / ANG, lz / ANG)
		put((car.boost or 0) / 100)
		local onGround = car.isOnGround and true or false
		local jumped, dbl, flipped = car.hasJumped and true or false, car.hasDoubleJumped and true or false, car.hasFlipped and true or false
		local can, left
		if jumped then
			local timeout = 1.25 - (car.airTimeSinceJump or 0)
			can = not onGround and not flipped and not dbl and timeout > 0
			left = math.clamp(timeout, 0, 1.25)
		else
			can = not onGround and not flipped and not dbl
			left = 1.25
		end
		local function f(v) return v and 1 or 0 end
		put(f(onGround), f(jumped), f(dbl), f(flipped), f(car.isJumping), f(car.isFlipping), f(can), f(car.isSupersonic), f(car.isDemoed))
		put(can and left / 1.25 or 0, car.isDemoed and (car.demoTimer or 0) / 3 or 0)

		local ball = w.ball.body
		local bx, by, bz = v3(ball.pos)
		local bvx, bvy, bvz = v3(ball.vel)
		local bax, bay, baz = v3(ball.angVel)
		put(bx / FX, by / FY, bz / FZ, bvx / BVEL, bvy / BVEL, bvz / BVEL, bax / BANG, bay / BANG, baz / BANG)
		local relx, rely, relz = bx - px, by - py, bz - pz
		put(relx / DIST, rely / DIST, relz / DIST)
		lx, ly, lz = loc(relx, rely, relz) put(lx / DIST, ly / DIST, lz / DIST)
		local rvx, rvy, rvz = bvx - vx, bvy - vy, bvz - vz
		put(rvx / VEL, rvy / VEL, rvz / VEL)
		lx, ly, lz = loc(rvx, rvy, rvz) put(lx / VEL, ly / VEL, lz / VEL)
		put(math.sqrt(relx * relx + rely * rely + relz * relz) / DIST)
		lx, ly, lz = loc(0 - px, 5120 - py, 321 - pz) put(lx / DIST, ly / DIST, lz / DIST)
		lx, ly, lz = loc(0 - px, -5120 - py, 321 - pz) put(lx / DIST, ly / DIST, lz / DIST)

		local map = mapPads(w, invert)
		for k = 1, 34 do local p = w.pads.pads[map[k]] put(p and p.isActive and 1 or 0) end
		for k = 1, 34 do
			local p = w.pads.pads[map[k]]
			local t = 0
			if p and not p.isActive then
				local cd = tonumber(p.cooldown) or 0
				if cd > COOLDOWN[k] + 0.5 then cd /= 120 end
				t = math.clamp(cd, 0, COOLDOWN[k])
			end
			put(t / 10)
		end
		for k = 1, 8 do put(prev[k]) end
		local dists = {}
		for k = 1, 34 do
			local dx, dy, dz = PADS[k][1] - px, PADS[k][2] - py, PADZ[k] - pz
			lx, ly, lz = loc(dx, dy, dz) put(lx / DIST, ly / DIST, lz / DIST)
			dists[k] = math.sqrt(dx * dx + dy * dy + dz * dz) / DIST
		end
		for k = 1, 34 do put(dists[k]) end

		local path = {}
		for _, t in {0.5, 1, 1.5, 2} do
			local fct = (1 - math.exp(-DRAG * t)) / DRAG
			local qx = fold(bx + bvx * fct, FX - BALL_R)
			local qy = fold(by + bvy * fct, FY - BALL_R)
			local z0 = math.max(bz, BALL_R)
			local tb = (bvz + math.sqrt(bvz * bvz + 2 * GRAV * (z0 - BALL_R))) / GRAV
			local qz
			if t < tb then qz = z0 + bvz * t - 0.5 * GRAV * t * t
			else
				local reb, s = -REST * (bvz - GRAV * tb), t - tb
				qz = BALL_R + reb * s - 0.5 * GRAV * s * s
			end
			qz = math.clamp(qz, BALL_R, FZ - BALL_R)
			table.insert(path, {qx, qy, qz})
		end
		for _, q in path do put(q[1] / FX, q[2] / FY, q[3] / FZ) end
		for _, q in path do lx, ly, lz = loc(q[1] - px, q[2] - py, q[3] - pz) put(lx / DIST, ly / DIST, lz / DIST) end
		assert(i == 297, "flyguy observation layout is off: " .. i)

		if Fly.ghost then
			local gx, gy, gz = 0, 5000, 17
			local orx, ory, orz = gx - px, gy - py, gz - pz
			local ovx, ovy, ovz = -vx, -vy, -vz
			put(1, 0, orx / DIST, ory / DIST, orz / DIST)
			lx, ly, lz = loc(orx, ory, orz) put(lx / DIST, ly / DIST, lz / DIST)
			put(ovx / VEL, ovy / VEL, ovz / VEL)
			lx, ly, lz = loc(ovx, ovy, ovz) put(lx / VEL, ly / VEL, lz / VEL)
			put(0, 0, 0, 0, -1, 0, 0, 0, 1, 0.33, 1, 0, 0, 0)
			put(math.sqrt(orx * orx + ory * ory + orz * orz) / DIST)
			local obx, oby, obz = bx - gx, by - gy, bz - gz
			put(obx / DIST, oby / DIST, obz / DIST, math.sqrt(obx * obx + oby * oby + obz * obz) / DIST)
			for _ = 1, 11 do put(0) end
			assert(i == 341)
		end
		return x
	end

	function Fly.decide(w, prev, invert, beta, pause)
		local obs = Fly.observe(w, prev, invert)
		local logits = Fly.forward(obs, pause)
		local idx = Nexto.pick(logits, beta)
		local mx, sum = -math.huge, 0
		for i = 1, 90 do if logits[i] > mx then mx = logits[i] end end
		for i = 1, 90 do sum += math.exp(logits[i] - mx) end
		return {action = ACTIONS[idx], index = idx, confidence = math.exp(logits[idx] - mx) / sum,
			logits = logits, names = nil, attn = nil, entities = 0, firing = Fly.lastFiring, steps = Fly.lastSteps}
	end

	return Fly
end

end
MODULES['chaser'] = function(...)

local Chaser = {Name = "Ball chaser (scripted)"}

function Chaser.decide(w, prev, invert)
	local b, ball = w.car.body, w.ball.body
	local goal = Vector3.new(0, invert and -5120 or 5120, 0)
	local bp = ball.pos
	local flat = Vector3.new(bp.X, bp.Y, 0)
	local toGoal = (goal - flat)
	toGoal = toGoal.Magnitude > 1 and toGoal.Unit or Vector3.new(0, 1, 0)
	local target = flat - toGoal * 140
	local to = target - b.pos
	local ang = math.atan2(to:Dot(b.right), to:Dot(b.fwd))
	local steer = math.clamp(ang * 2.5, -1, 1)
	local boost = (math.abs(ang) < 0.3 and b.vel.Magnitude < 2250 and w.car.isOnGround) and 1 or 0
	local hb = math.abs(ang) > 1.9 and 1 or 0
	return {action = {1, steer, 0, steer, 0, 0, boost, hb}, index = (boost * 2 + hb) + 1, confidence = 1,
		names = nil, attn = nil, entities = 0}
end

return Chaser

end
MODULES['turbo'] = function(...)

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Turbo = {}

local GOAL_Y, GOAL_HALF_W, GOAL_H = 5124.25, 892.755, 642.775

function Turbo.findWorld()
	local ok, w = pcall(filtergc, "table", {Keys = {"car", "ball", "pads", "tickBodies"}}, true)
	if ok and type(w) == "table" and type(w.car) == "table" and w.car.body then return w end
end

function Turbo.findPrediction()
	local ok, list = pcall(filtergc, "table", {Keys = {"history", "localIndex", "match", "serverTick"}}, false)
	if not ok or type(list) ~= "table" then return nil end
	local cands = {}
	for _, p in list do
		local m = type(p) == "table" and p.localIndex and p.match
		if type(m) == "table" and type(m.cars) == "table" and m.cars[p.localIndex] then table.insert(cands, {p, m.tick}) end
	end
	if #cands == 0 then return nil end
	task.wait(0.25)
	local best
	for _, c in cands do
		local p = c[1]
		if p.match.tick ~= c[2] and (not best or p.match.tick > best.match.tick) then best = p end
	end
	return best
end

function Turbo.matchView(pred)
	local m, idx = pred.match, pred.localIndex
	local opp, mates = {}, {}
	local function others(wantMates)
		local out = wantMates and mates or opp
		table.clear(out)
		local me = m.cars[idx]
		for i, e in m.cars do
			if i ~= idx and me and e.car and not e.vacant and ((e.team == me.team) == wantMates) then table.insert(out, e.car) end
		end
		return out
	end
	local view = {match = m, prediction = pred, index = idx, isMatch = true}
	function view.isBallScored() return m:isBallScored() end
	return setmetatable(view, {__index = function(_, k)
		if k == "tick" then return m.tick end
		if k == "car" then local e = m.cars[idx] return e and e.car end
		if k == "ball" then return m.ball end
		if k == "pads" then local p = m.pads return (p and p.pads == nil) and {pads = p} or p end
		if k == "opponents" then return others(false) end
		if k == "teammates" then return others(true) end
		if k == "team" then local e = m.cars[idx] return e and e.team end
	end})
end

local pill
function Turbo.mode()
	if not (pill and pill.Parent) then
		pill = nil
		local hud = Players.LocalPlayer.PlayerGui:FindFirstChild("CarSoccerHud")
		local mp = hud and hud:FindFirstChild("ModePill", true)
		local content = mp and mp:FindFirstChild("Content")
		pill = content and content:FindFirstChildWhichIsA("TextLabel")
	end
	return pill and pill.Text or ""
end

local ZERO = {0, 0, 0, 0, 0, 0, 0, 0}
local function apply(c, a)
	c.throttle, c.steer, c.pitch, c.yaw, c.roll = a[1], a[2], a[3], a[4], a[5]
	c.jump, c.boost, c.handbrake = a[6] > 0, a[7] > 0, a[8] > 0
end

local KICKOFF = {}
for _, seg in {
	{44, {1, 0, 0, 0, 0, 0, 1, 0}}, {16, {1, -1, 0, 0, 0, 0, 1, 0}}, {8, {1, 0, 0, 0, 0, 1, 1, 0}},
	{4, {1, 0, 0, 0, 0, 0, 1, 0}}, {4, {1, 0, -0.7, 0.8, 0, 1, 1, 0}}, {52, {1, 0, 1, 0, 0, 0, 1, 0}},
	{40, {1, 0, 0.5, 0, 1, 0, 0, 0}},
} do for _ = 1, seg[1] do table.insert(KICKOFF, seg[2]) end end
Turbo.KICKOFF = KICKOFF

function Turbo.isKickoffTaker(view)
	local m = view.match
	if m.phase ~= "play" or m.kickoffHit then return false end
	local bp = m.ball.body.pos
	if bp.X ~= 0 or bp.Y ~= 0 then return false end
	local me = m.cars[view.index]
	if not me or not me.car then return false end
	local function d(e) local p = e.car.body.pos return math.sqrt(p.X * p.X + p.Y * p.Y) end
	local mine, best = d(me), math.huge
	for _, e in m.cars do if e.car and not e.vacant then best = math.min(best, d(e)) end end
	if math.abs(best - mine) > 10 then return false end
	for i, e in m.cars do
		if i ~= view.index and e.car and not e.vacant and e.team == me.team and math.abs(d(e) - mine) <= 10 then
			local mx, ox = me.car.body.pos.X, e.car.body.pos.X
			local isLeft = if me.team == 0 then ox < mx else ox > mx
			if not isLeft then return false end
		end
	end
	return true
end

local quantize
pcall(function() quantize = require(game:GetService("ReplicatedStorage").Shared.Net.Protocol).quantize end)

function Turbo.driver(opts)
	opts = opts or {}
	local D = {
		on = false, brain = opts.brain, beta = 1, tickSkip = 8, budget = 0.005, invert = false, kickoffs = true,

		autoBudget = true, frameMs = 16.7, lastInferMs = 0,
		action = ZERO, last = nil, stats = nil, onDecision = nil,

		lockstep = opts.lockstep or false, lastTick = -math.huge, deciding = false, waitedTicks = 0,
	}
	local world, origStep, alive = nil, nil, true
	local checkedAt, lookedAt, seenTick = 0, 0, nil
	local frameConn = RunService.Heartbeat:Connect(function(dt) D.frameMs = D.frameMs * 0.9 + math.min(dt, 0.2) * 100 end)
	local lastHit, scored = nil, false

	function D.resetStats()
		D.stats = {
			brain = D.brain and D.brain.Name or "?", startedAt = os.time(), ticks = 0, decisions = 0,
			inferMs = 0, inferMax = 0, latencyTicks = 0, touches = 0, shots = 0, goals = 0, ownGoals = 0,
			distSum = 0, speedSum = 0, airTicks = 0, superTicks = 0, boostTicks = 0, confSum = 0,
			attnBall = 0, attnPads = 0, attnSelf = 0, attnSamples = 0, actions = {}, events = {},
			touchTicks = {}, goalTicks = {},
		}
		if D.brain and D.brain.reset then D.brain.reset() end
	end

	local function onTick(w)
		local s = D.stats
		local car, ball = w.car, w.ball.body
		s.ticks += 1
		s.distSum += (ball.pos - car.body.pos).Magnitude
		s.speedSum += car.body.vel.Magnitude
		if not car.isOnGround then s.airTicks += 1 end
		if car.isSupersonic then s.superTicks += 1 end
		if car.isBoosting then s.boostTicks += 1 end
		if lastHit ~= nil and car.ballHitTick ~= lastHit then
			s.touches += 1
			table.insert(s.touchTicks, s.ticks)

			local v, p, dir = ball.vel, ball.pos, D.invert and -1 or 1
			local kind = "touch"
			if v.Y * dir > 0 then
				local t = (GOAL_Y - p.Y * dir) / (v.Y * dir)
				local x, z = p.X + v.X * t, p.Z + v.Z * t - 325 * t * t
				if t < 4 and math.abs(x) < GOAL_HALF_W and z < GOAL_H + 200 then s.shots += 1 kind = "shot" end
			end
			table.insert(s.events, {t = s.ticks, kind = kind, x = math.floor(p.X), y = math.floor(p.Y), z = math.floor(p.Z),
				speed = math.floor(v.Magnitude)})
		end
		lastHit = car.ballHitTick
		local isScored = w:isBallScored()
		if isScored and not scored then
			local own = (ball.pos.Y > 0) == D.invert
			if own then s.ownGoals += 1 else s.goals += 1 table.insert(s.goalTicks, s.ticks) end
			table.insert(s.events, {t = s.ticks, kind = own and "own goal" or "goal"})
		end
		scored = isScored
	end

	local function unhook()
		if not world then return end
		if world.isMatch then rawset(world.prediction, "step", nil) else rawset(world, "step", nil) end
		world = nil
	end

	local function hookMatch(view)
		if world and world.isMatch and world.prediction == view.prediction then return end
		unhook()
		world = view
		local pred = view.prediction
		local orig = pred.step
		lastHit = view.car and view.car.ballHitTick
		local kickIdx, kickTaker = nil, false
		rawset(pred, "step", function(self, ctrl, ...)
			local driving = D.on and world == view and ctrl ~= nil
			if driving then
				local action = D.action

				if D.kickoffs and D.brain and (D.brain.Name == "Nexto" or D.brain.Name == "Milka") then
					local m = view.match
					if m.phase == "play" and not m.kickoffHit then
						if kickIdx == nil then kickIdx, kickTaker = 0, Turbo.isKickoffTaker(view) end
						kickIdx += 1
						local bp = m.ball.body.pos
						if kickTaker and KICKOFF[kickIdx] and bp.X == 0 and bp.Y == 0 then action = KICKOFF[kickIdx] end
					else
						kickIdx = nil
					end
				end
				apply(ctrl, action)
				if quantize then pcall(quantize, ctrl) end
			elseif D.assist and ctrl ~= nil and world == view and view.match.phase == "play" then
				pcall(D.assist, ctrl, view)
				if quantize then pcall(quantize, ctrl) end
			end
			local r = table.pack(orig(self, ctrl, ...))
			if driving and D.stats then pcall(onTick, view) end
			return table.unpack(r, 1, r.n)
		end)
	end

	local function hook(w)
		if world == w then return end
		unhook()
		world = w
		origStep = getmetatable(w).__index.step
		lastHit = w.car.ballHitTick
		rawset(w, "step", function(self, ...)
			local driving = D.on and self == world
			if driving and D.lockstep and not D.matchMode and D.brain and (D.deciding or self.tick - D.lastTick >= D.tickSkip) then
				D.waitedTicks += 1
				return
			end
			if driving then apply(self.car.controls, D.action) elseif D.assist and self == world then pcall(D.assist, self.car.controls, self) end
			local r = table.pack(origStep(self, ...))
			if driving and D.stats then pcall(onTick, self) end
			return table.unpack(r, 1, r.n)
		end)
	end

	function D.world() return world end

	function D.attach()
		local p = Turbo.findPrediction()
		if p then
			local view = Turbo.matchView(p)
			hookMatch(view)
			if not D.matchMode and D.brain and D.brain.resetPads then D.brain.resetPads() end
			D.matchMode = true
			D.invert = view.team == 1
		else
			local w = Turbo.findWorld()
			if not w then return false, "Could not find the game's physics world" end
			hook(w)
			if D.matchMode and D.brain and D.brain.resetPads then D.brain.resetPads() end
			D.matchMode = false
			D.invert = D.offlineInvert or false
		end
		if not D.stats then D.resetStats() end
		return true
	end

	function D.setOn(v)
		if v then
			local ok, why = D.attach()
			if not ok then D.on = false return false, why end
		end
		D.on = v and true or false
		D.waiting = false
		if not D.on and world then apply(world.car.controls, ZERO) D.action = ZERO end
		return true
	end

	function D.setBrain(b)
		D.brain = b
		D.tickSkip = b and b.tickSkip or 8
		D.action = ZERO
		if b and b.reset then b.reset() end
	end

	task.spawn(function()
		while alive do
			task.wait(0.25)
			if (D.on or D.assistWanted) and os.clock() - checkedAt > 1 then
				checkedAt = os.clock()

				local stale = not world or world.tick == seenTick
				seenTick = world and world.tick
				if stale or os.clock() - lookedAt > 3 then
					lookedAt = os.clock()
					local ok = D.attach()
					D.waiting = not ok
				end
			end
		end
	end)

	task.spawn(function()
		while alive do
			RunService.Heartbeat:Wait()
			if world and world.tick < D.lastTick then D.lastTick = -math.huge end
			if D.on and world and D.brain and world.tick - D.lastTick >= D.tickSkip then
				local obsTick = world.tick
				D.lastTick = obsTick
				D.deciding = true
				local ok, err = pcall(function()
					local spent, sliceStart = 0, os.clock()
					local budget = D.budget
					if D.autoBudget and not (D.lockstep and not D.matchMode) then

						local target = D.tickSkip / 120 * 1000
						local frames = math.max(1, math.floor(target / math.max(D.frameMs, 1)) - 1)
						budget = math.clamp(D.lastInferMs / frames / 1000 * 1.15, D.budget, 0.030)
					end
					local res = D.brain.decide(world, D.action, D.invert, D.beta, function()
						if os.clock() - sliceStart > budget then
							spent += os.clock() - sliceStart
							RunService.Heartbeat:Wait()
							sliceStart = os.clock()
						end
					end)
					spent += os.clock() - sliceStart
					D.lastInferMs = spent * 1000
					if not D.on then return end
					D.action, D.last = res.action, res
					local s = D.stats
					if s then
						s.decisions += 1
						s.inferMs += spent * 1000
						s.inferMax = math.max(s.inferMax, spent * 1000)
						s.latencyTicks += world.tick - obsTick
						s.confSum += res.confidence or 0
						s.actions[res.index] = (s.actions[res.index] or 0) + 1
						if res.attn and res.names then
							s.attnSamples += 1
							for j, n in res.names do
								local a = res.attn[j]
								if n == "ball" then s.attnBall += a elseif n == "you" then s.attnSelf += a else s.attnPads += a end
							end
						end
					end
					if D.onDecision then D.onDecision(D) end
				end)
				D.deciding = false
				if not ok then warn("[Milka] decision failed: " .. tostring(err)) task.wait(0.5) end
			end
		end
	end)

	function D.summary()
		local s = D.stats
		if not s or s.ticks == 0 then return nil end
		local secs = s.ticks / 120
		local gaps, prev = {}, 0
		for _, t in s.goalTicks do table.insert(gaps, (t - prev) / 120) prev = t end
		local distinct = 0
		for _ in s.actions do distinct += 1 end
		return {
			brain = s.brain, seconds = secs, decisions = s.decisions, decisionsPerSec = s.decisions / secs,
			inferMsAvg = s.decisions > 0 and s.inferMs / s.decisions or 0, inferMsMax = s.inferMax,
			latencyMsAvg = s.decisions > 0 and s.latencyTicks / s.decisions / 120 * 1000 or 0,
			touches = s.touches, touchesPerMin = s.touches / secs * 60, shots = s.shots, goals = s.goals,
			ownGoals = s.ownGoals, goalsPerMin = s.goals / secs * 60, shotAccuracy = s.shots > 0 and s.goals / s.shots or 0,
			firstTouchSec = s.touchTicks[1] and s.touchTicks[1] / 120 or nil, secondsPerGoal = gaps,
			avgBallDist = s.distSum / s.ticks, avgSpeed = s.speedSum / s.ticks,
			airPct = s.airTicks / s.ticks * 100, supersonicPct = s.superTicks / s.ticks * 100,
			boostPct = s.boostTicks / s.ticks * 100, avgConfidence = s.decisions > 0 and s.confSum / s.decisions or 0,
			distinctActions = distinct,
			attention = s.attnSamples > 0 and {ball = s.attnBall / s.attnSamples, self = s.attnSelf / s.attnSamples,
				pads = s.attnPads / s.attnSamples} or nil,
		}
	end

	function D.destroy()
		alive = false
		D.setOn(false)
		unhook()
		frameConn:Disconnect()
	end

	return D
end

return Turbo

end
MODULES['wolvot'] = function(...)

return function(Nexto)
	local Wolvot = {Name = "Wolvot", flipFix = false}
	local readf = buffer.readf32
	local H = 1024

	local LAYERS = {}
	local HEAD = {nin = H, nout = 90}
	do
		local off = 0
		local function take(n) local o = off off = off + n * 4 return o end
		for block = 1, 2 do
			for i = 1, 4 do
				local L = {nin = (block == 1 and i == 1) and 109 or H, nout = H}
				L.w = take(L.nout * L.nin) L.b = take(H) L.g = take(H) L.be = take(H)
				table.insert(LAYERS, L)
			end
		end
		HEAD.w = take(HEAD.nout * H) HEAD.b = take(HEAD.nout)
		Wolvot.Bytes = off
	end

	local ACTIONS = {}
	for _, th in {-1, 0, 1} do for _, st in {-1, 0, 1} do for _, bo in {0, 1} do for _, hb in {0, 1} do
		if not (bo == 1 and th ~= 1) then table.insert(ACTIONS, {bo == 1 and 1 or th, st, 0, st, 0, 0, bo, hb}) end
	end end end end
	for _, pi in {-1, 0, 1} do for _, ya in {-1, 0, 1} do for _, ro in {-1, 0, 1} do for _, ju in {0, 1} do for _, bo in {0, 1} do
		if not (ju == 1 and ya ~= 0) and not (pi == 0 and ro == 0 and ju == 0) then
			local hb = (ju == 1 and (pi ~= 0 or ya ~= 0 or ro ~= 0)) and 1 or 0
			table.insert(ACTIONS, {bo, ya, pi, ya, ro, ju, bo, hb})
		end
	end end end end end
	assert(#ACTIONS == 90)
	Wolvot.Actions = ACTIONS

	local function b64decode(s)
		local map = {}
		local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		for i = 1, 64 do map[string.byte(chars, i)] = i - 1 end
		s = s:gsub("[^%w%+/=]", "")
		local n = #s
		local out = buffer.create(n // 4 * 3 + 3)
		local o = 0
		for i = 1, n, 4 do
			local a, b, c, d = string.byte(s, i, i + 3)
			local x = map[a] * 262144 + map[b] * 4096 + (map[c] or 0) * 64 + (map[d] or 0)
			buffer.writeu8(out, o, x // 65536) o = o + 1
			if c ~= 61 then buffer.writeu8(out, o, (x // 256) % 256) o = o + 1 end
			if d ~= 61 then buffer.writeu8(out, o, x % 256) o = o + 1 end
		end
		return out
	end

	function Wolvot.load(b64)
		local dec = (crypt and crypt.base64decode) or base64_decode
		local buf
		if dec then
			local ok, bytes = pcall(dec, b64)
			if ok and type(bytes) == "string" then buf = buffer.fromstring(bytes) end
		end
		if not buf then buf = b64decode(b64) end
		assert(buffer.len(buf) >= Wolvot.Bytes, "Wolvot weights file is too small or damaged")
		Wolvot.buf = buf
		return Wolvot
	end

	local function layer(L, x, out, pause)
		local buf, nin, nout = Wolvot.buf, L.nin, L.nout
		local n4 = nin - nin % 4
		for o = 0, nout - 1 do
			local k = L.w + o * nin * 4
			local s = readf(buf, L.b + o * 4)
			for i = 1, n4, 4 do
				s = s + readf(buf, k) * x[i] + readf(buf, k + 4) * x[i + 1] + readf(buf, k + 8) * x[i + 2] + readf(buf, k + 12) * x[i + 3]
				k = k + 16
			end
			for i = n4 + 1, nin do
				s = s + readf(buf, k) * x[i]
				k = k + 4
			end
			out[o + 1] = s
			if pause and o % 64 == 63 then pause() end
		end
		local mu = 0
		for i = 1, nout do mu = mu + out[i] end
		mu = mu / nout
		local var = 0
		for i = 1, nout do
			local d = out[i] - mu
			var = var + d * d
		end
		local inv = 1 / math.sqrt(var / nout + 1e-5)
		for i = 1, nout do
			local v = (out[i] - mu) * inv * readf(buf, L.g + (i - 1) * 4) + readf(buf, L.be + (i - 1) * 4)
			out[i] = v > 0 and v or 0
		end
	end

	local bufA, bufB = table.create(H, 0), table.create(H, 0)
	function Wolvot.forward(obs, pause)
		local x = obs
		for i = 1, 8 do
			local out = (i % 2 == 1) and bufA or bufB
			layer(LAYERS[i], x, out, pause)
			x = out
		end
		local buf = Wolvot.buf
		local logits = table.create(90, 0)
		for o = 0, 89 do
			local k = HEAD.w + o * H * 4
			local s = readf(buf, HEAD.b + o * 4)
			for i = 1, H, 4 do
				s = s + readf(buf, k) * x[i] + readf(buf, k + 4) * x[i + 1] + readf(buf, k + 8) * x[i + 2] + readf(buf, k + 12) * x[i + 3]
				k = k + 16
			end
			logits[o + 1] = s
		end
		return logits
	end

	local PADS = {{0, -4240, 70}, {-1792, -4184, 70}, {1792, -4184, 70}, {-3072, -4096, 73}, {3072, -4096, 73}, {-940, -3308, 70},
		{940, -3308, 70}, {0, -2816, 70}, {-3584, -2484, 70}, {3584, -2484, 70}, {-1788, -2300, 70}, {1788, -2300, 70},
		{-2048, -1036, 70}, {0, -1024, 70}, {2048, -1036, 70}, {-3584, 0, 73}, {-1024, 0, 70}, {1024, 0, 70}, {3584, 0, 73},
		{-2048, 1036, 70}, {0, 1024, 70}, {2048, 1036, 70}, {-1788, 2300, 70}, {1788, 2300, 70}, {-3584, 2484, 70},
		{3584, 2484, 70}, {0, 2816, 70}, {-940, 3310, 70}, {940, 3308, 70}, {-3072, 4096, 73}, {3072, 4096, 73},
		{-1792, 4184, 70}, {1792, 4184, 70}, {0, 4240, 70}}

	local padMap, timers, prevActive, lastTick
	function Wolvot.resetPads() padMap = nil end
	function Wolvot.reset()
		padMap, lastTick = nil, nil
		timers, prevActive = table.create(34, 0), table.create(34, false)
		Wolvot.raw = {0, 0, 0, 0, 0, 0, 0, 0}
	end
	Wolvot.reset()

	local function mapPads(w)
		if padMap then return padMap end
		padMap = {}
		for j, p in PADS do
			local best, bd = nil, math.huge
			for gi, gp in w.pads.pads do
				local d = math.abs(gp.pos.X - p[1]) + math.abs(gp.pos.Y - p[2])
				if d < bd then best, bd = gi, d end
			end
			padMap[j] = best
		end
		return padMap
	end

	local function updatePads(w)
		local map = mapPads(w)
		local tick = w.tick or 0
		local dt = (lastTick and tick >= lastTick) and (tick - lastTick) / 120 or 0
		lastTick = tick
		for j = 1, 34 do
			local gp = w.pads.pads[map[j]]
			local active = gp and gp.isActive and true or false
			if active then
				timers[j] = 0
			elseif prevActive[j] then
				timers[j] = PADS[j][3] == 73 and 10 or 4
			else
				timers[j] = math.max(0, timers[j] - dt)
			end
			prevActive[j] = active
		end
	end

	function Wolvot.track(w) updatePads(w) end

	local function player(o, n, car, bx, by, bz, bvx, bvy, bvz, m)
		local b = car.body
		local px, py, pz = b.pos.X * m, b.pos.Y * m, b.pos.Z
		local vx, vy, vz = b.vel.X * m, b.vel.Y * m, b.vel.Z
		local ax, ay, az = b.angVel.X * m, b.angVel.Y * m, b.angVel.Z
		local fx, fy, fz = b.fwd.X * m, b.fwd.Y * m, b.fwd.Z
		local ux, uy, uz = b.up.X * m, b.up.Y * m, b.up.Z
		local lx, ly, lz = uy * fz - uz * fy, uz * fx - ux * fz, ux * fy - uy * fx
		local rx, ry, rz = bx - px, by - py, bz - pz
		local rvx, rvy, rvz = bvx - vx, bvy - vy, bvz - vz
		local v = {
			px / 5000, py / 5000, pz / 5000, fx, fy, fz, ux, uy, uz,
			vx / 2300, vy / 2300, vz / 2300, ax / 3, ay / 3, az / 3,
			(ax * fx + ay * fy + az * fz) / 3, (ax * lx + ay * ly + az * lz) / 3, (ax * ux + ay * uy + az * uz) / 3,
			(rx * fx + ry * fy + rz * fz) / 5000, (rx * lx + ry * ly + rz * lz) / 5000, (rx * ux + ry * uy + rz * uz) / 5000,
			(rvx * fx + rvy * fy + rvz * fz) / 2300, (rvx * lx + rvy * ly + rvz * lz) / 2300, (rvx * ux + rvy * uy + rvz * uz) / 2300,
			(car.boost or 0) / 100,
			car.isOnGround and 1 or 0,
			(car.hasDoubleJumped or car.hasFlipped) and 0 or 1,
			car.isDemoed and 1 or 0,
			car.hasJumped and 1 or 0,
		}
		for i = 1, 29 do o[n + i] = v[i] end
	end

	local obs = table.create(109, 0)
	function Wolvot.observe(w, prev, invert)
		local m = invert and -1 or 1
		local ball = w.ball.body
		local bx, by, bz = ball.pos.X * m, ball.pos.Y * m, ball.pos.Z
		local bvx, bvy, bvz = ball.vel.X * m, ball.vel.Y * m, ball.vel.Z
		local bax, bay, baz = ball.angVel.X * m, ball.angVel.Y * m, ball.angVel.Z
		obs[1], obs[2], obs[3] = bx / 5000, by / 5000, bz / 5000
		obs[4], obs[5], obs[6] = bvx / 2300, bvy / 2300, bvz / 2300
		obs[7], obs[8], obs[9] = bax / 3, bay / 3, baz / 3
		for k = 1, 8 do obs[9 + k] = prev[k] or 0 end
		updatePads(w)
		for i = 1, 34 do
			local j = invert and (35 - i) or i
			obs[17 + i] = prevActive[j] and 1 or 1 / (1 + timers[j])
		end
		player(obs, 51, w.car, bx, by, bz, bvx, bvy, bvz, m)

		local opp, best = nil, math.huge
		for _, c in w.opponents or {} do
			local p = c.body.pos
			local d = (p.X - ball.pos.X) ^ 2 + (p.Y - ball.pos.Y) ^ 2 + (p.Z - ball.pos.Z) ^ 2
			if d < best then opp, best = c, d end
		end
		if opp then
			player(obs, 80, opp, bx, by, bz, bvx, bvy, bvz, m)
		else
			for i = 81, 109 do obs[i] = 0 end
		end
		return obs
	end

	function Wolvot.decide(w, prev, invert, beta, pause)
		local x = Wolvot.observe(w, Wolvot.raw, invert)
		local logits = Wolvot.forward(x, pause)
		local idx = Nexto.pick(logits, beta)
		local mx, sum = -math.huge, 0
		for i = 1, 90 do if logits[i] > mx then mx = logits[i] end end
		for i = 1, 90 do sum = sum + math.exp(logits[i] - mx) end
		local raw = ACTIONS[idx]
		Wolvot.raw = raw
		local act = raw

		if Wolvot.flipFix and w.car.isOnGround and raw[6] > 0 and math.abs(raw[3]) > 0
			and math.abs(raw[4]) < 0.1 and math.abs(raw[5]) < 0.1 then
			act = {raw[1], raw[2], -raw[3], raw[4], raw[5], raw[6], raw[7], raw[8]}
		end
		return {action = act, index = idx, confidence = math.exp(logits[idx] - mx) / sum,
			names = nil, attn = nil, entities = 0}
	end

	return Wolvot
end

end
MODULES['milka'] = function(...)

return function(Nexto)
	local Milka = {Name = "Milka", airOn = true, height = 550, wolvot = nil}
	local mode, held = "nexto", 0

	local function wantAir(w)
		local car, ball = w.car, w.ball.body
		local dist = (ball.pos - car.body.pos).Magnitude
		local bz, onGround = ball.pos.Z, car.isOnGround
		if mode == "wolvot" then
			if held < 3 then return true end
			if onGround and (bz < Milka.height * 0.8 or dist > 3500) then return false end
			if not onGround and (bz < 250 or dist > 4500) then return false end
			return true
		end
		if bz > Milka.height and dist < 2600 then return true end
		if not onGround and bz > Milka.height * 0.7 and dist < 3500 then return true end
		return false
	end

	function Milka.decide(w, prev, invert, beta, pause)
		local wv = Milka.wolvot
		local useAir = Milka.airOn and wv ~= nil
		if wv then wv.track(w) end
		local newMode = (useAir and wantAir(w)) and "wolvot" or "nexto"
		if newMode ~= mode then
			mode, held = newMode, 0
			if mode == "wolvot" then wv.raw = prev end
		end
		held = held + 1
		local res
		if mode == "wolvot" then
			res = wv.decide(w, prev, invert, beta, pause)
			res.source = "Wolvot"
		else
			res = Nexto.decide(w, prev, invert, beta, pause)
			res.source = "Nexto"
		end
		return res
	end

	function Milka.reset()
		mode, held = "nexto", 0
		if Milka.wolvot then Milka.wolvot.reset() end
	end
	function Milka.resetPads() if Milka.wolvot then Milka.wolvot.resetPads() end end

	return Milka
end

end
MODULES['ripple'] = function(...)
return function(Nexto)
local Ripple = (function()

local Ripple = {}
Ripple.__index = Ripple

local SQRT2PI = math.sqrt(2 / math.pi)
local SQRT32 = math.sqrt(32)
local EPS = 1e-5

local function clamp(x, lo, hi)
	return math.max(lo, math.min(hi, x))
end

local function dot3(a, b)
	return a.x * b.x + a.y * b.y + a.z * b.z
end

local function add3(a, b)
	return vector.create(a.x + b.x, a.y + b.y, a.z + b.z)
end

local function sub3(a, b)
	return vector.create(a.x - b.x, a.y - b.y, a.z - b.z)
end

local function mul3(a, k)
	return vector.create(a.x * k, a.y * k, a.z * k)
end

local function mag3(a)
	return math.sqrt(dot3(a, a))
end

local function safeUnit(a)
	local m = mag3(a)
	if m < 1e-8 then
		return vector.create(0, 0, 0)
	end
	return mul3(a, 1 / m)
end

local function local3(v, rot)
	return { dot3(v, rot.forward), dot3(v, rot.right), dot3(v, rot.up) }
end

local function put3(out, at, v)
	out[at], out[at + 1], out[at + 2] = v.x, v.y, v.z
end

local function copyArray(a)
	local out = table.create(#a)
	for i = 1, #a do out[i] = a[i] end
	return out
end

local function zeroes(n)
	local out = table.create(n, 0)
	for i = 1, n do out[i] = 0 end
	return out
end

local function erf(x)
	if math.erf then
		return math.erf(x)
	end

	local ax = math.abs(x)
	local t = 1 / (1 + 0.3275911 * ax)
	local y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * math.exp(-ax * ax)
	return x < 0 and -y or y
end

local function gelu(x)
	return 0.5 * x * (1 + erf(x / math.sqrt(2)))
end

local function linear(x, layer, ctx)
	local input, output = layer.input, layer.output
	local w, b = layer.w, layer.b
	local y = table.create(output, 0)
	for j = 1, output do y[j] = b[j] end
	for i = 1, input do
		local xi = x[i]
		if xi ~= 0 then
			local base = (i - 1) * output
			for j = 1, output do y[j] = y[j] + xi * w[base + j] end
		end
		if ctx and i % 16 == 0 then ctx:yieldIfNeeded() end
	end
	return y
end

local function layerNorm(x, weight, bias)
	local mean = 0
	for i = 1, #x do mean += x[i] end
	mean /= #x
	local variance = 0
	for i = 1, #x do
		local d = x[i] - mean
		variance += d * d
	end
	variance /= #x
	local scale = 1 / math.sqrt(variance + EPS)
	local y = table.create(#x, 0)
	for i = 1, #x do y[i] = (x[i] - mean) * scale * weight[i] + bias[i] end
	return y
end

local function mlp(x, layers, ctx)
	for i, layer in ipairs(layers) do
		x = linear(x, layer, ctx)
		if i < #layers then
			for j = 1, #x do x[j] = gelu(x[j]) end
		end
	end
	return x
end

local function row(flat, start, length)
	local out = table.create(length)
	for i = 1, length do out[i] = flat[start + i - 1] end
	return out
end

local function append(out, values)
	for i = 1, #values do out[#out + 1] = values[i] end
end

local function softmax(values)
	local maxValue = -math.huge
	for i = 1, #values do maxValue = math.max(maxValue, values[i]) end
	local total = 0
	for i = 1, #values do
		values[i] = math.exp(values[i] - maxValue)
		total += values[i]
	end
	if total == 0 then return values end
	for i = 1, #values do values[i] /= total end
	return values
end

local function applyProjection(x, weights, bias, ctx)
	return linear(x, { input = 128, output = 128, w = weights, b = bias }, ctx)
end

local function attention(q, kv, mask, layer, ctx)
	local q0 = copyArray(q)
	local qn = layerNorm(q, layer.q_norm_w, layer.q_norm_b)
	local active, kvn, kProjected, vProjected = {}, {}, {}, {}
	for i = 1, #kv do
		if not mask[i] then
			active[#active + 1] = i
			kvn[i] = layerNorm(kv[i], layer.kv_norm_w, layer.kv_norm_b)
		end
	end
	local qProjected = applyProjection(qn, layer.q_w, layer.q_b, ctx)
	for _, i in ipairs(active) do
		kProjected[i] = applyProjection(kvn[i], layer.k_w, layer.k_b, ctx)
		vProjected[i] = applyProjection(kvn[i], layer.v_w, layer.v_b, ctx)
	end
	local attended = table.create(128, 0)
	for head = 1, 4 do
		local scores = {}
		for n, token in ipairs(active) do
			local sum = 0
			for d = 1, 32 do
				local qIndex = (head - 1) * 32 + d
				sum = sum + qProjected[qIndex] * kProjected[token][qIndex]
			end
			scores[n] = sum / SQRT32
		end
		softmax(scores)
		for d = 1, 32 do
			local sum = 0
			for n, token in ipairs(active) do
				sum = sum + scores[n] * vProjected[token][(head - 1) * 32 + d]
			end
			attended[(head - 1) * 32 + d] = sum
		end
	end

	local projected = applyProjection(attended, layer.out_w, layer.out_b, ctx)
	local residual = table.create(128)
	for i = 1, 128 do residual[i] = q0[i] + projected[i] end
	local ff = layerNorm(residual, layer.qkv_norm_w, layer.qkv_norm_b)
	ff = linear(ff, { input = 128, output = 512, w = layer.mlp_w1, b = layer.mlp_b1 }, ctx)
	for i = 1, 512 do ff[i] = gelu(ff[i]) end
	ff = linear(ff, { input = 512, output = 128, w = layer.mlp_w2, b = layer.mlp_b2 }, ctx)
	for i = 1, 128 do residual[i] += ff[i] end
	return residual
end

local function argmax(values)
	local best, bestValue = 1, -math.huge
	for i = 1, #values do
		if values[i] > bestValue then best, bestValue = i, values[i] end
	end
	return best
end

local function makeActionTable()
	local actions = {}
	local throttleBins = { -1, 0, 0.5, 1 }
	local steerBins = { -1, -0.5, 0, 0.5, 1 }
	local torqueBins = { -1, -0.5, 0, 0.5, 1 }
	local function push(a) actions[#actions + 1] = a end
	for _, throttle in ipairs(throttleBins) do
		for _, steer in ipairs(steerBins) do
			for boost = 0, 1 do
				for handbrake = 0, 1 do
					if boost == 0 or throttle == 1 then
						push({ throttle, steer, 0, steer, 0, 0, boost, handbrake })
					end
				end
			end
		end
	end
	for _, pitch in ipairs(torqueBins) do
		for _, yaw in ipairs(torqueBins) do
			for _, roll in ipairs(torqueBins) do
				if not (pitch == 0 and roll == 0 and (yaw == -1 or yaw == -0.5 or yaw == 0 or yaw == 0.5 or yaw == 1)) then
					local magnitude = math.max(math.abs(pitch), math.abs(yaw), math.abs(roll))
					if magnitude >= 1 then
						for boost = 0, 1 do
							push({ boost, yaw, pitch, yaw, roll, 0, boost, 0 })
						end
					end
				end
			end
		end
	end

	for boost = 0, 1 do
		push({ boost, 0, 0, 0, 0, 1, boost, 1 })
	end
	for i = 0, 15 do
		local angle = i * math.pi / 8
		local pitch, roll = math.sin(angle), math.cos(angle)
		local magnitude = math.max(math.abs(pitch), math.abs(roll))
		pitch, roll = pitch / magnitude, roll / magnitude
		for boost = 0, 1 do
			push({ boost, 0, pitch, 0, roll, 1, boost, 1 })
		end
	end
	assert(#actions == 276, "Ripple action table must contain 276 actions")
	return actions
end

local ACTIONS = makeActionTable()

function Ripple.new(options)
	assert(options and options.model, "Ripple.new requires the generated v1.1 model module")
	assert(options.getLive, "Ripple.new requires getLive()")
	assert(options.stateOf, "Ripple.new requires stateOf(car)")
	local self = setmetatable({
		model = options.model,
		getLive = options.getLive,
		stateOf = options.stateOf,
		getPath = options.getPath or function() return {} end,
		decisionEvery = options.decisionEvery or 8,
		budget = options.budget or 0.0015,
		maxJobSeconds = options.maxJobSeconds or 0.20,
		action = { 0, 0, 0, 0, 0, 0, 0, 0 },
		nextDecision = 0,
		job = nil,
		jobStarted = 0,
		spent = 0,
		deadline = 0,
		queues = {},
		previous = {},
		players = {},
		boostTimers = table.create(34, 0),
	}, Ripple)
	for i = 1, 34 do self.boostTimers[i] = 0 end
	return self
end

function Ripple:yieldIfNeeded()
	if self.pauseFn then self.pauseFn() end
end

function Ripple:carKey(entry)
	return tostring(entry.index or entry.id or entry.car)
end

function Ripple:queueFor(entry)
	local key = self:carKey(entry)
	local q = self.queues[key]
	if not q then
		q = {}
		for i = 1, 6 do q[i] = zeroes(8) end
		self.queues[key] = q
	end
	return q
end

function Ripple:updateBoostTimers(live)
	for i = 1, 34 do
		local p = live.pads and live.pads[i]
		local active = p and (p.active == true or p.isActive == true or p.enabled == true)
		if active then self.boostTimers[i] = 0 else self.boostTimers[i] = math.max(self.boostTimers[i], 0.1) end
	end
end

local BOOST_LOCATIONS = {
	{0,-4240,70},{-1792,-4184,70},{1792,-4184,70},{-3072,-4096,73},{3072,-4096,73},
	{-940,-3308,70},{940,-3308,70},{0,-2816,70},{-3584,-2484,70},{3584,-2484,70},
	{-1788,-2300,70},{1788,-2300,70},{-2048,-1036,70},{0,-1024,70},{2048,-1036,70},
	{-3584,0,73},{-1024,0,70},{1024,0,70},{3584,0,73},{-2048,1036,70},
	{0,1024,70},{2048,1036,70},{-1788,2300,70},{1788,2300,70},
	{-3584,2484,70},{3584,2484,70},{0,2816,70},{-940,3310,70},{940,3308,70},
	{-3072,4096,73},{3072,4096,73},{-1792,4184,70},{1792,4184,70},{0,4240,70},
}

function Ripple:ballSlices(live)
	local ball = live.ball.body
	local current = ball.pos
	local path = self.getPath() or {}
	local slices = {}
	for i = 0, 5 do
		local p = current
		if i > 0 then
			local wanted = i
			local nearest, distance = nil, math.huge
			for _, point in ipairs(path) do
				local d = math.abs((point.t or 0) - wanted)
				if d < distance then nearest, distance = point, d end
			end
			if nearest then p = nearest.pos end
		end
		local v = ball.vel
		local av = ball.angVel
		slices[#slices + 1] = { pos = p, vel = v, angVel = av }
	end
	return slices
end

function Ripple:rawPlayers(live)
	local out = {}
	for _, entry in ipairs(live.cars or {}) do
		local st = self.stateOf(entry.car)
		local boost = st.boost or 0
		if boost > 2 then boost /= 100 end
		local q = self:queueFor(entry)
		local action = q[6]
		local key = self:carKey(entry)
		local last = self.previous[key] or { onGround = st.isOnGround }
		local airborne = not st.isOnGround
		local car = {
			entry = entry, state = st, boost = clamp(boost, 0, 2), queue = q,
			hasJump = airborne or not last.onGround,
			hasFlip = not st.hasDoubleJumped,
			boostTime = action[7] > 0 and math.min((last.boostTime or 0) + 4, 12) or 0,
			jumpTime = airborne and math.min((last.jumpTime or 0) + 4, 24) or 0,
			airTime = airborne and math.min((last.airTime or 0) + 4, 150) or 0,
			flipTime = st.isFlipping and math.min((last.flipTime or 0) + 4, 120) or 0,
			handbrake = action[8] > 0 and math.min((last.handbrake or 0) + 1 / 6, 1) or math.max((last.handbrake or 0) - 1 / 30, 0),
			flipDir = last.flipDir or { 0, 0 },
		}
		self.previous[key] = {
			onGround = st.isOnGround, boostTime = car.boostTime, jumpTime = car.jumpTime,
			airTime = car.airTime, flipTime = car.flipTime, handbrake = car.handbrake,
			flipDir = car.flipDir,
		}
		out[#out + 1] = car
	end
	return out
end

function Ripple:buildObservation(live)
	self:updateBoostTimers(live)
	local cars = self:rawPlayers(live)
	local me = live.me
	if not me then return nil end
	local meIndex
	for i, car in ipairs(cars) do if car.entry == me then meIndex = i break end end
	if not meIndex then return nil end
	local ordered = { cars[meIndex] }
	for i, car in ipairs(cars) do if i ~= meIndex then ordered[#ordered + 1] = car end end
	local origin = ordered[1].state
	local rot = origin.rot
	local ballSlices = self:ballSlices(live)
	local players = table.create(6 * 32, 0)
	local others = table.create(5 * 21, 0)
	local balls = table.create(6 * 9, 0)
	local actions = table.create(6 * 8, 0)
	local boosts = table.create(34 * 5, 0)
	local team = ordered[1].entry.team or 0

		local function playerRaw(car, target, isSelf)
			local st = car.state
			local relPos = sub3(st.pos, origin.pos)
			local relVel = sub3(st.vel, origin.vel)
			local p, v, av, fwd, up
			if isSelf then
				-- FIX: sa propre voiture en coordonnees du terrain (sinon position toujours 0,0,0)
				local function world(a) return { a.x, a.y, a.z } end
				p, v, av = world(st.pos), world(st.vel), world(st.angVel)
				fwd, up = world(st.rot.forward), world(st.rot.up)
			else
				p, v, av = local3(relPos, rot), local3(relVel, rot), local3(st.angVel, rot)
				fwd, up = local3(st.rot.forward, rot), local3(st.rot.up, rot)
			end
			local base = target
			put3(base, 1, vector.create(p[1], p[2], p[3]))
			put3(base, 4, vector.create(v[1], v[2], v[3]))
			put3(base, 7, vector.create(av[1], av[2], av[3]))
			put3(base, 10, vector.create(fwd[1], fwd[2], fwd[3]))
			put3(base, 13, vector.create(up[1], up[2], up[3]))
			base[16] = 2 * car.entry.team - 1
			base[17] = st.isDemoed and 3 or 0
			base[18] = st.isOnGround and 1 or 0
			base[19] = car.hasJump and 1 or 0
			base[20] = car.hasFlip and 1 or 0
			base[21] = car.boost
			base[22] = car.boostTime
			base[23] = car.jumpTime
			base[24] = car.airTime
			base[25] = car.flipTime
			base[26] = car.handbrake
			base[27], base[28] = car.flipDir[1], car.flipDir[2]
			base[29] = 0
			base[30] = (ballSlices[1].pos.x == 0 and ballSlices[1].pos.y == 0) and 1 or 0
			base[31], base[32] = 0, 0
		end

	local current = table.create(32, 0)
	playerRaw(ordered[1], current, true)
	for i = 1, 32 do current[i] = current[i] / ({2300,2300,2300,2300,2300,2300,6,6,6,1,1,1,1,1,1,1,3,1,1,1,1,12,24,150,120,1,1,1,1,1,1,1})[i] end
	for i = 1, 32 do players[i] = current[i] end

	for i = 2, 6 do
		local base = table.create(32, 0)
		if ordered[i] then playerRaw(ordered[i], base) end
		for j = 1, 32 do
			local div = ({2300,2300,2300,2300,2300,2300,6,6,6,1,1,1,1,1,1,1,3,1,1,1,1,12,24,150,120,1,1,1,1,1,1,1})[j]
			base[j] = base[j] / div
		end
		for j = 1, 21 do
			players[(i - 1) * 32 + j] = base[j]
			others[(i - 2) * 21 + j] = base[j]
		end
	end

	for i, slice in ipairs(ballSlices) do
		local p = local3(sub3(slice.pos, origin.pos), rot)
		local v = local3(sub3(slice.vel, origin.vel), rot)
		local av = local3(slice.angVel, rot)
		local at = (i - 1) * 9 + 1
		balls[at], balls[at+1], balls[at+2] = p[1]/2300, p[2]/2300, p[3]/2300
		balls[at+3], balls[at+4], balls[at+5] = v[1]/2300, v[2]/2300, v[3]/2300
		balls[at+6], balls[at+7], balls[at+8] = av[1]/6, av[2]/6, av[3]/6
	end

	local q = ordered[1].queue
	for step = 1, 6 do
		for j = 1, 8 do actions[(step - 1) * 8 + j] = q[7 - step][j] end -- FIX: la plus recente en premier
	end
	for i, loc in ipairs(BOOST_LOCATIONS) do
		local p = local3(sub3(vector.create(loc[1], loc[2], loc[3]), origin.pos), rot)
		local at = (i - 1) * 5 + 1
		boosts[at], boosts[at+1], boosts[at+2] = p[1]/2300, p[2]/2300, p[3]/2300
		boosts[at+3] = loc[3] > 72 and 1 or 0.12
		boosts[at+4] = self.boostTimers[i] / 10
	end

	if team == 1 then
		local invTeam = {-1,-1,1,-1,-1,1,-1,-1,1,-1,-1,1,-1,-1,1,-1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1}
		for i = 1, 32 do players[i] *= invTeam[i] end
		for i = 1, 5 do for j = 16, 21 do others[(i-1)*21+j] *= invTeam[j] end end
	end
	if players[1] < 0 then
		local invSide = {-1,1,1,-1,1,1,1,-1,-1,1,-1,1,1,-1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1}
		local invRel = {1,-1,1,1,-1,1,-1,1,-1,1,-1,1,1,-1,1,1,1,1,1,1,1}
		for i = 1, 32 do players[i] *= invSide[i] end
		for i = 1, 5 do for j = 1, 21 do others[(i-1)*21+j] *= invRel[j] end end
		local invBall = {1,-1,1,1,-1,1,-1,1,-1}
		for i = 1, 54 do balls[i] *= invBall[((i-1)%9)+1] end
		for i = 1, 34 do
			boosts[(i-1)*5+1] *= 1
			boosts[(i-1)*5+2] *= -1
			boosts[(i-1)*5+3] *= 1
		end
		for i = 1, #actions do actions[i] *= ({1,-1,1,-1,-1,1,1,1})[((i-1)%8)+1] end
		players[30] *= -1
		players[31] = 1
	end
	return { main = players, others = others, ball = balls, actions = actions, boosts = boosts }
end

function Ripple:forward(obs)
	local m = self.model
	local main = row(obs.main, 1, 30)
	local q = mlp(main, m.processors.main, self)
	local kv, mask = {}, {}
	for i = 1, 5 do
		local start = (i - 1) * 21 + 1
		local masked = obs.others[start + 15] == 0
		mask[#mask + 1] = masked
		if masked then
			kv[#kv + 1] = false
		else
			kv[#kv + 1] = mlp(row(obs.others, start, 21), m.processors.others, self)
		end
	end
	kv[#kv + 1] = mlp(obs.ball, m.processors.ball, self)
	mask[#mask + 1] = false
	kv[#kv + 1] = mlp(obs.actions, m.processors.actions, self)
	mask[#mask + 1] = false
	local boostTokens = {}
	for i = 1, 34 do boostTokens[i] = mlp(row(obs.boosts, (i - 1) * 5 + 1, 5), m.processors.boosts, self) end
	local boostMax = table.create(128, -math.huge)
	for i = 1, 34 do
		for j = 1, 128 do
			boostMax[j] = math.max(boostMax[j], boostTokens[i][j])
			if j % 32 == 0 then self:yieldIfNeeded() end
		end
	end
	kv[#kv + 1] = boostMax
	mask[#mask + 1] = false
	for _, layer in ipairs(m.layers) do q = attention(q, kv, mask, layer, self) end
	q = layerNorm(q, m.state_norm_w, m.state_norm_b)
	local logits = table.create(276, 0)
	for action = 1, 276 do
		local sum = 0
		for i = 1, 128 do
			sum += q[i] * m.action_embeddings[(i - 1) * 276 + action]
			if i % 32 == 0 then self:yieldIfNeeded() end
		end
		logits[action] = sum
		if action % 8 == 0 then self:yieldIfNeeded() end
	end
	if obs.main[31] > 0.5 then
		local reordered = table.create(276)
		for i = 1, 276 do reordered[i] = logits[m.invert_map[i] + 1] end
		logits = reordered
	end
	return argmax(logits), logits
end

function Ripple:pushAction(entry, action)
	local q = self:queueFor(entry)
	table.remove(q, 1)
	q[#q + 1] = copyArray(action)
end

Ripple.ACTIONS = ACTIONS

return Ripple
end)()

	local readf = buffer.readf32
	local ACTIONS = Ripple.ACTIONS
	local Brain = {Name = "Ripple", trackActions = true, Total = 1054740, tickSkip = 4} -- FIX: decide tous les 4 ticks
	local model, engine, liveNow
	local pathNow = {}
	local GROUPS = {"main", "others", "ball", "actions", "boosts"}
	local DIMS = {main = {{30, 128}, {128, 128}, {128, 128}, {128, 128}}, others = {{21, 128}, {128, 128}, {128, 128}, {128, 128}}, ball = {{54, 128}, {128, 128}, {128, 128}, {128, 128}}, actions = {{48, 128}, {128, 128}, {128, 128}, {128, 128}}, boosts = {{5, 32}, {32, 32}, {32, 32}, {32, 128}}}
	local LAYER_KEYS = {{"q_w", 16384}, {"k_w", 16384}, {"v_w", 16384}, {"q_b", 128}, {"k_b", 128}, {"v_b", 128}, {"out_w", 16384}, {"out_b", 128}, {"q_norm_w", 128}, {"q_norm_b", 128}, {"kv_norm_w", 128}, {"kv_norm_b", 128}, {"qkv_norm_w", 128}, {"qkv_norm_b", 128}, {"mlp_w1", 65536}, {"mlp_b1", 512}, {"mlp_w2", 65536}, {"mlp_b2", 128}}

	local function stateOf(car)
		local b = car.body
		return {
			pos = b.pos, vel = b.vel, angVel = b.angVel, rot = {forward = b.fwd, right = b.right, up = b.up},
			boost = car.boost, isOnGround = car.isOnGround, isFlipping = car.isFlipping,
			hasFlipped = car.hasFlipped, hasDoubleJumped = car.hasDoubleJumped, isDemoed = car.isDemoed,
		}
	end
	Brain.stateOf = stateOf

	local function b64decode(s)
		local map = {}
		local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		for i = 1, 64 do map[string.byte(chars, i)] = i - 1 end
		s = s:gsub("[^%w%+/=]", "")
		local n = #s
		local out = buffer.create(n // 4 * 3 + 3)
		local o = 0
		for i = 1, n, 4 do
			local a, b, c, d = string.byte(s, i, i + 3)
			local x = map[a] * 262144 + map[b] * 4096 + (map[c] or 0) * 64 + (map[d] or 0)
			buffer.writeu8(out, o, x // 65536) o = o + 1
			if c ~= 61 then buffer.writeu8(out, o, (x // 256) % 256) o = o + 1 end
			if d ~= 61 then buffer.writeu8(out, o, x % 256) o = o + 1 end
		end
		return out
	end

	function Brain.reset()
		if not model then return end
		engine = Ripple.new({
			model = model,
			getLive = function() return liveNow end,
			stateOf = stateOf,
			getPath = function() return pathNow end,
		})
	end

	function Brain.setModel(m)
		model = m
		Brain.reset()
	end

	function Brain.load(b64)
		local dec = (crypt and crypt.base64decode) or base64_decode
		local buf
		if dec then
			local ok, bytes = pcall(dec, b64)
			if ok and type(bytes) == "string" then buf = buffer.fromstring(bytes) end
		end
		if not buf then buf = b64decode(b64) end
		assert(buffer.len(buf) >= Brain.Total * 4, "Ripple weights file is too small or damaged")
		local off = 0
		local function take(n)
			local t = table.create(n, 0)
			for i = 1, n do
				t[i] = readf(buf, off)
				off = off + 4
			end
			return t
		end
		local m = {version = "v1.1", processors = {}, layers = {}, heads = 4, embedding_dim = 128, action_count = 276}
		for _, g in GROUPS do
			local list = {}
			for i, d in DIMS[g] do list[i] = {input = d[1], output = d[2], w = take(d[1] * d[2]), b = take(d[2])} end
			m.processors[g] = list
		end
		for li = 1, 4 do
			local L = {}
			for _, k in LAYER_KEYS do L[k[1]] = take(k[2]) end
			m.layers[li] = L
		end
		m.action_embeddings = take(35328)
		m.invert_map = take(276)
		m.state_norm_w = take(128)
		m.state_norm_b = take(128)
		assert(off == Brain.Total * 4, "Ripple weights layout mismatch")
		Brain.setModel(m)
		return Brain
	end

	function Brain.buildLive(w)
		if w.isMatch then
			local m = w.match
			local cars = {}
			for _, e in m.cars do
				if not e.vacant then table.insert(cars, e) end
			end
			local pl = m.pads
			local idx = w.prediction.localIndex
			return {cars = cars, ball = m.ball, pads = pl and (pl.pads or pl) or {}, tick = m.tick, me = idx and m.cars[idx]}
		end
		local me = {car = w.car, team = 0, index = 1}
		return {cars = {me}, ball = w.ball, pads = w.pads and w.pads.pads or {}, tick = w.tick, me = me}
	end

	function Brain.decide(w, prev, invert, beta, pause)
		if not engine then Brain.reset() end
		local live = Brain.buildLive(w)
		if not live or not live.me then return {action = prev, index = 1, confidence = 0, entities = 0} end
		liveNow = live
		pathNow = Brain.pathProvider and Brain.pathProvider(live) or {}
		engine.pauseFn = pause
		local obs = engine:buildObservation(live)
		if not obs then return {action = prev, index = 1, confidence = 0, entities = 0} end
		local idx, logits = engine:forward(obs)
		if beta and beta < 1 then idx = Nexto.pick(logits, beta) end
		local mx, sum = -math.huge, 0
		for i = 1, #logits do if logits[i] > mx then mx = logits[i] end end
		for i = 1, #logits do sum = sum + math.exp(logits[i] - mx) end
		local action = ACTIONS[idx]
		if Brain.trackActions then engine:pushAction(live.me, action) end
		return {action = action, index = idx, confidence = math.exp(logits[idx] - mx) / sum, entities = 0}
	end

	return Brain
end

end
MODULES['assist'] = function(...)
local TICK = 1 / 120
local PATH_STRIDE = 4
local A = {path = {}, live = nil}

local function stateOf(car)
	local b = car.body
	return {
		pos = b.pos, vel = b.vel, angVel = b.angVel, rot = {forward = b.fwd, right = b.right, up = b.up},
		boost = car.boost, isOnGround = car.isOnGround, isFlipping = car.isFlipping,
		hasFlipped = car.hasFlipped, hasDoubleJumped = car.hasDoubleJumped, isDemoed = car.isDemoed,
	}
end

local UP = vector.create(0, 0, 1)
local function clamp1(x) return math.clamp(x, -1, 1) end
local function flat(v) return vector.create(v.x, v.y, 0) end
local function angleTo(rot, dir)
	return math.atan2(vector.dot(dir, rot.right), vector.dot(dir, rot.forward))
end

local function now() return (A.live and A.live.tick or 0) * TICK end

local function orient(c, st, f)
	local rot, w = st.rot, st.angVel
	local eRoll = math.atan2(vector.dot(UP, rot.right), vector.dot(UP, rot.up))
	local ePitch = math.atan2(vector.dot(f, rot.up), vector.dot(f, rot.forward))
	local eYaw = math.atan2(vector.dot(f, rot.right), vector.dot(f, rot.forward))
	c.roll = clamp1(3 * eRoll + 0.6 * vector.dot(w, rot.forward))
	c.pitch = clamp1(3.5 * ePitch + 0.8 * vector.dot(w, rot.right))
	c.yaw = clamp1(3.5 * eYaw - 0.8 * vector.dot(w, rot.up))
end
local function recover(c, st, heading)
	local h = heading or flat(st.rot.forward)
	if vector.magnitude(h) < 1 then h = vector.create(0, 1, 0) end
	orient(c, st, vector.normalize(h))
end

local dodge
local function startDodge(st, target)
	if dodge or not st.isOnGround then return end
	local a = angleTo(st.rot, flat(target - st.pos))
	local p, y = -math.cos(a), math.sin(a)
	local m = math.max(math.abs(p), math.abs(y))
	dodge = { t0 = now(), pitch = p / m, yaw = y / m }
end
local function runDodge(c)
	if not dodge then return false end
	local dt = now() - dodge.t0
	if dt > 0.9 or dt < 0 then dodge = nil return false end
	c.pitch, c.yaw, c.roll = 0, 0, 0
	if dt < 0.08 then
		c.jump = true
	elseif dt < 0.13 then
		c.jump = false
	elseif dt < 0.2 then
		c.jump, c.pitch, c.yaw = true, dodge.pitch, dodge.yaw
	else
		c.jump, c.pitch, c.yaw = false, dodge.pitch, dodge.yaw
	end
	return true
end

local function nearBall(st, within)
	local b = A.path[math.max(1, math.floor(0.15 / (PATH_STRIDE * TICK)))]
	if not b or st.rot.up.z < 0.7 then return nil end
	local d = b.pos - (st.pos + st.vel * 0.15)
	if b.pos.z > 220 or math.abs(d.z) > 200 then return nil end
	local fwd, side = vector.dot(d, st.rot.forward), vector.dot(d, st.rot.right)
	if vector.magnitude(flat(d)) < within and fwd > -40 and math.abs(side) < 130 then return b.pos end
end

function A.drive(c, live, opts)
	local me = live.me
	if not me then return end
	A.live = live
	local st = stateOf(me.car)
	if opts.autoFlip and st.isOnGround and not dodge then
		local b = nearBall(st, opts.flipRange)
		if b then startDodge(st, b) end
	end
	local idleAir = math.abs(c.pitch) + math.abs(c.yaw) + math.abs(c.roll) < 0.1
	if opts.autoRecover and idleAir and not st.isOnGround and not st.isFlipping and not dodge then
		local v = flat(st.vel)
		recover(c, st, vector.magnitude(v) > 300 and v or nil)
	end
	runDodge(c)
end

function A.reset() dodge = nil end

return A

end
return (function(...)

local MODULES = ... or getgenv().NightlineModules
local VERSION = "1.2"
local SITE = getgenv().NightlineSite or "https://etherealhub.cc"
local DEV = getgenv().NightlineDev
local Http = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer

if getgenv().NightlineResearch then pcall(getgenv().NightlineResearch.unload) end
local App = {}
getgenv().NightlineResearch = App

local function folder(p) if not isfolder(p) then makefolder(p) end end
folder("Nightline") folder("Nightline/research") folder("Nightline/cache")

local function module(name)
	if MODULES and MODULES[name] then return MODULES[name] end
	return assert(loadstring(readfile("Nightline/src/" .. name .. ".lua"), "@" .. name))
end

local WOLVOT_URLS = {
	"https://raw.githubusercontent.com/milkagamestudio-png/Turbo-soccer/refs/heads/main/wolvot-v1.part1.txt",
	"https://raw.githubusercontent.com/milkagamestudio-png/Turbo-soccer/refs/heads/main/wolvot-v1.part2.txt",
}
local RIPPLE_URL = "https://raw.githubusercontent.com/milkagamestudio-png/Turbo-soccer/refs/heads/main/ripple-v1.txt"
local SCRIPT_URL = ""
local function weights(name)
	if DEV then return readfile("Nightline/build/" .. name .. "_weights.txt") end
	local path = "Nightline/cache/" .. name .. "-v1.txt"
	if isfile(path) then return readfile(path) end
	if name == "wolvot" then
		assert(WOLVOT_URLS[1] ~= "" and WOLVOT_URLS[2] ~= "", "Wolvot: mets wolvot-v1.txt dans workspace/Nightline/cache/ ou renseigne WOLVOT_URLS au debut du script")
		local data = game:HttpGet(WOLVOT_URLS[1]) .. game:HttpGet(WOLVOT_URLS[2])
		assert(#data > 40000000, "Wolvot: telechargement incomplet, verifie les deux liens de WOLVOT_URLS")
		writefile(path, data)
		return data
	end
	if name == "ripple" then
		assert(RIPPLE_URL ~= "", "Ripple: mets ripple-v1.txt dans workspace/Nightline/cache/ ou renseigne RIPPLE_URL au debut du script")
		local data = game:HttpGet(RIPPLE_URL)
		assert(#data > 1000000, "Ripple: telechargement impossible, verifie RIPPLE_URL")
		writefile(path, data)
		return data
	end

	local PARTS = {flyguy = 3}
	local data
	if PARTS[name] then
		local chunks = {}
		for i = 1, PARTS[name] do
			chunks[i] = game:HttpGet(("%s/research/turbo-soccer/%s-v1.part%d.txt"):format(SITE, name, i))
		end
		data = table.concat(chunks)
	else
		data = game:HttpGet(SITE .. "/research/turbo-soccer/" .. name .. "-v1.txt")
	end
	assert(#data > 100000, "Could not download the " .. name .. " weights")
	writefile(path, data)
	return data
end

local Library
do

	local src = game:HttpGet(MILKA_LIB_URL)
	if setthreadidentity then pcall(setthreadidentity, 8) end
	Library = assert(loadstring(src, "@Milka"))()
end
local Options, Toggles = Library.Options, Library.Toggles
local function say(t) Library:Notify({Title = "Milka", Description = t, Time = 5}) end

local Nexto = module("nexto")()
local Turbo = module("turbo")()
local Chaser = module("chaser")()
local okBP, BallPrediction = pcall(function() return require(RS.Shared.Sim.BallPrediction) end)
local ballPredViz = okBP and select(2, pcall(BallPrediction.new)) or nil
local ballPredAI = okBP and select(2, pcall(BallPrediction.new)) or nil
local okU, Units = pcall(function() return require(LP.PlayerScripts.Client.Units) end)
local okM, Motion = pcall(function() return require(LP.PlayerScripts.Client.Motion) end)
local vizPath = {}

local function buildLive(w)
	if w.isMatch then
		local m = w.match
		local cars = {}
		for _, e in m.cars do
			if not e.vacant then table.insert(cars, e) end
		end
		local pl = m.pads
		local idx = w.prediction.localIndex
		return {cars = cars, ball = m.ball, pads = pl and (pl.pads or pl) or {}, tick = m.tick, me = idx and m.cars[idx]}
	end
	local me = {car = w.car, team = 0, index = 1}
	return {cars = {me}, ball = w.ball, pads = w.pads and w.pads.pads or {}, tick = w.tick, me = me}
end

local function predictViz(live, seconds)
	table.clear(vizPath)
	if not ballPredViz then return end
	ballPredViz:run(live.ball, seconds, 4)
	for i = 2, #ballPredViz.points do
		table.insert(vizPath, {pos = ballPredViz.points[i], t = ballPredViz.times[i]})
	end
end

local function pathFor(live)
	local out = {}
	if not ballPredAI then return out end
	ballPredAI:run(live.ball, 5, 4)
	for i = 2, #ballPredAI.points do
		out[#out + 1] = {pos = ballPredAI.points[i], t = ballPredAI.times[i]}
	end
	return out
end

local Necto, Fly, Wolvot, Milka, Ripple
local BRAINS = {}
local BRAIN_NAMES = {"Milka", "flyguy", "Nexto", "Necto", "Ripple", "Ball chaser (scripted)"}
local function brain(name)
	if BRAINS[name] then return BRAINS[name] end
	if name == "Nexto" then
		say("Loading Nexto (first time downloads 2.4 MB)...")
		Nexto.load(weights("nexto"))
		BRAINS.Nexto = Nexto
	elseif name == "flyguy" then
		say("Loading flyguy (first time downloads 35 MB, then it is cached)...")
		Fly = Fly or module("flyguy")()(Nexto)
		Fly.load(weights("flyguy"))
		BRAINS.flyguy = Fly
	elseif name == "Necto" then
		say("Loading Necto...")
		Necto = Necto or module("necto")()(Nexto)
		Necto.load(weights("necto"))
		BRAINS.Necto = Necto
	elseif name == "Ripple" then
		say("Loading Ripple (first time downloads 5.6 MB)...")
		Ripple = Ripple or module("ripple")()(Nexto)
		Ripple.load(weights("ripple"))
		Ripple.pathProvider = pathFor
		Ripple.trackActions = Toggles.RippleMemory.Value
		BRAINS.Ripple = Ripple
	elseif name == "Wolvot" then
		say("Loading Wolvot (first time downloads 40 MB)...")
		Wolvot = Wolvot or module("wolvot")()(Nexto)
		Wolvot.load(weights("wolvot"))
		Wolvot.flipFix = Toggles.WolvotFlip.Value
		BRAINS.Wolvot = Wolvot
	elseif name == "Milka" then
		Milka = Milka or module("milka")()(Nexto)
		brain("Nexto")
		local ok, res = pcall(brain, "Wolvot")
		if ok then Milka.wolvot = res else say("Milka: Wolvot not loaded, Nexto flies alone (" .. tostring(res) .. ")") end
		Milka.airOn, Milka.height = Toggles.MilkaAir.Value, Options.MilkaHeight.Value
		BRAINS.Milka = Milka
	else
		BRAINS[name] = Chaser
	end
	return BRAINS[name]
end

local D = Turbo.driver({})
App.driver = D
local Assist = module("assist")()

local viewport = workspace.CurrentCamera.ViewportSize
local width, height = math.min(780, viewport.X - 40), math.min(520, viewport.Y - 60)
local Window = Library:CreateWindow({Title = "Milka", Footer = "Turbo Soccer | v" .. VERSION .. " | RightShift to hide",
	Center = true, AutoShow = true, Resizable = true, Size = UDim2.fromOffset(width, height), NotifySide = "Right", ShowCustomCursor = false})
local Tabs = {
	Drive = Window:AddTab("Drive", "zap"),
	Research = Window:AddTab("Research", "flask-conical"),
}

local drive = Tabs.Drive:AddGroupbox({Name = "AI driver", Side = "Left"})
drive:AddLabel("Pick an AI and let it drive in a supported physics world.", true)
local driveToggle = drive:AddToggle("AIDrive", {Text = "Let the AI drive", Default = false})
drive:AddLabel("Shortcut"):AddKeyPicker("AIDriveKey", {Default = "F", Mode = "Toggle", SyncToggleState = true, Text = "Let the AI drive"})
drive:AddDropdown("Brain", {Text = "AI", Values = BRAIN_NAMES, Default = "Milka", Multi = false,
	Tooltip = "flyguy: a network wired like a fruit fly brain, the strongest here. Nexto and Necto: famous Rocket League bots. Ball chaser: hand-written, for comparison."})
drive:AddSlider("Randomness", {Text = "Randomness", Default = 0, Min = 0, Max = 90, Rounding = 0, Suffix = "%",
	Tooltip = "0% always picks the action the AI likes best, like in its matches. Higher adds variety."})
drive:AddDropdown("Side", {Text = "Attack", Values = {"Orange goal (normal)", "Blue goal"}, Default = "Orange goal (normal)", Multi = false})
drive:AddToggle("RippleBot", {Text = "Ripple v1.1 (neural bot)", Default = false,
	Tooltip = "Selects Ripple and turns the AI on. Ripple v1.1 by Rolv-Arild (Ripple-RLBot), CC BY-NC-SA 4.0."}):AddKeyPicker("RippleBotKey", {Default = "N", SyncToggleState = true, Mode = "Toggle", Text = "Ripple"})
local statusLabel = drive:AddLabel("Off", true)

local think = Tabs.Drive:AddGroupbox({Name = "What it is thinking", Side = "Right"})
local actionLabel = think:AddLabel("Action: -", true)
local confLabel = think:AddLabel("Sure of it: -", true)
local lookLabel = think:AddLabel("Looking at: -", true)
think:AddToggle("ShowLines", {Text = "Show what it looks at", Default = true,
	Tooltip = "Draws lines from your car to the three things the AI pays most attention to."})
think:AddLabel("Nexto and Necto use attention: before every decision they score each object on the field (you, the ball, all 34 boost pads) and mostly look at the top few.", true)

local perf = Tabs.Drive:AddGroupbox({Name = "Speed", Side = "Right"})
perf:AddSlider("Budget", {Text = "Work per frame", Default = 8, Min = 2, Max = 40, Rounding = 0, Suffix = " ms",
	Tooltip = "The least work done per frame. Each Nexto decision is about 13 ms of Luau (Necto 10). It is split across frames so the game stays smooth."})
perf:AddToggle("AutoBudget", {Text = "On-time reactions", Default = true,
	Tooltip = "Spends more of each frame when needed so every decision is ready within 1/15 s, the reaction time the AIs were trained with. Late decisions are why they get faked and miss aerials. Costs some FPS on slow PCs."})
perf:AddToggle("Kickoffs", {Text = "Nexto speed-flip kickoffs (matches)", Default = true,
	Tooltip = "Nexto's own scripted kickoff from its RLBot version."})
perf:AddToggle("Lockstep", {Text = "Wait for the AI (slow motion)", Default = true,
	Tooltip = "The game pauses until each decision is ready, so the AI plays exactly as it was trained. flyguy needs this: at full speed it only gets a quarter of its decisions in and plays badly."})
perf:AddToggle("MilkaAir", {Text = "Milka: Wolvot in the air", Default = true,
	Tooltip = "Milka drives like Nexto and hands the controls to Wolvot for aerials. Off = pure Nexto."})
perf:AddSlider("MilkaHeight", {Text = "Milka: aerial height", Default = 550, Min = 300, Max = 1200, Rounding = 0, Suffix = " uu",
	Tooltip = "Wolvot takes over when the ball is higher than this and close. Raise it to use Wolvot less."})
perf:AddToggle("WolvotFlip", {Text = "Wolvot: flip pitch fix", Default = false,
	Tooltip = "Wolvot's own bot flips the pitch of ground jumps that have a flip direction. Only try it if Wolvot's flips look backwards."})
perf:AddToggle("RippleMemory", {Text = "Ripple: remember its last actions", Default = true,
	Tooltip = "Ripple's input includes its last 6 actions. Off feeds it zeros instead (what the original Catware port did)."})
local perfLabel = perf:AddLabel("-", true)

local assist = Tabs.Drive:AddGroupbox({Name = "Assists", Side = "Left"})
assist:AddLabel("Used when you drive yourself.", true)
assist:AddToggle("AutoFlip", {Text = "Auto flip into ball", Default = false, Tooltip = "Front/diagonal dodge when the ball is about to reach you"})
assist:AddSlider("FlipRange", {Text = "Flip range (uu)", Default = 240, Min = 150, Max = 450, Rounding = 0})
assist:AddToggle("AutoRecover", {Text = "Auto air recovery", Default = false, Tooltip = "Lands you on wheels when you're not touching air controls"})

local vis = Tabs.Drive:AddGroupbox({Name = "Visuals", Side = "Left"})
vis:AddToggle("BallPath", {Text = "Ball prediction path", Default = true})
vis:AddColorPicker("PathColor", {Text = "Path color", Default = Color3.fromRGB(255, 220, 60)})
vis:AddSlider("PathSeconds", {Text = "Prediction seconds", Default = 2, Min = 1, Max = 6, Rounding = 1})
vis:AddToggle("BoostESP", {Text = "Boost amount over cars", Default = true})

local AUTOLOAD_FLAG = "Nightline/autoload"
local menu = Tabs.Drive:AddGroupbox({Name = "Menu", Side = "Right"})
menu:AddToggle("AutoLoad", {Text = "Auto-load after teleport", Default = isfile(AUTOLOAD_FLAG),
	Tooltip = "Re-runs this script when you teleport to another Turbo Soccer server. Needs SCRIPT_URL at the top of the script."})

local run = Tabs.Research:AddGroupbox({Name = "This run", Side = "Left"})
local runLabel = run:AddLabel("No data yet. Turn the AI on.", true)
run:AddButton({Text = "Start a new run", Func = function() D.resetStats() say("Stats cleared") end})
local function saveRun(tag)
	local s = D.summary()
	if not s then say("Nothing to save yet") return end
	s.events = D.stats.events
	s.version, s.placeVersion, s.savedAt = VERSION, game.PlaceVersion, os.time()
	local fname = ("Nightline/research/%s_%s_%d.json"):format(tag or "run", s.brain:gsub("%W", ""), os.time())
	writefile(fname, Http:JSONEncode(s))
	return fname
end
run:AddButton({Text = "Save run to file", Func = function() local n = saveRun() if n then say("Saved " .. n) end end})
run:AddButton({Text = "Copy summary", Func = function()
	local s = D.summary()
	if s and setclipboard then s.events = nil setclipboard(Http:JSONEncode(s)) say("Copied") end
end})

local bench = Tabs.Research:AddGroupbox({Name = "Benchmark", Side = "Right"})
bench:AddLabel("Lets each AI drive for the same time, one after another, and saves a report you can compare.", true)
bench:AddSlider("BenchSecs", {Text = "Time per AI", Default = 120, Min = 30, Max = 600, Rounding = 0, Suffix = " s"})
local benchLabel = bench:AddLabel("Not running", true)
local benching = false
bench:AddButton({Text = "Run benchmark", Primary = true, Func = function()
	if benching then benching = false return end
	benching = true
	task.spawn(function()
		local report, keep = {}, Options.Brain.Value
		for _, name in BRAIN_NAMES do
			if not benching then break end
			Options.Brain:SetValue(name)
			D.resetStats()
			Toggles.AIDrive:SetValue(true)
			local secs = Options.BenchSecs.Value
			while benching and D.stats.ticks < secs * 120 do
				if not D.on then benching = false break end
				benchLabel:SetText(("%s: %d / %d s"):format(name, D.stats.ticks // 120, secs))
				task.wait(0.5)
			end
			local s = D.summary()
			if s then s.events = D.stats.events table.insert(report, s) end
			Toggles.AIDrive:SetValue(false)
			task.wait(1)
		end
		Options.Brain:SetValue(keep)
		if #report > 0 then
			local file = ("Nightline/research/benchmark_%d.json"):format(os.time())
			writefile(file, Http:JSONEncode({version = VERSION, placeVersion = game.PlaceVersion, trials = report}))
			local out = {}
			for _, s in report do table.insert(out, ("%s: %d goals, %d shots, %d touches"):format(s.brain, s.goals, s.shots, s.touches)) end
			benchLabel:SetText(table.concat(out, "\n") .. "\nSaved " .. file)
			say("Benchmark done")
		else
			benchLabel:SetText("Stopped")
		end
		benching = false
	end)
end})

local assistOpts = {autoFlip = false, flipRange = 240, autoRecover = false}
local function assistDrive(ctrl, w)
	if not w.isMatch and okM and Motion.atMenu and Motion.atMenu() then return end
	local live = buildLive(w)
	if live and live.me then Assist.drive(ctrl, live, assistOpts) end
end

local function applyOptions()
	D.beta = 1 - (Options.Randomness.Value / 100)
	D.offlineInvert = Options.Side.Value == "Blue goal"
	if not D.matchMode then D.invert = D.offlineInvert end
	D.budget = Options.Budget.Value / 1000
	D.lockstep = Toggles.Lockstep.Value
	D.autoBudget = Toggles.AutoBudget.Value
	D.kickoffs = Toggles.Kickoffs.Value
	if BRAINS.Wolvot then BRAINS.Wolvot.flipFix = Toggles.WolvotFlip.Value end
	if BRAINS.Milka then BRAINS.Milka.airOn, BRAINS.Milka.height = Toggles.MilkaAir.Value, Options.MilkaHeight.Value end
	if BRAINS.Ripple then BRAINS.Ripple.trackActions = Toggles.RippleMemory.Value end
	assistOpts.autoFlip, assistOpts.flipRange, assistOpts.autoRecover = Toggles.AutoFlip.Value, Options.FlipRange.Value, Toggles.AutoRecover.Value
	D.assist = (assistOpts.autoFlip or assistOpts.autoRecover) and assistDrive or nil
	D.assistWanted = assistOpts.autoFlip or assistOpts.autoRecover or Toggles.BallPath.Value or Toggles.BoostESP.Value
	if D.assistWanted and not D.world() then task.spawn(function() pcall(D.attach) end) end
end
for _, k in {"Lockstep", "AutoBudget", "Kickoffs", "WolvotFlip", "MilkaAir", "RippleMemory", "AutoFlip", "AutoRecover", "BallPath", "BoostESP"} do Toggles[k]:OnChanged(applyOptions) end
for _, k in {"Randomness", "Side", "Budget", "MilkaHeight", "FlipRange"} do Options[k]:OnChanged(applyOptions) end
applyOptions()

Options.Brain:OnChanged(function(v)
	local ok, b = pcall(brain, v)
	if not ok then say("Could not load " .. tostring(v) .. ": " .. tostring(b)) return end
	D.setBrain(b)
	D.resetStats()
end)

Toggles.RippleBot:OnChanged(function(v)
	if v then
		Options.Brain:SetValue("Ripple")
		Toggles.AIDrive:SetValue(true)
	elseif Options.Brain.Value == "Ripple" then
		Toggles.AIDrive:SetValue(false)
	end
end)

driveToggle:OnChanged(function(v)
	if not v and Toggles.RippleBot.Value then Toggles.RippleBot:SetValue(false) end
	if not v then D.setOn(false) return end
	if not D.brain then
		local ok, b = pcall(brain, Options.Brain.Value)
		if not ok then say(tostring(b)) Toggles.AIDrive:SetValue(false) return end
		D.setBrain(b)
	end
	local ok, why = D.setOn(true)
	if not ok then say(why) task.defer(function() Toggles.AIDrive:SetValue(false) end) end
end)

local SAY = {[1] = "forward", [-1] = "reverse"}
local function describe(a, onGround)
	local parts = {}
	if a[7] > 0 then table.insert(parts, "boost") elseif SAY[a[1]] then table.insert(parts, SAY[a[1]]) end
	if onGround then
		if a[2] ~= 0 then table.insert(parts, a[2] > 0 and "turn right" or "turn left") end
	else
		if a[3] ~= 0 then table.insert(parts, a[3] > 0 and "nose down" or "nose up") end
		if a[4] ~= 0 then table.insert(parts, a[4] > 0 and "yaw right" or "yaw left") end
		if a[5] ~= 0 then table.insert(parts, a[5] > 0 and "roll right" or "roll left") end
	end
	if a[6] > 0 then table.insert(parts, onGround and "jump" or "flip / jump") end
	if a[8] > 0 then table.insert(parts, "powerslide") end
	return #parts > 0 and table.concat(parts, ", ") or "coast"
end

local lines = {}
local hasDrawing = typeof(Drawing) == "table" or type(Drawing) == "table"
if hasDrawing then
	for i = 1, 3 do
		local l = Drawing.new("Line")
		l.Thickness, l.Visible = 3 - (i - 1) * 0.8, false
		l.Color = Color3.fromRGB(255, 255, 255)
		l.Transparency = 1 - (i - 1) * 0.25
		lines[i] = l
	end
end

local function studs(v) return Vector3.new(v.X / 10, v.Z / 10, v.Y / 10) end
local function entityPos(w, name)
	if name == "you" then return w.car.body.pos end
	if name == "ball" then return w.ball.body.pos end
	if name == "opponent" or name == "teammate" then
		local list = w[name == "opponent" and "opponents" or "teammates"]
		local c = list and list[1]
		return c and c.body.pos
	end
	local i = tonumber(name:match("(%d+)$"))
	local p = i and w.pads.pads[i]
	return p and p.pos
end

local top = {}
local function topAttention(res)
	table.clear(top)
	if not (res and res.attn and res.names) then return top end
	for j, n in res.names do if n ~= "you" then table.insert(top, {n, res.attn[j]}) end end
	table.sort(top, function(a, b) return a[2] > b[2] end)
	return top
end

local renderConn = RunService.RenderStepped:Connect(function()
	local w, res = D.world(), D.last
	local show = hasDrawing and D.on and Toggles.ShowLines.Value and w and res and res.names
	local cam = workspace.CurrentCamera
	for i = 1, #lines do
		local l, t = lines[i], show and top[i]
		local p = t and entityPos(w, t[1])
		if p then
			local a, onA = cam:WorldToViewportPoint(studs(w.car.body.pos))
			local b, onB = cam:WorldToViewportPoint(studs(p))
			l.From, l.To, l.Visible = Vector2.new(a.X, a.Y), Vector2.new(b.X, b.Y), (onA or onB) and a.Z > 0 and b.Z > 0
		else
			l.Visible = false
		end
	end
end)

local vlines, vtexts = {}, {}
local landing = hasDrawing and Drawing.new("Circle") or nil
if landing then landing.Thickness, landing.NumSides, landing.Filled = 2, 24, false end
local function worldToScreen(v)
	local pos = (okU and Units and Units.pos) and Units.pos(v) or studs(v)
	local s, on = workspace.CurrentCamera:WorldToViewportPoint(pos)
	return Vector2.new(s.X, s.Y), on and s.Z > 0
end
local function vline(i)
	local l = vlines[i]
	if not l then l = Drawing.new("Line") l.Thickness = 2 vlines[i] = l end
	return l
end
local function vtext(i)
	local t = vtexts[i]
	if not t then t = Drawing.new("Text") t.Size, t.Center, t.Outline = 16, true, true vtexts[i] = t end
	return t
end
local vframe = 0
local function visuals()
	if not hasDrawing then return end
	local w = D.world()
	local live = w and buildLive(w)
	if live and not w.isMatch and okM and Motion.atMenu and Motion.atMenu() then live = nil end
	if landing then landing.Visible = false end
	local n, m = 0, 0
	if live and live.ball then
		vframe = vframe + 1
		local wantPath = Toggles.BallPath.Value or Toggles.AutoFlip.Value
		if wantPath then
			if vframe % 2 == 0 or #vizPath == 0 then predictViz(live, Options.PathSeconds.Value) end
		else
			table.clear(vizPath)
		end
		Assist.path = vizPath
		if Toggles.BallPath.Value and #vizPath > 1 then
			local col = Options.PathColor.Value
			local prev, prevOn = worldToScreen(live.ball.body.pos)
			for _, pt in vizPath do
				local s, on = worldToScreen(pt.pos)
				if on and prevOn then
					n = n + 1
					local l = vline(n)
					l.From, l.To, l.Color, l.Visible = prev, s, col, true
				end
				prev, prevOn = s, on
			end
			if landing then
				for _, pt in vizPath do
					if pt.pos.z < 110 then
						local s, on = worldToScreen(pt.pos)
						if on then landing.Position, landing.Radius, landing.Color, landing.Visible = s, 12, col, true end
						break
					end
				end
			end
		end
		if Toggles.BoostESP.Value then
			local me = live.me
			for _, e in live.cars do
				if e ~= me and not e.car.isDemoed then
					local s, on = worldToScreen(e.car.body.pos + vector.create(0, 0, 90))
					if on then
						m = m + 1
						local t = vtext(m)
						t.Text = string.format("%d", math.floor(e.car.boost))
						t.Color = (me and e.team == me.team) and Color3.fromRGB(90, 170, 255) or Color3.fromRGB(255, 110, 60)
						t.Position, t.Visible = s, true
					end
				end
			end
		end
	end
	for i = n + 1, #vlines do vlines[i].Visible = false end
	for i = m + 1, #vtexts do vtexts[i].Visible = false end
end
local visConn = RunService.RenderStepped:Connect(function()
	local ok, err = pcall(visuals)
	if not ok then warn("[Milka] visuals: " .. tostring(err)) end
end)

local tpConn = LP.OnTeleport:Connect(function(state)
	if state == Enum.TeleportState.Started and Toggles.AutoLoad.Value and not App.queued and SCRIPT_URL ~= "" and queue_on_teleport then
		App.queued = true
		queue_on_teleport('if not game:IsLoaded() then game.Loaded:Wait() end loadstring(game:HttpGet("' .. SCRIPT_URL .. '"))()')
	end
end)
Toggles.AutoLoad:OnChanged(function(on)
	if on then
		if SCRIPT_URL == "" then
			say("Set SCRIPT_URL at the top of the script to use auto-load")
			task.defer(function() Toggles.AutoLoad:SetValue(false) end)
			return
		end
		folder("Nightline")
		writefile(AUTOLOAD_FLAG, "1")
	elseif isfile(AUTOLOAD_FLAG) then
		delfile(AUTOLOAD_FLAG)
	end
end)

D.onDecision = function() topAttention(D.last) end

local alive = true
task.spawn(function()
	while alive do
		task.wait(0.25)
		local res, w = D.last, D.world()
		if D.on then
			if D.waiting then
				statusLabel:SetText("On, waiting for the next match or Free Play")
			elseif D.matchMode then
				statusLabel:SetText(("Driving with %s | match, %s team"):format(D.brain.Name, D.invert and "orange" or "blue"))
			else
				statusLabel:SetText(("Driving with %s | mode: %s"):format(D.brain.Name, Turbo.mode()))
			end
		else
			local mode = Turbo.mode()
			statusLabel:SetText("Off | mode: " .. (mode ~= "" and mode or "-"))
		end
		if res and w then
			actionLabel:SetText("Action: " .. describe(res.action, w.car.isOnGround) .. (res.source and ("  [" .. res.source .. "]") or ""))
			confLabel:SetText(("Sure of it: %d%%"):format(math.floor((res.confidence or 0) * 100 + 0.5)))
			if #top > 0 then
				local parts = {}
				for i = 1, math.min(3, #top) do table.insert(parts, ("%s %d%%"):format(top[i][1], math.floor(top[i][2] * 100 + 0.5))) end
				lookLabel:SetText("Looking at: " .. table.concat(parts, ", "))
			elseif res.firing then
				lookLabel:SetText(("Fly neurons firing: %d of 102,367 (%d connections used)"):format(res.firing, res.steps or 0))
			else
				lookLabel:SetText("Looking at: (this AI has no attention, it is hand-written)")
			end
		end
		local s = D.summary()
		if s then
			perfLabel:SetText(("%.0f ms per decision, %.1f decisions a second, reacts %.0f ms after it looks"):format(s.inferMsAvg, s.decisionsPerSec, s.latencyMsAvg))
			runLabel:SetText(("%s, %d s of play\nGoals: %d   Shots: %d   Touches: %d\nTouches a minute: %.1f\nAverage speed: %.0f   Average distance to ball: %.0f\nIn the air: %.0f%%   Boosting: %.0f%%   Supersonic: %.0f%%"):format(
				s.brain, s.seconds, s.goals, s.shots, s.touches, s.touchesPerMin, s.avgSpeed, s.avgBallDist, s.airPct, s.boostPct, s.supersonicPct))
		end
	end
end)

function App.unload()
	alive = false
	benching = false
	pcall(function() renderConn:Disconnect() end)
	pcall(function() visConn:Disconnect() end)
	pcall(function() tpConn:Disconnect() end)
	for _, d in vlines do pcall(function() d:Remove() end) end
	for _, d in vtexts do pcall(function() d:Remove() end) end
	if landing then pcall(function() landing:Remove() end) end
	D.assist, D.assistWanted = nil, false
	for _, l in lines do pcall(function() l:Remove() end) end
	pcall(D.destroy)
	if getgenv().NightlineResearch == App then getgenv().NightlineResearch = nil end
end
Library:OnUnload(App.unload)

say("Ready. Enter a supported physics world and press F to let the AI drive.")

end)(MODULES)

-- Analytical damped spring engine, auto-sleeping frame loops, and anti-blur temporary CanvasGroup fades.
-- Zero TweenService. Single shared RenderStepped loop that disconnects completely when all springs rest.

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local _getThreadId = typeof(getthreadidentity) == "function" and getthreadidentity or nil
local _setThreadId = typeof(setthreadidentity) == "function" and setthreadidentity or nil
local _execIdentity = (function()
	if _getThreadId then
		local ok, id = pcall(_getThreadId)
		if ok and type(id) == "number" and id >= 2 then
			return id
		end
	end
	return 8
end)()

local function restoreIdentity()
	if _setThreadId then
		pcall(_setThreadId, _execIdentity)
	end
end

local MAX_DT = 1 / 15

local Motion = {
	reduced = false,
}

Motion.Preset = {
	Snappy = { speed = 7.2, damping = 0.86 }, -- hover, press, toggles, pills
	Smooth = { speed = 5.2, damping = 1.0 }, -- layout sizes, expanders, sidebar, drawers (never overshoots)
	Bouncy = { speed = 5.6, damping = 0.72 }, -- tactile knobs, popovers, icon flips
	Window = { speed = 4.2, damping = 0.86 }, -- window open, morph to pill, restore
	Theme = { speed = 3.8, damping = 1.0 }, -- animated theme transitions
	Chase = { speed = 3.2, damping = 1.0 }, -- smooth scrolling / chase
}

-- Direct shorthand aliases for compatibility with Creator.Tween(..., Creator.Motion.Fast / Smooth / etc.)
Motion.Fast = { speed = 8.4, damping = 1.0 }
Motion.Smooth = Motion.Preset.Smooth
Motion.Snappy = Motion.Preset.Snappy
Motion.Spring = Motion.Preset.Bouncy
Motion.Entrance = { speed = 5.0, damping = 0.90 }
Motion.Exit = { speed = 7.8, damping = 1.0 }

local TYPES = {
	number = {
		function(v)
			return { v }
		end,
		function(n)
			return n[1]
		end,
		0.0015,
	},
	UDim2 = {
		function(v)
			return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
		end,
		function(n)
			return UDim2.new(n[1], math.round(n[2]), n[3], math.round(n[4]))
		end,
		0.015,
	},
	UDim = {
		function(v)
			return { v.Scale, v.Offset }
		end,
		function(n)
			return UDim.new(n[1], math.round(n[2]))
		end,
		0.015,
	},
	Vector2 = {
		function(v)
			return { v.X, v.Y }
		end,
		function(n)
			return Vector2.new(n[1], n[2])
		end,
		0.004,
	},
	Color3 = {
		function(v)
			return { v.R, v.G, v.B }
		end,
		function(n)
			return Color3.new(math.clamp(n[1], 0, 1), math.clamp(n[2], 0, 1), math.clamp(n[3], 0, 1))
		end,
		0.0025,
	},
}

local springs = {} -- [instance] = { [property] = spring }
local loops = {} -- [key] = { instance = Instance?, callback = fn }
local connection = nil

local function isReduced()
	if Motion.reduced then
		return true
	end
	local ok, flag = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and flag == true
end
Motion.isReduced = isReduced

local TWO_PI = 2 * math.pi

local function getProp(inst, prop)
	return inst[prop]
end

local function setProp(inst, prop, val)
	inst[prop] = val
end

-- Reusable scratch buffers so step(dt) does ZERO table or closure allocations per frame!
local instBuf = {}
local propBuf = {}
local loopKeyBuf = {}
local loopEntryBuf = {}

-- Closed-form analytical solution of a damped harmonic oscillator.
-- 30 FPS and 240 FPS land on the exact same trajectory and no stiffness can blow up.
-- Hoists exp/cos/sin outside the component loop (3x-4x faster for Color3 and UDim2 springs!).
local function advance(spring, dt)
	local w = spring.w
	local z = spring.damping
	local mode = spring.mode
	local now = spring.now
	local vel = spring.velocity
	local goal = spring.goal
	local rest = spring.rest
	local invW = spring.invW
	local settled = true

	if mode == 0 then
		local wd = spring.wd
		local invWd = spring.invWd
		local decay = math.exp(-z * w * dt)
		local c = math.cos(wd * dt)
		local s = math.sin(wd * dt)
		local zw = z * w
		local ww = w * w
		for i = 1, #now do
			local d = now[i] - goal[i]
			local v = vel[i]
			local nextD = decay * (d * c + ((v + zw * d) * invWd) * s)
			local nextV = decay * (v * c - ((zw * v + ww * d) * invWd) * s)
			now[i] = goal[i] + nextD
			vel[i] = nextV
			if math.abs(nextD) > rest or math.abs(nextV) * invW > rest then
				settled = false
			end
		end
	elseif mode == 1 then
		local decay = math.exp(-w * dt)
		for i = 1, #now do
			local d = now[i] - goal[i]
			local v = vel[i]
			local b = v + w * d
			local nextD = decay * (d + b * dt)
			local nextV = decay * (v - w * b * dt)
			now[i] = goal[i] + nextD
			vel[i] = nextV
			if math.abs(nextD) > rest or math.abs(nextV) * invW > rest then
				settled = false
			end
		end
	else
		local r1 = spring.r1
		local r2 = spring.r2
		local invR21 = spring.invR21
		local e1 = math.exp(r1 * dt)
		local e2 = math.exp(r2 * dt)
		for i = 1, #now do
			local d = now[i] - goal[i]
			local v = vel[i]
			local b = (v - r1 * d) * invR21
			local a = d - b
			local nextD = a * e1 + b * e2
			local nextV = a * r1 * e1 + b * r2 * e2
			now[i] = goal[i] + nextD
			vel[i] = nextV
			if math.abs(nextD) > rest or math.abs(nextV) * invW > rest then
				settled = false
			end
		end
	end

	return settled
end

local function finishGroup(spring)
	local group = spring.group
	if group then
		group.left -= 1
		if group.left == 0 and not group.replaced and group.done then
			task.spawn(group.done)
		end
	end
end

local function disconnectIfIdle()
	if connection and next(springs) == nil and next(loops) == nil then
		connection:Disconnect()
		connection = nil
	end
end

local function step(dt)
	dt = math.min(dt, MAX_DT)

	-- Snapshot keys into reusable scratch buffers (zero per-frame GC allocations)
	local instCount = 0
	for inst in next, springs do
		instCount += 1
		instBuf[instCount] = inst
	end

	if instCount > 0 then
		restoreIdentity()
	end

	for i = 1, instCount do
		local instance = instBuf[i]
		instBuf[i] = nil
		local props = springs[instance]
		if props then
			local deadInstance = false
			if typeof(instance) == "Instance" then
				local okP, par = pcall(getProp, instance, "Parent")
				deadInstance = (not okP) or (par == nil)
			end
			if deadInstance and not props._allowOrphan then
				springs[instance] = nil
			else
				local propCount = 0
				for prop in next, props do
					if prop ~= "_allowOrphan" then
						propCount += 1
						propBuf[propCount] = prop
					end
				end
				for j = 1, propCount do
					local property = propBuf[j]
					propBuf[j] = nil
					local spring = props[property]
					if spring then
						if advance(spring, dt) then
							props[property] = nil
							pcall(setProp, instance, property, spring.target)
							finishGroup(spring)
						else
							pcall(setProp, instance, property, spring.build(spring.now))
						end
					end
				end
				local hasAny = false
				for k in next, props do
					if k ~= "_allowOrphan" then
						hasAny = true
						break
					end
				end
				if not hasAny then
					springs[instance] = nil
				end
			end
		end
	end

	local loopCount = 0
	for key, entry in next, loops do
		loopCount += 1
		loopKeyBuf[loopCount] = key
		loopEntryBuf[loopCount] = entry
	end
	if loopCount > 0 then
		local nowClock = os.clock()
		for i = 1, loopCount do
			local key = loopKeyBuf[i]
			local entry = loopEntryBuf[i]
			loopKeyBuf[i] = nil
			loopEntryBuf[i] = nil
			if loops[key] == entry then
				if entry.instance and entry.instance.Parent == nil then
					loops[key] = nil
				else
					local ok = pcall(entry.callback, dt, nowClock)
					if not ok then
						loops[key] = nil
					end
				end
			end
		end
	end

	disconnectIfIdle()
end

local function ensureRunning()
	if not connection then
		local sig = RunService:IsClient() and RunService.RenderStepped or RunService.Heartbeat
		connection = sig:Connect(step)
	end
end

local function replace(instance, property)
	local props = springs[instance]
	local existing = props and props[property]
	if existing then
		if existing.group then
			existing.group.replaced = true
		end
		props[property] = nil
		local hasAny = false
		for k in next, props do
			if k ~= "_allowOrphan" then
				hasAny = true
				break
			end
		end
		if not hasAny then
			springs[instance] = nil
		end
	end
	return existing
end

-- Immediately sets properties and cancels any running spring on them.
function Motion.set(instance, goals)
	if not instance then
		return
	end
	restoreIdentity()
	for property, value in next, goals do
		replace(instance, property)
		pcall(setProp, instance, property, value)
	end
	disconnectIfIdle()
end

-- Cancels all active springs on an instance without snapping.
function Motion.cancel(instance)
	if not instance then
		return
	end
	local props = springs[instance]
	if props then
		for k, sp in next, props do
			if k ~= "_allowOrphan" and sp.group then
				sp.group.replaced = true
			end
		end
		springs[instance] = nil
	end
	disconnectIfIdle()
end

-- Animates properties on `instance` using an analytical damped spring.
-- Accepts either (instance, goals, speed, damping, done) or (instance, goals, presetTable, done).
function Motion.spring(instance, goals, speedOrPreset, dampingOrDone, maybeDone)
	if not instance or not goals then
		return
	end
	restoreIdentity()

	local speed, damping, done
	if type(speedOrPreset) == "table" then
		speed = speedOrPreset.speed or 5.2
		damping = speedOrPreset.damping or 1.0
		done = dampingOrDone
	else
		speed = speedOrPreset or 5.2
		damping = dampingOrDone or 1.0
		done = maybeDone
	end

	if isReduced() then
		Motion.set(instance, goals)
		if done then
			task.spawn(done)
		end
		return
	end

	local count = 0
	for _ in next, goals do
		count += 1
	end
	if count == 0 then
		if done then
			task.spawn(done)
		end
		return
	end

	local group = { left = count, done = done }
	local startedAny = false
	local w = speed * TWO_PI
	local invW = 1 / w
	local mode = damping < 0.9999 and 0 or (damping < 1.0001 and 1 or 2)
	local wd = mode == 0 and (w * math.sqrt(1 - damping * damping)) or 0
	local invWd = mode == 0 and (1 / wd) or 0
	local r1, r2, invR21 = 0, 0, 0
	if mode == 2 then
		local r = w * math.sqrt(damping * damping - 1)
		r1, r2 = -damping * w + r, -damping * w - r
		invR21 = 1 / (r2 - r1)
	end

	for property, target in next, goals do
		local kind = TYPES[typeof(target)]
		if kind then
			local previous = replace(instance, property)
			local currentVal
			if previous then
				currentVal = previous.now
			else
				local ok, raw = pcall(getProp, instance, property)
				if ok and typeof(raw) == typeof(target) then
					currentVal = kind[1](raw)
				end
			end

			if currentVal then
				local goalNums = kind[1](target)
				-- Skip waking RenderStepped if already at rest on the target
				local alreadyAtTarget = true
				local vel = previous and previous.velocity or table.create(#currentVal, 0)
				for i = 1, #currentVal do
					if math.abs(currentVal[i] - goalNums[i]) > kind[3] or math.abs(vel[i]) > kind[3] * 10 then
						alreadyAtTarget = false
						break
					end
				end

				if alreadyAtTarget then
					pcall(setProp, instance, property, target)
					group.left -= 1
				else
					local props = springs[instance]
					if not props then
						props = {}
						springs[instance] = props
					end
					props[property] = {
						now = currentVal,
						velocity = vel,
						goal = goalNums,
						target = target,
						build = kind[2],
						rest = kind[3],
						speed = speed,
						damping = damping,
						w = w,
						invW = invW,
						mode = mode,
						wd = wd,
						invWd = invWd,
						r1 = r1,
						r2 = r2,
						invR21 = invR21,
						group = group,
					}
					startedAny = true
				end
			else
				pcall(setProp, instance, property, target)
				group.left -= 1
			end
		else
			pcall(setProp, instance, property, target)
			group.left -= 1
		end
	end

	if startedAny then
		ensureRunning()
	elseif group.left <= 0 and done then
		task.spawn(done)
	end
end

-- Scalar spring value (drives composite paints, sheen gradients, expanders, morphs).
local Value = {}
Value.__index = Value

function Motion.value(initial, presetOrCallback, maybeCallback)
	local preset = Motion.Preset.Smooth
	local initialCb = nil
	if type(presetOrCallback) == "function" then
		initialCb = presetOrCallback
	elseif type(presetOrCallback) == "table" then
		preset = presetOrCallback
		initialCb = maybeCallback
	end

	local self = setmetatable({
		position = initial,
		target = initial,
		_preset = preset,
		_steps = {},
		_rests = {},
		_tied = nil,
	}, Value)

	self._proxy = setmetatable({}, {
		__index = function(_, key)
			if key == "Value" then
				return self.position
			end
			return nil
		end,
		__newindex = function(_, key, val)
			if key == "Value" then
				self.position = val
				for _, fn in ipairs(self._steps) do
					fn(val)
				end
			end
		end,
	})

	if initialCb then
		table.insert(self._steps, initialCb)
	end

	return self
end

function Value:get()
	return self.position
end

function Value:now()
	return self.position
end

function Value:to(goal, speedOrPreset, dampingOrDone, maybeDone)
	self.target = goal
	local speed, damping, done
	if type(speedOrPreset) == "table" then
		speed, damping, done = speedOrPreset.speed, speedOrPreset.damping, dampingOrDone
	elseif type(speedOrPreset) == "number" then
		speed, damping, done = speedOrPreset, dampingOrDone or self._preset.damping, maybeDone
	else
		speed, damping, done = self._preset.speed, self._preset.damping, speedOrPreset
	end

	Motion.spring(self._proxy, { Value = goal }, speed, damping, function()
		if done then
			done()
		end
		for _, fn in ipairs(self._rests) do
			fn()
		end
	end)
	return self
end

function Value:set(goal)
	return self:to(goal)
end

function Value:jump(pos)
	self.target = pos
	Motion.set(self._proxy, { Value = pos })
	for _, fn in ipairs(self._rests) do
		fn()
	end
	return self
end

function Value:stop()
	Motion.cancel(self._proxy)
	self.target = self.position
	return self
end

function Value:onStep(fn)
	table.insert(self._steps, fn)
	fn(self.position)
	return self
end

function Value:onRest(fn)
	table.insert(self._rests, fn)
	return self
end

function Value:tie(instance)
	if instance and typeof(instance) == "Instance" then
		self._tied = instance
		instance.Destroying:Once(function()
			self:stop()
			table.clear(self._steps)
			table.clear(self._rests)
		end)
	end
	return self
end

-- Per-frame loop tied to an instance (auto-stops when instance is destroyed or stop() is called).
function Motion.loop(instance, callback)
	local key = {}
	loops[key] = { instance = instance, callback = callback }
	ensureRunning()
	return function()
		loops[key] = nil
		disconnectIfIdle()
	end
end

-- Native zero-CanvasGroup subtree fades (zero Roblox white-page CanvasGroup VRAM bug,
-- zero text blur even mid-animation, zero reparenting/layout flicker, and 100% interruptible).
local wrapped = {}

local function addOffset(pos, shift)
	return UDim2.new(pos.X.Scale, pos.X.Offset + math.round(shift.X), pos.Y.Scale, pos.Y.Offset + math.round(shift.Y))
end

local function collectTargets(root)
	local entries = {}
	local function scan(inst)
		if inst:IsA("GuiObject") then
			local bg = inst.BackgroundTransparency
			if bg < 0.999 then
				table.insert(entries, { inst, "BackgroundTransparency", bg })
			end
			if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
				local tt = inst.TextTransparency
				if tt < 0.999 then
					table.insert(entries, { inst, "TextTransparency", tt })
				end
				local ts = inst.TextStrokeTransparency
				if ts < 0.999 then
					table.insert(entries, { inst, "TextStrokeTransparency", ts })
				end
			elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
				local it = inst.ImageTransparency
				if it < 0.999 then
					table.insert(entries, { inst, "ImageTransparency", it })
				end
			elseif inst:IsA("ScrollingFrame") then
				local sb = inst.ScrollBarImageTransparency
				if sb < 0.999 then
					table.insert(entries, { inst, "ScrollBarImageTransparency", sb })
				end
			end
		elseif inst:IsA("UIStroke") or inst.ClassName == "UIShadow" then
			local st = inst.Transparency
			if st < 0.999 then
				table.insert(entries, { inst, "Transparency", st })
			end
			return
		else
			return
		end

		for _, child in ipairs(inst:GetChildren()) do
			if child:IsA("GuiObject") then
				if child.Visible then
					scan(child)
				end
			elseif child:IsA("UIStroke") or child.ClassName == "UIShadow" then
				scan(child)
			end
		end
	end
	scan(root)
	return entries
end

local function applyAlpha(entries, alpha)
	local a = math.clamp(alpha, 0, 1)
	for i = 1, #entries do
		local e = entries[i]
		local obj = e[1]
		if obj and obj.Parent then
			obj[e[2]] = 1 - (1 - e[3]) * a
		end
	end
end

local function ensureFade(frame, initialAlpha)
	local rec = wrapped[frame]
	if rec then
		return rec, false
	end
	local entries = collectTargets(frame)
	local spring = Motion.value(initialAlpha, function(v)
		if wrapped[frame] then
			wrapped[frame].alpha = v
			applyAlpha(entries, v)
		end
	end):tie(frame)

	rec = {
		basePos = frame.Position,
		entries = entries,
		alpha = initialAlpha,
		spring = spring,
		token = {},
	}
	wrapped[frame] = rec
	frame.Destroying:Once(function()
		if wrapped[frame] == rec then
			wrapped[frame] = nil
		end
	end)
	return rec, true
end

local function unwrapFade(frame)
	local rec = wrapped[frame]
	if not rec then
		return
	end
	rec.token = nil
	wrapped[frame] = nil
	rec.spring:stop()
	replace(frame, "Position")
	if frame and frame.Parent then
		frame.Position = rec.basePos
	end
	applyAlpha(rec.entries, 1)
end
Motion.unwrap = unwrapFade

-- Captures visible descendants' base transparencies for deterministic single-clock fades.
function Motion.captureFade(root)
	local entries = collectTargets(root)
	return {
		apply = function(alpha)
			applyAlpha(entries, alpha)
		end,
		restore = function()
			applyAlpha(entries, 1)
		end,
	}
end

-- Fades & glides `frame` in from `shift` pixels away natively (zero CanvasGroup white flash or blur).
function Motion.enter(frame, options)
	options = options or {}
	if not frame then
		return
	end
	frame.Visible = true
	if isReduced() or not frame.Parent then
		unwrapFade(frame)
		if options.done then
			task.spawn(options.done)
		end
		return
	end

	local shift = options.shift or Vector2.new(0, 12)
	local rec, fresh = ensureFade(frame, 0)
	local token = {}
	rec.token = token
	rec.spring:stop()
	replace(frame, "Position")

	if fresh then
		applyAlpha(rec.entries, 0)
		frame.Position = addOffset(rec.basePos, shift)
	end

	local function run()
		if rec.token ~= token or wrapped[frame] ~= rec or not frame.Parent then
			return
		end
		local spd = options.speed or 5.0
		Motion.spring(frame, { Position = rec.basePos }, spd, 1)
		rec.spring:to(1, spd, 1, function()
			if rec.token == token and wrapped[frame] == rec then
				unwrapFade(frame)
				if options.done then
					options.done()
				end
			end
		end)
	end

	if options.delay and options.delay > 0 then
		task.delay(options.delay, run)
	else
		run()
	end
end

-- Fades & glides `frame` out cleanly natively, hiding/completing BEFORE restoring base transparencies.
function Motion.leave(frame, options)
	options = options or {}
	if not frame then
		return
	end
	local function complete()
		if options.done then
			options.done()
		elseif frame and frame.Parent then
			frame.Visible = false
		end
	end

	if isReduced() or not frame.Parent then
		unwrapFade(frame)
		complete()
		return
	end

	local shift = options.shift or Vector2.new(0, -8)
	local rec = ensureFade(frame, 1)
	local token = {}
	rec.token = token
	rec.spring:stop()
	replace(frame, "Position")
	local spd = options.speed or 7.2

	Motion.spring(frame, { Position = addOffset(rec.basePos, shift) }, spd, 1)
	rec.spring:to(0, spd, 1, function()
		if rec.token == token and wrapped[frame] == rec then
			rec.token = nil
			wrapped[frame] = nil
			replace(frame, "Position")
			complete()
			if frame and frame.Parent then
				frame.Position = rec.basePos
				applyAlpha(rec.entries, 1)
			end
		end
	end)
end

-- Diagnostic QA gate: must return 0 when all animations are at rest.
function Motion.awake()
	local n = 0
	for _, props in next, springs do
		for k in next, props do
			if k ~= "_allowOrphan" then
				n += 1
			end
		end
	end
	for _ in next, loops do
		n += 1
	end
	return n
end

-- Complete clean teardown on library destroy / re-execution.
function Motion.stopAll()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	for frame in next, wrapped do
		pcall(unwrapFade, frame)
	end
	table.clear(wrapped)
	table.clear(springs)
	table.clear(loops)
end

return Motion

-- ZEZ Dragon Fast Attack Script (Instant Boot + Dragon fast + Melee Speed + Hide Claws/Anim + YAS/NO Unload)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local vim = nil
pcall(function() vim = game:GetService("VirtualInputManager") end)

local ICON_SIZE = 44
local scriptUnloaded = false
local connections = {}
local hiddenParts = {} -- [BasePart] = { origTransparency, origLocalTrans, hadLocal }

local function trackConn(c)
	connections[#connections + 1] = c
	return c
end

local state = {
	fastAttack = false,
	dragonFast = false,
	multiTarget = true,
	autoProximity = true,
	autoFace = false,
	attackDelay = 0.06,
	attackRange = 75,
	maxTargets = 12,
	activeTab = "FAST ATTACK"
}

local lastAttack = 0
local targetIndex = 0
local attackPartsCache = {}

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	return player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
end

local parentGui = getGuiParent()

pcall(function()
	for _, n in ipairs({ "ZezDragonFastGui", "ZezFastAttackGui" }) do
		if parentGui then
			local g = parentGui:FindFirstChild(n)
			if g then g:Destroy() end
		end
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if pg then
			local g = pg:FindFirstChild(n)
			if g then g:Destroy() end
		end
	end
end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ZezDragonFastGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.Parent = parentGui

local function round(i, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = i
end
local function stroke(i, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency = col, th, tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = i
end
local function bindClick(btn, fn)
	local busy = false
	local function fire()
		if scriptUnloaded or busy then return end
		busy = true
		pcall(fn)
		task.defer(function() busy = false end)
	end
	btn.MouseButton1Click:Connect(fire)
	btn.Activated:Connect(fire)
end

-- أيقونة ZEZ
local zezButton = Instance.new("TextButton")
zezButton.Size = UDim2.fromOffset(ICON_SIZE, ICON_SIZE)
zezButton.Position = UDim2.fromOffset(16, 140)
zezButton.BackgroundColor3 = Color3.fromRGB(28, 6, 10)
zezButton.TextColor3 = Color3.fromRGB(255, 32, 48)
zezButton.Font = Enum.Font.SourceSansBold
zezButton.TextSize = 14
zezButton.Text = "ZEZ"
zezButton.BorderSizePixel = 0
zezButton.Parent = screenGui
round(zezButton, 7)
stroke(zezButton, Color3.fromRGB(255, 32, 48), 1.6, 0.05)

-- القائمة الرئيسية
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.fromOffset(320, 356)
mainFrame.Position = UDim2.fromOffset(72, 140)
mainFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui
round(mainFrame, 10)
stroke(mainFrame, Color3.fromRGB(90, 20, 28), 1.2)

local function positionMainNearIcon()
	local vp = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
	local p, s = zezButton.AbsolutePosition, zezButton.AbsoluteSize
	local x = p.X + s.X + 10
	if x + 320 > vp.X - 8 then x = math.max(8, p.X - 330) end
	mainFrame.Position = UDim2.fromOffset(x, math.clamp(p.Y, 8, math.max(8, vp.Y - 364)))
end
task.defer(positionMainNearIcon)

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -90, 0, 34)
titleLbl.Position = UDim2.fromOffset(12, 4)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "FAST ATTACK HUB"
titleLbl.TextColor3 = Color3.fromRGB(255, 90, 105)
titleLbl.Font = Enum.Font.SourceSansBold
titleLbl.TextSize = 16
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = mainFrame

-- زر X + تأكيد YAS / NO
local unloadBtn = Instance.new("TextButton")
unloadBtn.Size = UDim2.fromOffset(28, 28)
unloadBtn.Position = UDim2.new(1, -36, 0, 8)
unloadBtn.BackgroundColor3 = Color3.fromRGB(90, 16, 24)
unloadBtn.TextColor3 = Color3.fromRGB(255, 130, 140)
unloadBtn.Font = Enum.Font.SourceSansBold
unloadBtn.TextSize = 18
unloadBtn.Text = "X"
unloadBtn.BorderSizePixel = 0
unloadBtn.Parent = mainFrame
round(unloadBtn, 7)

local confirmFrame = Instance.new("Frame")
confirmFrame.Size = UDim2.fromOffset(236, 132)
confirmFrame.AnchorPoint = Vector2.new(0.5, 0.5)
confirmFrame.Position = UDim2.fromScale(0.5, 0.5)
confirmFrame.BackgroundColor3 = Color3.fromRGB(22, 12, 14)
confirmFrame.BorderSizePixel = 0
confirmFrame.Active = true
confirmFrame.Visible = false
confirmFrame.Parent = mainFrame
round(confirmFrame, 10)
stroke(confirmFrame, Color3.fromRGB(200, 40, 60), 1.5)

local confirmTitle = Instance.new("TextLabel")
confirmTitle.Size = UDim2.new(1, -16, 0, 48)
confirmTitle.Position = UDim2.fromOffset(8, 10)
confirmTitle.BackgroundTransparency = 1
confirmTitle.Text = "Remove script & disable all?"
confirmTitle.TextColor3 = Color3.fromRGB(245, 245, 245)
confirmTitle.Font = Enum.Font.SourceSansBold
confirmTitle.TextSize = 16
confirmTitle.TextWrapped = true
confirmTitle.Parent = confirmFrame

local function makeConfirmBtn(txt, xScale, col, txtCol, fn)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.42, 0, 0, 38)
	b.Position = UDim2.new(xScale, 0, 1, -50)
	b.BackgroundColor3, b.TextColor3, b.Text, b.BorderSizePixel = col, txtCol, txt, 0
	b.Font, b.TextSize = Enum.Font.SourceSansBold, 16
	b.Parent = confirmFrame
	round(b, 8)
	bindClick(b, fn)
end

local attackPage = Instance.new("Frame")
attackPage.Size = UDim2.new(1, -24, 1, -54)
attackPage.Position = UDim2.fromOffset(12, 46)
attackPage.BackgroundTransparency = 1
attackPage.Parent = mainFrame

local function styleToggle(btn, active, txt)
	btn.Text = txt .. (active and ": ON" or ": OFF")
	btn.TextColor3 = active and Color3.fromRGB(90, 255, 140) or Color3.fromRGB(255, 90, 90)
	btn.BackgroundColor3 = active and Color3.fromRGB(20, 42, 28) or Color3.fromRGB(28, 28, 28)
end

local function makeToggle(parent, baseTxt, y, h, size, active, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, h)
	b.Position = UDim2.fromOffset(0, y)
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = size
	b.BorderSizePixel = 0
	b.Parent = parent
	round(b, 8)
	styleToggle(b, active, baseTxt)
	bindClick(b, function() onClick(b) end)
	return b
end

local function makeStepper(parent, labelText, y, onMinus, onPlus)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.58, 0, 0, 30)
	lbl.Position = UDim2.fromOffset(0, y)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(185, 185, 185)
	lbl.Font = Enum.Font.SourceSans
	lbl.TextSize = 15
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
	for _, cfg in ipairs({ { "-", -86, onMinus }, { "+", -44, onPlus } }) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(36, 28)
		b.Position = UDim2.new(1, cfg[2], 0, y + 1)
		b.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.SourceSansBold
		b.TextSize = 18
		b.Text = cfg[1]
		b.BorderSizePixel = 0
		b.Parent = parent
		round(b, 6)
		bindClick(b, cfg[3])
	end
	return lbl
end

-- مساعدات الدراجون: إخفاء المخالب + إيقاف أنميشن الضربة
local function isDragonTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local n = string.lower(tool.Name)
	return string.find(n, "dragon", 1, true) ~= nil
end

local function restoreHiddenParts()
	for part, info in pairs(hiddenParts) do
		if part and part.Parent then
			pcall(function()
				part.Transparency = info.origTransparency
				if info.hasLocal then
					part.LocalTransparencyModifier = info.origLocalTrans
				end
			end)
		end
		hiddenParts[part] = nil
	end
end

local function hideDragonClaws(char, tool)
	local seen = {}
	local function hideFromContainer(container)
		if not container then return end
		for _, d in ipairs(container:GetDescendants()) do
			if d:IsA("BasePart") then
				local lower = string.lower(d.Name)
				local inTool = (container == tool)
				local isClaw = inTool or string.find(lower, "claw", 1, true) or string.find(lower, "dragon", 1, true) or string.find(lower, "talon", 1, true)
				if isClaw then
					seen[d] = true
					if not hiddenParts[d] then
						local hasLocal = false
						local origLocal = 0
						pcall(function() origLocal = d.LocalTransparencyModifier; hasLocal = true end)
						hiddenParts[d] = {
							origTransparency = d.Transparency,
							origLocalTrans = origLocal,
							hasLocal = hasLocal
						}
					end
					pcall(function()
						d.Transparency = 1
						if hiddenParts[d].hasLocal then
							d.LocalTransparencyModifier = 1
						end
					end)
				end
			elseif d:IsA("Trail") or d:IsA("ParticleEmitter") then
				pcall(function() d.Enabled = false end)
			end
		end
	end
	hideFromContainer(tool)
	hideFromContainer(char)

	for part, info in pairs(hiddenParts) do
		if not seen[part] then
			if part and part.Parent then
				pcall(function()
					part.Transparency = info.origTransparency
					if info.hasLocal then part.LocalTransparencyModifier = info.origLocalTrans end
				end)
			end
			hiddenParts[part] = nil
		end
	end
end

local function suppressAttackAnims(hum)
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		local name = string.lower(track.Name or "")
		local prio = track.Priority
		if prio == Enum.AnimationPriority.Action or prio == Enum.AnimationPriority.Action2
			or string.find(name, "slash", 1, true) or string.find(name, "attack", 1, true)
			or string.find(name, "claw", 1, true) or string.find(name, "punch", 1, true)
			or string.find(name, "dragon", 1, true) then
			pcall(function() track:Stop(0) end)
		end
	end
end

-- أزرار صفحة FAST ATTACK
makeToggle(attackPage, "Fast Attack", 0, 40, 16, state.fastAttack, function(b)
	state.fastAttack = not state.fastAttack
	styleToggle(b, state.fastAttack, "Fast Attack")
end)

makeToggle(attackPage, "Dragon fast", 48, 40, 15, state.dragonFast, function(b)
	state.dragonFast = not state.dragonFast
	styleToggle(b, state.dragonFast, "Dragon fast")
	if not state.dragonFast then
		restoreHiddenParts()
	end
end)

makeToggle(attackPage, "Multi-Target All", 96, 34, 14, state.multiTarget, function(b)
	state.multiTarget = not state.multiTarget
	styleToggle(b, state.multiTarget, "Multi-Target All")
end)

makeToggle(attackPage, "Auto on Proximity", 136, 34, 14, state.autoProximity, function(b)
	state.autoProximity = not state.autoProximity
	styleToggle(b, state.autoProximity, "Auto on Proximity")
end)

makeToggle(attackPage, "Auto-Face NPC", 176, 34, 14, state.autoFace, function(b)
	state.autoFace = not state.autoFace
	styleToggle(b, state.autoFace, "Auto-Face NPC")
end)

local speedLbl = makeStepper(attackPage, "Delay: 0.06s", 220,
	function() state.attackDelay = math.max(0.02, state.attackDelay - 0.02); speedLbl.Text = string.format("Delay: %.2fs", state.attackDelay) end,
	function() state.attackDelay = math.min(0.50, state.attackDelay + 0.02); speedLbl.Text = string.format("Delay: %.2fs", state.attackDelay) end
)
local rangeLbl = makeStepper(attackPage, "Range: 75", 260,
	function() state.attackRange = math.max(10, state.attackRange - 10); rangeLbl.Text = "Range: " .. state.attackRange end,
	function() state.attackRange = math.min(300, state.attackRange + 10); rangeLbl.Text = "Range: " .. state.attackRange end
)

-- سحب الأيقونة وتبديل القائمة
local dragging, moved, dragStart, startPos, lastToggle = false, false, Vector2.zero, zezButton.Position, 0
zezButton.InputBegan:Connect(function(i)
	if not scriptUnloaded and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType.Touch) then
		dragging, moved, dragStart, startPos = true, false, Vector2.new(i.Position.X, i.Position.Y), zezButton.Position
	end
end)
trackConn(UserInputService.InputChanged:Connect(function(i)
	if scriptUnloaded or not dragging then return end
	if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
		local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
		if d.Magnitude > 10 then moved = true end
		local vp = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
		zezButton.Position = UDim2.fromOffset(
			math.clamp(startPos.X.Offset + d.X, 8, math.max(8, vp.X - ICON_SIZE - 8)),
			math.clamp(startPos.Y.Offset + d.Y, 8, math.max(8, vp.Y - ICON_SIZE - 8))
		)
		positionMainNearIcon()
	end
end))
trackConn(UserInputService.InputEnded:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
		local wasTap = not moved
		dragging = false
		if wasTap and os.clock() - lastToggle > 0.18 then
			lastToggle = os.clock()
			mainFrame.Visible = not mainFrame.Visible
			if mainFrame.Visible then confirmFrame.Visible = false; attackPage.Visible = true; positionMainNearIcon() end
		end
	end
end))

task.defer(function()
	if scriptUnloaded then return end
	trackConn(RunService.Heartbeat:Connect(function()
		if scriptUnloaded then return end
		camera = Workspace.CurrentCamera
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not root or not hum or hum.Health <= 0 then return end

		local tool = char:FindFirstChildOfClass("Tool")
		local dragonActive = state.dragonFast and isDragonTool(tool)

		if dragonActive then
			hideDragonClaws(char, tool)
			suppressAttackAnims(hum)
		else
			restoreHiddenParts()
		end

		if not tool or not (state.fastAttack or dragonActive or state.autoProximity) then return end

		local effectiveDelay = dragonActive and math.min(state.attackDelay, 0.025) or state.attackDelay
		local now = os.clock()
		if now - lastAttack < effectiveDelay then return end

		local enemies = Workspace:FindFirstChild("Enemies")
		if not enemies then return end
		local targets = {}
		for _, m in ipairs(enemies:GetChildren()) do
			local eHum = m:FindFirstChildOfClass("Humanoid")
			local hrp = m:FindFirstChild("HumanoidRootPart")
			if eHum and hrp and eHum.Health > 0 then
				local d = (hrp.Position - root.Position).Magnitude
				if d <= state.attackRange then targets[#targets + 1] = { m, hrp, d } end
			end
		end
		if #targets == 0 then return end
		lastAttack = now

		table.sort(targets, function(a, b) return a[3] < b[3] end)
		targetIndex = (targetIndex % math.min(#targets, state.maxTargets)) + 1
		local focus = state.multiTarget and targets[targetIndex] or targets[1]

		if state.autoFace and focus then
			root.CFrame = CFrame.lookAt(root.Position, Vector3.new(focus[2].Position.X, root.Position.Y, focus[2].Position.Z))
		end

		local net = ReplicatedStorage:FindFirstChild("Modules")
		net = net and net:FindFirstChild("Net")
		if net then
			local regAtk = net:FindFirstChild("RE/RegisterAttack")
			local regHit = net:FindFirstChild("RE/RegisterHit")
			if regAtk then pcall(function() regAtk:FireServer(0) end) end
			if regHit then
				table.clear(attackPartsCache)
				local limit = math.min(#targets, state.maxTargets)
				for i = 1, limit do attackPartsCache[i] = { targets[i][1], targets[i][2] } end
				if state.multiTarget then
					for i = 1, limit do pcall(function() regHit:FireServer(targets[i][2], attackPartsCache) end) end
				else
					pcall(function() regHit:FireServer(focus[2], { { focus[1], focus[2] } }) end)
				end
			end
		end

		if not dragonActive and not UserInputService.TouchEnabled then
			if type(mouse1click) == "function" then pcall(mouse1click) end
			if vim then
				pcall(function()
					local vp = (camera and camera.ViewportSize) or Vector2.new(800, 600)
					vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
					vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
				end)
			end
		end
		pcall(function() tool:Activate() end)
		if dragonActive then
			suppressAttackAnims(hum)
		end
	end))
end)

local function unloadScript()
	if scriptUnloaded then return end
	scriptUnloaded = true
	state.fastAttack, state.dragonFast, state.autoProximity = false, false, false
	restoreHiddenParts()
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	table.clear(connections)
	pcall(function() screenGui:Destroy() end)
end

makeConfirmBtn("YAS", 0.06, Color3.fromRGB(155, 24, 38), Color3.new(1, 1, 1), unloadScript)
makeConfirmBtn("NO", 0.52, Color3.fromRGB(36, 36, 36), Color3.fromRGB(225, 225, 225), function() confirmFrame.Visible = false; attackPage.Visible = true end)
bindClick(unloadBtn, function() confirmFrame.Visible = true; attackPage.Visible = false end)

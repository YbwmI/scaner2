local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

local oldGui = playerGui:FindFirstChild("TapScannerGui")
if oldGui then
	oldGui:Destroy()
end

local tapScanEnabled = false
local lastReport = ""

local function getRootModel(inst)
	if not inst then return nil end
	local cur = inst
	while cur and cur.Parent and cur.Parent ~= Workspace do
		cur = cur.Parent
	end
	return cur
end

local function scanAtScreenPos(screenPos)
	camera = Workspace.CurrentCamera
	if not camera then return "Нет камеры" end

	local ray = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if player.Character then
		params.FilterDescendantsInstances = { player.Character }
	end

	local result = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	if not result or not result.Instance then
		return "Ни во что не попал луч (попробуй тапнуть ближе к объекту)"
	end

	local hit = result.Instance
	local rootObj = getRootModel(hit)
	local lines = {}

	table.insert(lines, "=== HIT OBJECT ===")
	table.insert(lines, string.format("Part: %s [%s]", hit:GetFullName(), hit.ClassName))
	if rootObj and rootObj ~= hit then
		table.insert(lines, string.format("TopInWorkspace: %s [%s]", rootObj:GetFullName(), rootObj.ClassName))
	end
	table.insert(lines, string.format("Pos: %.1f, %.1f, %.1f", hit.Position.X, hit.Position.Y, hit.Position.Z))

	-- Ищем ближайшие ProximityPrompt / ClickDetector / части рядом с точкой попадания
	local searchRoot = rootObj or Workspace
	local nearItems = {}

	for _, desc in ipairs(searchRoot:GetDescendants()) do
		if desc:IsA("ProximityPrompt") or desc:IsA("ClickDetector") then
			local p = desc.Parent
			if p and not p:IsA("BasePart") then
				p = p:FindFirstChildWhichIsA("BasePart", true)
			end
			local dist = p and (p.Position - hit.Position).Magnitude or 0
			if dist <= 35 then
				local extra = ""
				if desc:IsA("ProximityPrompt") then
					extra = string.format(" | ObjText='%s' | ActText='%s' | Hold=%.2f", tostring(desc.ObjectText), tostring(desc.ActionText), desc.HoldDuration)
				end
				table.insert(nearItems, string.format("[%s] %s (%.1fm)%s", desc.ClassName, desc:GetFullName(), dist, extra))
			end
		elseif desc:IsA("BasePart") and (desc.Position - hit.Position).Magnitude <= 12 then
			table.insert(nearItems, string.format("[Part] %s", desc:GetFullName()))
		end
	end

	if #nearItems > 0 then
		table.insert(lines, "=== NEARBY / PROMPTS ===")
		for i = 1, math.min(#nearItems, 25) do
			table.insert(lines, nearItems[i])
		end
	end

	return table.concat(lines, "\n")
end

-- Меню под телефон
local gui = Instance.new("ScreenGui")
gui.Name = "TapScannerGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(250, 165)
main.Position = UDim2.new(0.5, -125, 0.16, 0)
main.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 32)
header.BackgroundColor3 = Color3.fromRGB(36, 40, 56)
header.BorderSizePixel = 0
header.Parent = main
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.fromOffset(10, 0)
title.BackgroundTransparency = 1
title.Text = "Tap Object Scanner"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(26, 22)
minBtn.Position = UDim2.new(1, -32, 0, 5)
minBtn.BackgroundColor3 = Color3.fromRGB(65, 70, 95)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.new(1, 1, 1)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.Parent = header
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -16, 0, 34)
toggleBtn.Position = UDim2.fromOffset(8, 38)
toggleBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 72)
toggleBtn.Text = "Режим тапа: ВЫКЛ"
toggleBtn.TextColor3 = Color3.new(1, 1, 1)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 12
toggleBtn.Parent = main
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 8)

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(1, -16, 0, 28)
copyBtn.Position = UDim2.fromOffset(8, 76)
copyBtn.BackgroundColor3 = Color3.fromRGB(45, 75, 105)
copyBtn.Text = "Копировать последний скан"
copyBtn.TextColor3 = Color3.new(1, 1, 1)
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextSize = 11
copyBtn.Parent = main
Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 7)

local infoLbl = Instance.new("TextLabel")
infoLbl.Size = UDim2.new(1, -16, 0, 50)
infoLbl.Position = UDim2.fromOffset(8, 108)
infoLbl.BackgroundTransparency = 1
infoLbl.Text = "Включи тап и нажми на сундук/босса"
infoLbl.TextColor3 = Color3.fromRGB(175, 220, 255)
infoLbl.TextWrapped = true
infoLbl.TextXAlignment = Enum.TextXAlignment.Left
infoLbl.TextYAlignment = Enum.TextYAlignment.Top
infoLbl.Font = Enum.Font.Gotham
infoLbl.TextSize = 10
infoLbl.Parent = main

toggleBtn.MouseButton1Click:Connect(function()
	tapScanEnabled = not tapScanEnabled
	if tapScanEnabled then
		toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 155, 85)
		toggleBtn.Text = "Режим тапа: ВКЛ (тапни объект)"
		infoLbl.Text = "Нажми на предмет на экране..."
	else
		toggleBtn.BackgroundColor3 = Color3.fromRGB(52, 52, 72)
		toggleBtn.Text = "Режим тапа: ВЫКЛ"
		infoLbl.Text = "Режим тапа выключен"
	end
end)

copyBtn.MouseButton1Click:Connect(function()
	if lastReport ~= "" and type(setclipboard) == "function" then
		pcall(setclipboard, lastReport)
		infoLbl.Text = "Скопировано в буфер!"
	else
		infoLbl.Text = "Сначала отсканируй объект"
	end
end)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	toggleBtn.Visible = not minimized
	copyBtn.Visible = not minimized
	infoLbl.Visible = not minimized
	if minimized then
		main.Size = UDim2.fromOffset(250, 32)
		minBtn.Text = "+"
	else
		main.Size = UDim2.fromOffset(250, 165)
		minBtn.Text = "-"
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not tapScanEnabled or processed then return end
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		local pos = input.Position
		local report = scanAtScreenPos(Vector2.new(pos.X, pos.Y))
		lastReport = report
		print(report)
		if type(setclipboard) == "function" then
			pcall(setclipboard, report)
		end
		-- Показываем первую строчку с путём прямо в окне
		local firstLine = report:match("Part: ([^\n]+)") or report:match("[^\n]+")
		infoLbl.Text = tostring(firstLine)
	end
end)

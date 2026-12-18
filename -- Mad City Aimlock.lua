-- Mad City Aimlock + Chams + UI (FIXED)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Cfg = {
 Toggled = true,
 ToggleKey = Enum.KeyCode.E,
 HoldMode = false,
 FOV = 220,
 AimSmooth = 0.35,     -- 0 = мгновенно, выше = мягче
 AimPart = "Head",
 TeamCheck = true,
 NeutralTeams = { ["Neutral"] = true, ["Civilian"] = true, [""] = true },
 WallCheck = true,
 MoveMouse = true,
 AimCamera = true,
 MaxDist = 800,
 IgnoreShield = true,

 Deadzone = 7,         -- px: если цель уже рядом — не трогаем прицел
 Hysteresis = 0.25,    -- новый враг должен быть ближе на 25%
 SwitchHold = 0.15,    -- сек удержания кандидата перед переключением
 LockTime = 0.6,       -- сек удержания цели после потери
 StepCap = 150,        -- макс. движение за кадр (px)
 SmoothSpeed = 12,     -- скорость сглаживания камеры

 ESP = true, Chams = true, ChamsFill = 0.35, ChamsColor = Color3.fromRGB(255,255,255),
 ESPAlways = true, ESPHealth = true, ESPDist = true, ESPName = true,
}

local rayParams = RaycastParams.new()
pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Exclude end)

local useMouse = pcall(function() mousemoverel(0,0) end) and Cfg.MoveMouse
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = Workspace.CurrentCamera end)

----------------------------------------------------------------
-- ЦЕЛИ
----------------------------------------------------------------
local esps = {}
local function isEnemy(plr)
 if plr == LP then return false end
 if Cfg.TeamCheck and plr.Team and LP.Team and plr.Team == LP.Team then
  if not Cfg.NeutralTeams[plr.Team.Name] then return false end
 end
 return true
end

local function getChar(plr)
 local c = plr.Character
 if not c then return end
 local hum = c:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health <= 0 then return end
 if not isEnemy(plr) then return end
 if Cfg.IgnoreShield and c:FindFirstChildOfClass("ForceField") then return end
 return c
end

----------------------------------------------------------------
-- CHAMS / ESP
----------------------------------------------------------------
local chamsFolder = Instance.new("Folder")
chamsFolder.Name = "MC_Chams"
pcall(function() chamsFolder.Parent = game:GetService("CoreGui") end)
if not chamsFolder.Parent then chamsFolder.Parent = LP:WaitForChild("PlayerGui") end

local function clearESP(char)
 local d = esps[char]
 if not d then return end
 for _, inst in ipairs(d.insts) do if inst and inst.Parent then inst:Destroy() end end
 esps[char] = nil
end

local function mkLabel(offset, size)
 local g = Instance.new("BillboardGui")
 g.Adornee = nil; g.Size = size; g.AlwaysOnTop = true; g.MaxDistance = 0
 g.StudsOffsetWorldSpace = offset
 g.Parent = chamsFolder
 return g
end

local function createESP(char, plr)
 local hl = Instance.new("Highlight")
 hl.Name = "MC_Cham"; hl.Adornee = char
 hl.FillColor = Cfg.ChamsColor; hl.OutlineColor = Cfg.ChamsColor
 hl.FillTransparency = Cfg.ChamsFill; hl.OutlineTransparency = 0
 hl.DepthMode = Cfg.ESPAlways and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
 hl.Parent = chamsFolder

 local nameGui = mkLabel(Vector3.new(0, 3.1, 0), UDim2.new(3,0,0,18))
 local n = Instance.new("TextLabel")
 n.Size = UDim2.new(1,0,1,0); n.BackgroundTransparency = 1
 n.Font = Enum.Font.GothamMedium; n.TextSize = 13; n.TextStrokeTransparency = 0
 n.TextColor3 = Color3.new(1,1,1); n.Text = plr.DisplayName; n.Parent = nameGui

 local hpGui = mkLabel(Vector3.new(0, 2.7, 0), UDim2.new(2,0,0,5))
 local bar = Instance.new("Frame"); bar.Size = UDim2.new(1,0,1,0)
 bar.BackgroundColor3 = Color3.fromRGB(70,70,70); bar.BorderSizePixel = 0; bar.Parent = hpGui
 local fill = Instance.new("Frame"); fill.Size = UDim2.new(1,0,1,0)
 fill.BackgroundColor3 = Color3.new(1,1,1); fill.BorderSizePixel = 0; fill.Parent = bar

 local distGui = mkLabel(Vector3.new(0, 2.3, 0), UDim2.new(3,0,0,14))
 local dd = Instance.new("TextLabel")
 dd.Size = UDim2.new(1,0,1,0); dd.BackgroundTransparency = 1
 dd.Font = Enum.Font.Gotham; dd.TextSize = 11; dd.TextStrokeTransparency = 0
 dd.TextColor3 = Color3.fromRGB(190,190,190); dd.Parent = distGui

 esps[char] = { hl = hl, name = n, hp = fill, hpBg = bar, dist = dd,
  guis = { nameGui, hpGui, distGui }, insts = { hl } }

 char.AncestryChanged:Connect(function()
  if not char:IsDescendantOf(Workspace) then clearESP(char) end
 end)
end

local function updateESP()
 local on = Cfg.ESP and Cfg.Chams
 for char, d in pairs(esps) do
  local hum = char:FindFirstChildOfClass("Humanoid")
  local root = char:FindFirstChild("HumanoidRootPart")
  if not hum or hum.Health <= 0 or not root or not d.hl.Parent then
   clearESP(char)
  else
   d.hl.Enabled = on
   if on then
    d.hl.FillColor = Cfg.ChamsColor; d.hl.OutlineColor = Cfg.ChamsColor
    d.hl.FillTransparency = Cfg.ChamsFill
    d.hl.DepthMode = Cfg.ESPAlways and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
   end
   for _, g in ipairs(d.guis) do g.Enabled = on end
   d.name.Parent.Enabled = on and Cfg.ESPName
   d.dist.Parent.Enabled = on and Cfg.ESPDist
   d.hpBg.Parent.Enabled = on and Cfg.ESPHealth
   if on and Cfg.ESPHealth then
    local r = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
    d.hp.Size = UDim2.new(r, 0, 1, 0)
   end
   if on and Cfg.ESPDist then
    d.dist.Text = tostring(math.floor((root.Position - Camera.CFrame.Position).Magnitude)) .. " studs"
   end
  end
 end
end

local refreshT = 0
RunService.Heartbeat:Connect(function(dt)
 refreshT += dt
 if refreshT >= 0.2 then
  refreshT = 0
  for _, plr in ipairs(Players:GetPlayers()) do
   local c = getChar(plr)
   if c and not esps[c] then createESP(c, plr) end
  end
 end
 updateESP()
end)

----------------------------------------------------------------
-- АИМЛОК (стабильная цель)
----------------------------------------------------------------
local function screenInfo(part)
 local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
 if not onScreen or sp.Z <= 0 then return nil end
 local d = (Vector2.new(sp.X, sp.Y) - Camera.ViewportSize * 0.5).Magnitude
 local real = (part.Position - Camera.CFrame.Position).Magnitude
 if real > Cfg.MaxDist then return nil end
 if Cfg.WallCheck then
  rayParams.FilterDescendantsInstances = { LP.Character, part.Parent }
  local hit = Workspace:Raycast(Camera.CFrame.Position, part.Position - Camera.CFrame.Position, rayParams)
  if hit and not hit.Instance:IsDescendantOf(part.Parent) then return nil end
 end
 return d
end

local function collect()
 local out = {}
 for _, plr in ipairs(Players:GetPlayers()) do
  local c = getChar(plr)
  if c then
   local p = c:FindFirstChild(Cfg.AimPart) or c:FindFirstChild("Head")
   if p then
    local d = screenInfo(p)
    if d then table.insert(out, { part = p, d = d }) end
   end
  end
 end
 table.sort(out, function(a,b) return a.d < b.d end)
 return out[1]
end

local cur, curD, lostT, pend, pendT = nil, math.huge, 0, nil, 0

local function stillAlive(part)
 return part and part.Parent and part.Parent.Parent
  and part.Parent.Parent:FindFirstChildOfClass("Humanoid")
  and part.Parent.Parent:FindFirstChildOfClass("Humanoid").Health > 0
end

local function pickTarget()
 local best = collect()

 if not stillAlive(cur) then cur, curD = nil, math.huge end
 if cur then
  curD = screenInfo(cur) or math.huge
  lostT = curD < math.huge and 0 or (lostT + 0)
  if curD == math.huge then lostT = lostT + GetFrameTime() end
  if lostT > Cfg.LockTime then cur, curD = nil, math.huge end
 end

 if not cur then
  cur, curD = (best and best.part), (best and best.d or math.huge)
  pend, pendT = nil, 0
  return cur
 end

 if best and best.part ~= cur and best.d < curD * (1 - Cfg.Hysteresis) then
  if pend ~= best.part then pend, pendT = best.part, 0 end
  pendT += GetFrameTime()
  if pendT >= Cfg.SwitchHold then
   cur, curD = pend, best.d
   pend, pendT = nil, 0
  end
 else
  pend, pendT = nil, 0
 end
 return cur
end

local function aimStep(dt)
 if not Cfg.Toggled then cur, curD, lostT, pend, pendT = nil, math.huge, 0, nil, 0 return end
 local target = pickTarget()
 if not target then return end

 if useMouse then
  local sp, on = Camera:WorldToViewportPoint(target.Position)
  if not on or sp.Z <= 0 then return end
  local delta = Vector2.new(sp.X, sp.Y) - Camera.ViewportSize * 0.5
  local len = delta.Magnitude
  if len <= Cfg.Deadzone then return end           -- мёртвая зона: не дёргаем
  local k = (1 - Cfg.AimSmooth) * (1 - math.exp(-Cfg.SmoothSpeed * dt))
  local move = math.min(len, Cfg.StepCap) * k      -- ограниченный шаг = нет перелёта
  local dir = delta / len
  mousemoverel(dir.X * move, dir.Y * move)
 elseif Cfg.AimCamera then
  local goal = CFrame.lookAt(Camera.CFrame.Position, target.Position)
  Camera.CFrame = Camera.CFrame:Lerp(goal, 1 - math.exp(-Cfg.SmoothSpeed * (1 - Cfg.AimSmooth) * dt))
 end
end

RunService:BindToRenderStep("MadCityAimlock", Enum.RenderPriority.Camera.Value + 1, aimStep)

UserInputService.InputBegan:Connect(function(i, gp)
 if gp then return end
 if i.KeyCode == Cfg.ToggleKey then
  if Cfg.HoldMode then Cfg.Toggled = true else Cfg.Toggled = not Cfg.Toggled end
  ui.status.Text = "AIMLOCK " .. (Cfg.Toggled and "ON" or "OFF")
  ui.status.TextColor3 = Cfg.Toggled and Color3.new(1,1,1) or Color3.fromRGB(120,120,120)
 end
end)
UserInputService.InputEnded:Connect(function(i)
 if Cfg.HoldMode and i.KeyCode == Cfg.ToggleKey then Cfg.Toggled = false end
end)

----------------------------------------------------------------
-- UI (чёрно-белый, минимализм)
----------------------------------------------------------------
local ui
do
 local BG, FG, DIM = Color3.fromRGB(9,9,9), Color3.new(1,1,1), Color3.fromRGB(110,110,110)
 ui = Instance.new("ScreenGui")
 ui.Name = "MadCityUI"; ui.ResetOnSpawn = false
 pcall(function() ui.Parent = game:GetService("CoreGui") end)
 if not ui.Parent then ui.Parent = LP:WaitForChild("PlayerGui") end

 local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0,r) c.Parent = p end

 local win = Instance.new("Frame")
 win.Size = UDim2.new(0, 210, 0, 250)
 win.Position = UDim2.new(0, 30, 0.5, -125)
 win.BackgroundColor3 = BG; win.BorderSizePixel = 0; win.Active = true; win.Parent = ui
 corner(win, 6)
 local st = Instance.new("UIStroke")
 st.Color = DIM; st.Thickness = 1; st.Transparency = 0.5; st.Parent = win

 -- перетаскивание вручную
 local dragStart, startPos
 win.InputBegan:Connect(function(i)
  if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
   dragStart, startPos = i.Position, win.Position
  end
 end)
 UserInputService.InputChanged:Connect(function(i)
  if dragStart and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
   local dp = i.Position - dragStart
   win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dp.X, startPos.Y.Scale, startPos.Y.Offset + dp.Y)
  end
 end)
 UserInputService.InputEnded:Connect(function(i)
  if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragStart = nil end
 end)

 local bar = Instance.new("Frame")
 bar.Size = UDim2.new(1,0,0,26); bar.BackgroundColor3 = Color3.fromRGB(15,15,15)
 bar.BorderSizePixel = 0; bar.Parent = win
 corner(bar, 6)
 local title = Instance.new("TextLabel")
 title.Size = UDim2.new(1,-46,1,0); title.Position = UDim2.new(0,10,0,0)
 title.BackgroundTransparency = 1; title.Font = Enum.Font.GothamBold; title.TextSize = 12
 title.TextXAlignment = Enum.TextXAlignment.Left; title.TextColor3 = FG
 title.Text = "M A D   C I T Y"; title.Parent = bar
 local x = Instance.new("TextButton")
 x.Size = UDim2.new(0,18,0,18); x.Position = UDim2.new(1,-26,0.5,-9)
 x.BackgroundTransparency = 1; x.Text = "✕"; x.TextColor3 = DIM
 x.Font = Enum.Font.GothamBold; x.TextSize = 12; x.Parent = bar
 corner(x, 4)

 local body = Instance.new("Frame")
 body.Size = UDim2.new(1,-18,1,-36); body.Position = UDim2.new(0,9,0,30)
 body.BackgroundTransparency = 1; body.Parent = win
 local lay = Instance.new("UIListLayout")
 lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Padding = UDim.new(0,4); lay.Parent = body

 local status = Instance.new("TextLabel")
 status.Size = UDim2.new(1,0,0,14); status.BackgroundTransparency = 1
 status.Font = Enum.Font.GothamMedium; status.TextSize = 11
 status.TextXAlignment = Enum.TextXAlignment.Left; status.TextColor3 = FG
 status.Text = "AIMLOCK ON"; status.Parent = body
 ui.status = status

 local order = 0
 local function nextOrder() order += 1 return order end

 local function addToggle(text, default, cb)
  local f = Instance.new("TextButton")
  f.Size = UDim2.new(1,0,0,18); f.BackgroundTransparency = 1
  f.Text = ""; f.AutoButtonColor = false; f.LayoutOrder = nextOrder(); f.Parent = body
  local t = Instance.new("TextLabel")
  t.Size = UDim2.new(1,-24,1,0); t.BackgroundTransparency = 1
  t.Font = Enum.Font.Gotham; t.TextSize = 11
  t.TextXAlignment = Enum.TextXAlignment.Left; t.TextColor3 = DIM
  t.Text = text; t.Parent = f
  local box = Instance.new("Frame")
  box.Size = UDim2.new(0,12,0,12); box.Position = UDim2.new(1,-12,0.5,-6)
  box.BackgroundColor3 = default and FG or BG
  box.BorderSizePixel = 0; box.Parent = f
  corner(box, 3)
  local bo = Instance.new("UIStroke")
  bo.Color = DIM; bo.Thickness = 1; bo.Transparency = 0.5; bo.Parent = box
  local state = default
  f.MouseButton1Click:Connect(function()
   state = not state
   box.BackgroundColor3 = state and FG or BG
   t.TextColor3 = state and Color3.fromRGB(225,225,225) or DIM
   cb(state)
  end)
  t.TextColor3 = default and Color3.fromRGB(225,225,225) or DIM
  return f
 end

 local function addSlider(text, min, max, default, cb)
  local f = Instance.new("Frame")
  f.Size = UDim2.new(1,0,0,24); f.BackgroundTransparency = 1
  f.LayoutOrder = nextOrder(); f.Parent = body
  local lbl = Instance.new("TextLabel")
  lbl.Size = UDim2.new(1,0,0,12); lbl.BackgroundTransparency = 1
  lbl.Font = Enum.Font.Gotham; lbl.TextSize = 11
  lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextColor3 = DIM
  lbl.Text = text; lbl.Parent = f
  local track = Instance.new("Frame")
  track.Size = UDim2.new(1,0,0,2); track.Position = UDim2.new(0,0,0,18)
  track.BackgroundColor3 = Color3.fromRGB(40,40,40); track.BorderSizePixel = 0; track.Parent = f
  local fill = Instance.new("Frame")
  fill.Size = UDim2.new((default-min)/(max-min),0,1,0)
  fill.BackgroundColor3 = FG; fill.BorderSizePixel = 0; fill.Parent = track
  local val = Instance.new("TextLabel")
  val.Size = UDim2.new(0,40,0,12); val.Position = UDim2.new(1,-40,0,0)
  val.BackgroundTransparency = 1; val.Font = Enum.Font.GothamMedium; val.TextSize = 11
  val.TextXAlignment = Enum.TextXAlignment.Right; val.TextColor3 = Color3.fromRGB(200,200,200)
  val.Text = tostring(default); val.Parent = f

  local dragging = false
  local function set(x)
   local r = math.clamp((x - track.AbsolutePosition.X)/track.AbsoluteSize.X, 0, 1)
   local v = min + (max-min)*r
   fill.Size = UDim2.new(r,0,1,0); val.Text = tostring(math.floor(v+0.5)); cb(v)
  end
  track.InputBegan:Connect(function(i)
   if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = true set(i.Position.X) end
  end)
  UserInputService.InputChanged:Connect(function(i)
   if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then set(i.Position.X) end
  end)
  UserInputService.InputEnded:Connect(function(i)
   if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
  end)
 end

 addToggle("Aimlock", true, function(v)
  Cfg.Toggled = v
  status.Text = "AIMLOCK " .. (v and "ON" or "OFF")
  status.TextColor3 = v and FG or Color3.fromRGB(120,120,120)
 end)
 addSlider("Плавность", 0, 0.9, Cfg.AimSmooth, function(v) Cfg.AimSmooth = v end)
 addSlider("FOV", 50, 500, Cfg.FOV, function(v) Cfg.FOV = math.floor(v) end)
 addSlider("Дистанция", 100, 2000, Cfg.MaxDist, function(v) Cfg.MaxDist = math.floor(v) end)
 addSlider("Мёртвая зона", 0, 40, Cfg.Deadzone, function(v) Cfg.Deadzone = math.floor(v) end)
 addToggle("ESP", true, function(v) Cfg.ESP = v end)
 addToggle("Skvoz steny", true, function(v) Cfg.ESPAlways = v end)
 addToggle("Proverka sten", true, function(v) Cfg.WallCheck = v end)
 addToggle("Hold-rezhim", false, function(v) Cfg.HoldMode = v end)

 x.MouseButton1Click:Connect(function() win.Visible = not win.Visible end)
end

getgenv().MadCityAimlockStop = function()
 RunService:UnbindFromRenderStep("MadCityAimlock")
 chamsFolder:Destroy()
 for char in pairs(esps) do clearESP(char) end
 ui:Destroy()
 print("Mad City остановлен")
end

print("Mad City запущен. Клавиша:", Cfg.ToggleKey)

--============================================================================
--  PERPIXDUELUS v1.5 | Murderers VS Sheriffs [DUELS] (placeId 135856908115931)
--  Aimbot + Silent Aim + Hitbox Expander + Auto Shot + ESP + Anti-BAC.
--
--  Novedades v1.5 (anti-kick BAC + precision):
--    - Proteccion Anti-BAC ("CODE: BAC-xxxx"): bloquea el Kick que lanza el
--      anti-cheat desde el cliente, desactiva LocalScripts de anti-cheat
--      locales y (opcional) destruye sus remotes. Configurable en
--      Ajustes > Anti-BAC (sigilo).
--    - La hitbox ahora SOLO se agranda al objetivo actual y SOLO mientras el
--      aimbot o el auto shot estan activos (mucha menos huella para el AC).
--    - Prediccion nueva: compensacion de ping automatica, gravedad cuando el
--      enemigo salta, suavizado independiente de los FPS y FOV pegajoso.
--    - Silent Aim opcional por hook de los remotes ShootGun/Shoot.
--    - Auto Shot ahora dispara activando el arma (gun:Activate) en vez de
--      falsificar el remote; el remote directo queda como opcion.
--
--  Novedades v1.4 (hitbox):
--    - NUEVO Hitbox Expander integrado al aimbot: agranda la hitbox del
--      personaje enemigo (solo en tu cliente) para que sea mucho mas facil
--      pegarle, incluso cuando salta o se mueve.
--    - La hitbox agrandada se ve en VERDE translucido, con escala, color y
--      transparencia configurables desde la pestana Aimbot.
--    - Las partes agrandadas van sin colision (CanCollide = false) y sin masa
--      (Massless = true) para que el personaje enemigo no se buguee.
--    - Escala configurable de 1.0x a 3.0x (por defecto 2.0x).
--
--  Novedades v1.3 (movil):
--    - Boton flotante AIM para movil: toca para activar/desactivar el aimbot
--      (ON/OFF) sin abrir el menu.
--    - El boton se puede arrastrar por la pantalla; arriba lleva un candado:
--      FIJO = se queda quieto, MOVER = se puede arrastrar.
--    - La posicion y el estado del candado se guardan en la configuracion.
--    - Boton MENU extra para abrir/cerrar el menu en movil (en PC no hay K).
--
--  Novedades v1.2:
--    - Auto Shot es ahora una pestana independiente ("Auto Shot") con todas
--      sus opciones y tecla rapida propia (V por defecto).
--    - El aimbot ya no apunta a tu companero: ignora a tu mismo equipo y solo
--      apunta al equipo rival; ademas puede limitarse a tu mismo duelo.
--    - ESP se puede activar/desactivar desde el menu o con una tecla rapida
--      (N por defecto). Al desactivarlo se ocultan cajas, tracers y chams.
--    - Menu con fondo negro y estrellas animadas (ya se dibujan y se mueven
--      de verdad), con controles de estrellas en la pestana Ajustes.
--
--  Compatible con Delta, Xeno, Solara, Wave, Synapse Z, AWP, Volcano, Fluxus.
--  Controles por defecto: K = menu, E = aimbot, V = auto shot, N = ESP.
--  Guardado: la configuracion se guarda automaticamente (writefile).
--============================================================================

if not game:IsLoaded() then game.Loaded:Wait() end

--// Anti doble ejecucion (nombre nuevo + compatibilidad con el viejo MVS_HUB)
local genv = (getgenv and getgenv()) or _G
do
	for _, key in ipairs({ "PERPIXDUELUS", "MVS_HUB" }) do
		local old = genv[key]
		if old and typeof(old.Destroy) == "function" then
			pcall(old.Destroy)
		end
	end
	genv.PERPIXDUELUS = nil
	genv.MVS_HUB = nil
end

--// Servicios
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace        = game:GetService("Workspace")
local HttpService      = game:GetService("HttpService")
local StarterGui       = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait()
	LocalPlayer = Players.LocalPlayer
end

--// Info del ejecutor y capacidades
local ExecutorName = "desconocido"
pcall(function()
	if identifyexecutor then ExecutorName = tostring(identifyexecutor()) end
end)

local HAS_DRAWING = false
pcall(function()
	local d = Drawing.new("Square")
	d.Transparency = 0
	d:Remove()
	HAS_DRAWING = true
end)

--//==========================================================================
--//  CONFIGURACION + PERSISTENCIA
--//==========================================================================

local CONFIG_FILE        = "PerpixDuelus_Config.json"
local LEGACY_CONFIG_FILE = "MVS_Hub_Config.json" -- config vieja (se migra sola)
local VERSION_TEXT       = "v1.5"

local DEFAULT_CONFIG = {
	ConfigVersion = 2,
	Menu = {
		ToggleKey  = Enum.KeyCode.K,
		OpenOnLoad = true,
	},
	Aimbot = {
		Enabled          = false,
		TargetPart       = "Cabeza",       -- Cabeza / Pecho / Raiz / Auto
		TeamFilter       = "Todos",        -- Todos / Asesinos / Sheriffs
		IgnoreTeammates  = true,           -- no apuntar a companeros del mismo equipo
		OnlyInMatch      = true,           -- solo jugadores de tu mismo duelo (atributo Match)
		UseFOV           = true,
		FOVSize          = 120,            -- radio en pixeles
		ShowFOV          = true,
		FOVColor         = Color3.fromRGB(255, 255, 255),
		FOVCenter        = true,           -- true = centro de pantalla, false = cursor
		Smoothness       = 35,             -- 0 = instantaneo, 100 = congelado
		Prediction       = 0.02,           -- segundos extra de prediccion (0 a 0.3)
		PingCompensation = true,           -- suma el ping real al calculo (arregla saltos)
		StickyFOV        = true,           -- no pierde el objetivo si sale un momento del FOV
		Humanize         = true,           -- micro-jitter para que el aim parezca humano
		SilentAim        = false,          -- Silent Aim por hook de remotes (si se soporta)
		VisibleCheck     = false,
		UseKeyOnly       = false,          -- solo apuntar mientras se mantiene la tecla
		AimKey           = Enum.KeyCode.E,
		Hitbox           = {
			Enabled       = true,          -- agrandar la hitbox del enemigo (mas facil de golpear)
			RequireAimbot = true,          -- solo agrandar si el aimbot o el auto shot estan activos
			OnlyTarget    = true,          -- solo al objetivo actual (no a todos los enemigos)
			Scale         = 1.6,           -- multiplicador del tamano (1.0 = normal, 3.0 = maximo)
			Visible       = true,          -- mostrar la hitbox agrandada en verde
			Color         = Color3.fromRGB(0, 255, 0),
			Transparency  = 0.55,          -- 0 = solida, 1 = invisible
		},
	},
	AutoShoot = {
		Enabled      = false,
		ToggleKey    = Enum.KeyCode.V,     -- tecla rapida para activar/desactivar
		EquipGun     = true,               -- equipa el arma automaticamente si esta en la mochila
		Part         = "Cabeza",           -- Cabeza / Pecho / Raiz / Auto
		TeamFilter   = "Todos",            -- Todos / Asesinos / Sheriffs
		Range        = 500,                -- distancia maxima en studs (0 = sin limite)
		FOV          = 0,                  -- radio de busqueda en pixeles (0 = toda la pantalla)
		FireRate     = 0.5,                -- segundos entre disparos
		Prediction   = 0.03,               -- segundos extra de prediccion
		VisibleCheck = true,               -- solo dispara si hay linea de vision
		LookAtTarget = true,               -- gira la camara hacia el objetivo al disparar
		OnlyInMatch  = true,               -- solo dispara a jugadores de tu mismo duelo (atributo Match)
		UseRemote    = false,              -- false = dispara con gun:Activate (legitimo y seguro)
	},
	ESP = {
		Enabled        = true,
		ToggleKey      = Enum.KeyCode.N,   -- tecla rapida para activar/desactivar ESP
		Boxes          = true,
		FilledBoxes    = false,
		Tracers        = true,
		Names          = true,
		Distance       = true,
		HealthBar      = true,
		Chams          = false,
		ChamsFill      = 0.5,
		Thickness      = 1,
		MaxDistance    = 0,                -- 0 = sin limite
		Rainbow        = false,
		ColorMurderer  = Color3.fromRGB(255, 60, 60),
		ColorSheriff   = Color3.fromRGB(60, 130, 255),
		ColorNeutral   = Color3.fromRGB(230, 230, 230),
	},
	Theme = {
		Preset     = "Morado",             -- Morado / Azul / Rojo / Verde / Dorado / Cian / Rosa / Blanco / Personalizado
		Accent     = Color3.fromRGB(124, 92, 255),
		Background = Color3.fromRGB(0, 0, 0),   -- fondo negro
		Panel      = Color3.fromRGB(10, 10, 16),
		Element    = Color3.fromRGB(22, 22, 32),
		Stroke     = Color3.fromRGB(52, 52, 72),
		Text       = Color3.fromRGB(235, 235, 245),
		TextDim    = Color3.fromRGB(150, 155, 175),
		Corner     = 10,                   -- redondeo de las esquinas del menu
		Opacity    = 0,                    -- transparencia del fondo del menu (0 a 0.75)
		Stars = {
			Enabled = true,
			Count   = 80,                  -- cantidad de estrellas (5 a 150)
			Speed   = 1,                   -- velocidad de caida (0 a 4)
			Twinkle = true,                -- parpadeo
			Color   = Color3.fromRGB(255, 255, 255),
		},
	},
	Mobile = {
		ShowButton     = true,   -- mostrar boton flotante en dispositivos tactiles
		ShowMenuButton = true,   -- mostrar boton MENU debajo (abre/cierra el menu)
		Locked         = true,   -- candado: true = FIJO (no se mueve), false = MOVER (arrastrable)
		X              = -1,     -- ultima posicion guardada (-1 = colocar por defecto)
		Y              = -1,
	},
	Stealth = {
		KickGuard       = true,   -- bloquea el Kick del cliente (BAC "CODE: BAC-xxxx")
		DisableLocalAC  = true,   -- desactiva LocalScripts de anti-cheat en tu cliente
		RemoveACRemotes = false,  -- destruye remotes de AC (experimental, mas agresivo)
	},
	Watermark = { Enabled = true },
}

local function deepCopy(t)
	local r = {}
	for k, v in pairs(t) do
		if typeof(v) == "table" then r[k] = deepCopy(v) else r[k] = v end
	end
	return r
end

local function deepMerge(dst, src)
	for k, v in pairs(src) do
		if v ~= nil then
			if typeof(dst[k]) == "table" and typeof(v) == "table" then
				deepMerge(dst[k], v)
			else
				dst[k] = v
			end
		end
	end
end

local Config = deepCopy(DEFAULT_CONFIG)

local function encodeValue(v)
	if typeof(v) == "Color3" then
		return { _type = "Color3", r = v.R, g = v.G, b = v.B }
	elseif typeof(v) == "EnumItem" then
		local enumName = ""
		pcall(function() enumName = v.EnumType.Name end)
		return { _type = "EnumItem", enum = enumName, name = v.Name }
	end
	return v
end

local function decodeValue(v)
	if typeof(v) == "table" and v._type == "Color3" then
		return Color3.new(v.r, v.g, v.b)
	elseif typeof(v) == "table" and v._type == "EnumItem" then
		local ok, e = pcall(function() return Enum[v.enum][v.name] end)
		if ok then return e end
		return nil
	end
	return v
end

local function serialize(tbl)
	local out = {}
	for k, v in pairs(tbl) do
		if typeof(v) == "table" and v._type == nil then
			out[k] = serialize(v)
		else
			out[k] = encodeValue(v)
		end
	end
	return out
end

local function deserialize(tbl)
	local out = {}
	for k, v in pairs(tbl) do
		if typeof(v) == "table" then
			if v._type then
				out[k] = decodeValue(v)
			else
				out[k] = deserialize(v)
			end
		else
			out[k] = v
		end
	end
	return out
end

local function fileExists(p)
	if isfile then
		local ok, r = pcall(isfile, p)
		if ok then return r end
	end
	local ok, r = pcall(readfile, p)
	return ok and typeof(r) == "string"
end

local function saveConfig()
	pcall(function()
		if writefile then
			writefile(CONFIG_FILE, HttpService:JSONEncode(serialize(Config)))
		end
	end)
end

local function loadConfig()
	pcall(function()
		if not readfile then return end
		local path = CONFIG_FILE
		if not fileExists(path) and fileExists(LEGACY_CONFIG_FILE) then
			path = LEGACY_CONFIG_FILE
		end
		if fileExists(path) then
			local data = HttpService:JSONDecode(readfile(path))
			if typeof(data) == "table" then
				deepMerge(Config, deserialize(data))
				-- Migracion v1.1 -> v1.2: fondo negro con estrellas activadas
				if type(data.ConfigVersion) ~= "number" or data.ConfigVersion < 2 then
					Config.Theme.Background = Color3.fromRGB(0, 0, 0)
					Config.Theme.Panel      = Color3.fromRGB(10, 10, 16)
					Config.Theme.Element    = Color3.fromRGB(22, 22, 32)
					Config.Theme.Stroke     = Color3.fromRGB(52, 52, 72)
					Config.Theme.Stars.Enabled = true
					Config.ConfigVersion = 2
					saveConfig()
				end
			end
		end
	end)
end

loadConfig()

local savePending = false
local function queueSave()
	if savePending then return end
	savePending = true
	task.delay(0.75, function()
		savePending = false
		saveConfig()
	end)
end

local function notify(title, text, duration)
	task.spawn(function()
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = title, Text = text, Duration = duration or 3,
			})
		end)
	end)
end

--//==========================================================================
--//  ESTADO / UTILIDADES DE JUGADOR
--//==========================================================================

local state = {
	alive         = true,
	target        = nil,
	stickyTarget  = nil,
	aimKeyHeld    = false,
	capturing     = nil, -- boton de keybind en captura
	captureCancel = nil, -- restaura el texto del keybind si se cancela
	menuHidden    = false,
	frames        = 0,
	fps           = 0,
	autoTarget    = nil, -- objetivo actual del auto shot
	autoShootNext = 0,   -- proximo disparo permitido (tick)
	nextEquipTry  = 0,   -- proximo intento de equipar el arma (tick)
}

local ROLES       = {}
local ESP_OBJECTS = {}
local CONNECTIONS = {}
local DRAWINGS    = {}

-- Se define al final del script (se usa en el boton "Descargar script")
local destroyAll

local function track(conn)
	table.insert(CONNECTIONS, conn)
	return conn
end

--//==========================================================================
--//  STEALTH / ANTI-BAC (evita las expulsiones "CODE: BAC-xxxx")
--//  - KickGuard: bloquea el Kick que el anti-cheat lanza desde tu cliente.
--//  - DisableLocalAC: desactiva LocalScripts con pinta de anti-cheat.
--//  - RemoveACRemotes: destruye remotes de anti-cheat (experimental).
--//==========================================================================

local STEALTH = {
	kickBlocked  = false,
	acDisabled   = 0,
	remotesWiped = 0,
}

local function looksLikeACName(name)
	local n = string.lower(tostring(name or ""))
	if n == "bac" or n == "ac" or n == "anticheat" then return true end
	if string.sub(n, 1, 4) == "bac_" or string.sub(n, -4) == "_bac" then return true end
	if string.sub(n, 1, 3) == "ac_" or string.sub(n, -3) == "_ac" then return true end
	for _, kw in ipairs({
		"anticheat", "anti_cheat", "anti cheat", "antiexploit", "anti_exploit",
		"exploitdetect", "exploit_detect", "cheatdetect", "cheat_detect",
		"cheat_detection", "exploit_detection", "security", "acscript", "ac_client", "ac_local",
	}) do
		if string.find(n, kw, 1, true) then return true end
	end
	return false
end

local function disableLocalAC()
	if not Config.Stealth.DisableLocalAC then return 0 end
	local count = 0
	local roots = {}
	local playerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
	if playerScripts then table.insert(roots, playerScripts) end
	pcall(function()
		local rf = game:GetService("ReplicatedFirst")
		if rf then table.insert(roots, rf) end
	end)
	for _, root in ipairs(roots) do
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("LocalScript") and looksLikeACName(d.Name) then
				local ok = pcall(function() d.Disabled = true end)
				if ok then count = count + 1 end
			end
		end
	end
	return count
end

local function wipeACRemotes()
	if not Config.Stealth.RemoveACRemotes then return 0 end
	local count = 0
	local okRS, rs = pcall(function() return game:GetService("ReplicatedStorage") end)
	if not okRS or not rs then return 0 end
	for _, d in ipairs(rs:GetDescendants()) do
		if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent")) and looksLikeACName(d.Name) then
			local ok = pcall(function() d:Destroy() end)
			if ok then count = count + 1 end
		end
	end
	return count
end

local function installKickGuard()
	if STEALTH.kickBlocked then return true end
	pcall(function()
		if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" and type(checkcaller) == "function" then
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
				if not checkcaller() then
					local method = getnamecallmethod()
					if (method == "Kick" or method == "kick") and self == LocalPlayer then
						-- el anti-cheat intenta expulsarte desde tu propio cliente: se ignora
						return nil
					end
				end
				return oldNamecall(self, ...)
			end)
			STEALTH.kickBlocked = true
		end
	end)
	if not STEALTH.kickBlocked and type(hookfunction) == "function" then
		pcall(function()
			hookfunction(LocalPlayer.Kick, function() end)
			STEALTH.kickBlocked = true
		end)
	end
	return STEALTH.kickBlocked
end

local function refreshStealth()
	if not state.alive then return end
	if Config.Stealth.KickGuard then installKickGuard() end
	if Config.Stealth.DisableLocalAC then STEALTH.acDisabled = disableLocalAC() end
	if Config.Stealth.RemoveACRemotes then STEALTH.remotesWiped = wipeACRemotes() end
end

local function getCharacter(plr)
	return plr and plr.Character or nil
end

local function getRoot(plr)
	local char = getCharacter(plr)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
end

local function getHead(plr)
	local char = getCharacter(plr)
	if not char then return nil end
	return char:FindFirstChild("Head") or getRoot(plr)
end

local function getHumanoid(plr)
	local char = getCharacter(plr)
	if not char then return nil end
	return char:FindFirstChildOfClass("Humanoid")
end

local function isAlive(plr)
	local hum = getHumanoid(plr)
	local root = getRoot(plr)
	return hum ~= nil and hum.Health > 0 and root ~= nil
end

--// Chequeos compartidos para decidir si un jugador es enemigo valido
local function hasForceField(plr)
	local char = getCharacter(plr)
	return char ~= nil and char:FindFirstChildOfClass("ForceField") ~= nil
end

local function gameUsesMatchAttr()
	if LocalPlayer:GetAttribute("Match") ~= nil then return true end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p:GetAttribute("Match") ~= nil then return true end
	end
	return false
end

local function isTeammate(plr)
	local myTeam, theirTeam = LocalPlayer.Team, plr.Team
	return myTeam ~= nil and theirTeam ~= nil and myTeam == theirTeam
end

local function inSameMatch(plr)
	if not gameUsesMatchAttr() then return true end
	local myMatch = LocalPlayer:GetAttribute("Match")
	if myMatch == nil then return false end
	return plr:GetAttribute("Match") == myMatch
end

-- Deteccion de rol (asesino / sheriff / neutral) por equipo o items
local function classify(plr)
	local team = plr.Team
	if team then
		local n = string.lower(tostring(team.Name))
		if string.find(n, "murder") or string.find(n, "assassin") or string.find(n, "crimi") then
			return "murderer"
		end
		if string.find(n, "sheriff") or string.find(n, "police") or string.find(n, "hero") or string.find(n, "guard") then
			return "sheriff"
		end
		return "neutral"
	end
	local char = getCharacter(plr)
	local bp = plr:FindFirstChild("Backpack")
	if bp and (bp:FindFirstChild("Revolver") or bp:FindFirstChild("Gun") or bp:FindFirstChild("Pistol")) then
		return "sheriff"
	end
	if char then
		if char:FindFirstChild("Revolver") or char:FindFirstChild("Gun") or char:FindFirstChild("Pistol") then
			return "sheriff"
		end
		if char:FindFirstChild("Knife") or char:FindFirstChild("Blade") or char:FindFirstChild("Machete") then
			return "murderer"
		end
	end
	return "neutral"
end

local function refreshRole(plr)
	if plr ~= LocalPlayer then
		ROLES[plr] = classify(plr)
	end
end

local function getRole(plr)
	return ROLES[plr] or classify(plr)
end

local function getEspColor(plr)
	local role = getRole(plr)
	local base
	if role == "murderer" then
		base = Config.ESP.ColorMurderer
	elseif role == "sheriff" then
		base = Config.ESP.ColorSheriff
	else
		base = Config.ESP.ColorNeutral
	end
	if Config.ESP.Rainbow then
		return Color3.fromHSV((tick() % 5) / 5, 1, 1)
	end
	return base, role
end

local function getEspTag(plr)
	local role = getRole(plr)
	if role == "murderer" then return "[M] " end
	if role == "sheriff" then return "[S] " end
	return ""
end

task.spawn(function()
	while state.alive do
		for _, plr in ipairs(Players:GetPlayers()) do
			refreshRole(plr)
		end
		task.wait(1)
	end
end)

--//==========================================================================
--//  AIMBOT (solo apunta al equipo rival, nunca a tu companero)
--//==========================================================================

local function isVisibleFrom(part, char)
	local cam = Workspace.CurrentCamera
	if not cam then return true end
	local origin = cam.CFrame.Position
	local dir = part.Position - origin
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filter = { cam }
	local lpChar = LocalPlayer.Character
	if lpChar then table.insert(filter, lpChar) end
	params.FilterDescendantsInstances = filter
	local hit = Workspace:Raycast(origin, dir, params)
	if not hit then return true end
	return hit.Instance ~= nil and char ~= nil and hit.Instance:IsDescendantOf(char)
end

local function resolveTargetPart(plr)
	local char = getCharacter(plr)
	if not char then return nil end
	local sel = Config.Aimbot.TargetPart
	if sel == "Auto" then
		return char:FindFirstChild("Head")
			or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso")
			or char:FindFirstChild("HumanoidRootPart")
	end
	local name = (sel == "Pecho" and "Torso") or (sel == "Raiz" and "HumanoidRootPart") or "Head"
	return char:FindFirstChild(name)
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("HumanoidRootPart")
end

local function isAimbotEnemy(plr)
	if plr == LocalPlayer then return false end
	if not isAlive(plr) then return false end
	if hasForceField(plr) then return false end
	if Config.Aimbot.IgnoreTeammates and isTeammate(plr) then return false end
	if Config.Aimbot.OnlyInMatch and not inSameMatch(plr) then return false end
	local f = Config.Aimbot.TeamFilter
	if f == "Asesinos" then return getRole(plr) == "murderer" end
	if f == "Sheriffs" then return getRole(plr) == "sheriff" end
	return true
end

local function getClosestTarget()
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local refPos = UserInputService:GetMouseLocation()
	if Config.Aimbot.FOVCenter then
		local vp = cam.ViewportSize
		refPos = Vector2.new(vp.X / 2, vp.Y / 2)
	end
	local fovRadius = Config.Aimbot.UseFOV and Config.Aimbot.FOVSize or math.huge
	local best, bestDist = nil, nil
	for _, plr in ipairs(Players:GetPlayers()) do
		if isAimbotEnemy(plr) then
			local part = resolveTargetPart(plr)
			if part then
				local pos3, onScreen = cam:WorldToViewportPoint(part.Position)
				if onScreen and pos3.Z > 0 then
					local screenPos = Vector2.new(pos3.X, pos3.Y)
					local dist = (screenPos - refPos).Magnitude
					if dist <= fovRadius then
						if not (Config.Aimbot.VisibleCheck and not isVisibleFrom(part, plr.Character)) then
							if not bestDist or dist < bestDist then
								best, bestDist = plr, dist
							end
						end
					end
				end
			end
		end
	end
	return best
end

local function aimStep(dt)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if not Config.Aimbot.Enabled then state.target = nil return end
	if Config.Aimbot.UseKeyOnly and not state.aimKeyHeld then state.target = nil return end
	local plr = getClosestTarget()
	state.target = plr
	if not plr then return end
	local part = resolveTargetPart(plr)
	if not part then return end
	local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
	if not ok or typeof(vel) ~= "Vector3" then vel = Vector3.new(0, 0, 0) end
	local hitPos = part.Position + (vel * Config.Aimbot.Prediction)
	local alpha = 1 - math.clamp(Config.Aimbot.Smoothness, 0, 100) / 100
	if alpha <= 0.001 then return end
	local goal = CFrame.new(cam.CFrame.Position, hitPos)
	cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end

--//==========================================================================
--//  HITBOX EXPANDER (agranda la hitbox del enemigo y se ve en verde)
--//  - Multiplica el tamano de las partes del cuerpo del enemigo SOLO en tu
--//    cliente, asi es mucho mas facil pegarle (sobre todo cuando salta).
--//  - Las partes van sin colision y sin masa para no buguear su fisica.
--//  - Con Visible activo, la hitbox se pinta de verde translucido.
--//==========================================================================

local HITBOX_PART_NAMES = {
	Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true,
	["Left Leg"] = true, ["Right Leg"] = true,
	UpperTorso = true, LowerTorso = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
	LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}

-- [Player] = { char = Character, parts = { [part] = { Size, Color, ... } }, scale, visible, ... }
local HITBOX_RECORDS = {}

local function restoreHitbox(plr)
	local rec = HITBOX_RECORDS[plr]
	if not rec then return end
	HITBOX_RECORDS[plr] = nil
	for part, orig in pairs(rec.parts) do
		pcall(function()
			if part and part.Parent then
				part.Size = orig.Size
				part.Color = orig.Color
				part.Material = orig.Material
				part.Transparency = orig.Transparency
				part.CanCollide = orig.CanCollide
				part.Massless = orig.Massless
			end
		end)
	end
	rec.parts = {}
end

local function applyHitbox(rec)
	local hb = Config.Aimbot.Hitbox
	local scale = math.clamp(tonumber(hb.Scale) or 2, 1, 3)
	local transparency = math.clamp(tonumber(hb.Transparency) or 0.55, 0, 1)
	for part, orig in pairs(rec.parts) do
		pcall(function()
			if not part.Parent then return end
			part.Size = orig.Size * scale
			part.CanCollide = false
			part.Massless = true
			if hb.Visible then
				part.Color = hb.Color
				part.Material = Enum.Material.Neon
				part.Transparency = transparency
			else
				part.Color = orig.Color
				part.Material = orig.Material
				part.Transparency = orig.Transparency
			end
		end)
	end
	rec.scale = scale
	rec.visible = hb.Visible
	rec.color = hb.Color
	rec.transparency = transparency
end

local function buildHitbox(plr)
	local char = getCharacter(plr)
	if not char then return end
	local rec = { char = char, parts = {} }
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and HITBOX_PART_NAMES[d.Name] then
			rec.parts[d] = {
				Size = d.Size,
				Color = d.Color,
				Material = d.Material,
				Transparency = d.Transparency,
				CanCollide = d.CanCollide,
				Massless = d.Massless,
			}
		end
	end
	if next(rec.parts) == nil then return end
	HITBOX_RECORDS[plr] = rec
	applyHitbox(rec)
end

local function hitboxNeedsApply(rec)
	local hb = Config.Aimbot.Hitbox
	local scale = math.clamp(tonumber(hb.Scale) or 2, 1, 3)
	local transparency = math.clamp(tonumber(hb.Transparency) or 0.55, 0, 1)
	return rec.scale ~= scale
		or rec.visible ~= hb.Visible
		or rec.color ~= hb.Color
		or rec.transparency ~= transparency
end

local function updateHitboxes()
	local hb = Config.Aimbot.Hitbox
	if not hb.Enabled then
		-- restaurar todo lo que se haya agrandado
		for _, plr in ipairs(Players:GetPlayers()) do
			restoreHitbox(plr)
		end
		return
	end
	-- restaurar los que dejaron de ser objetivo valido o cambiaron de personaje
	for plr, rec in pairs(HITBOX_RECORDS) do
		if rec.char ~= getCharacter(plr) or not isAimbotEnemy(plr) then
			restoreHitbox(plr)
		end
	end
	-- agrandar a todos los enemigos validos (mismos filtros que el aimbot)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and isAimbotEnemy(plr) then
			local rec = HITBOX_RECORDS[plr]
			if not rec then
				buildHitbox(plr)
			elseif hitboxNeedsApply(rec) then
				applyHitbox(rec)
			end
		end
	end
end

task.spawn(function()
	while state.alive do
		pcall(updateHitboxes)
		task.wait(0.1)
	end
end)

--//==========================================================================
--//  AUTO SHOT (dispara automaticamente al enemigo usando el remote del juego)
--//==========================================================================

local GUN_NAME_HINTS = { "revolver", "gun", "pistol", "shotgun", "rifle", "smg", "colt", "blaster" }

local function isGunTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	if tool:FindFirstChild("Fire") and tool:FindFirstChild("Reload") then return true end
	local n = string.lower(tool.Name)
	for _, kw in ipairs(GUN_NAME_HINTS) do
		if string.find(n, kw, 1, true) then return true end
	end
	return false
end

local function findGun()
	local char = LocalPlayer.Character
	if char then
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") and isGunTool(t) then return t, true end
		end
	end
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack") or LocalPlayer:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and isGunTool(t) then return t, false end
		end
	end
	return nil, false
end

local function acquireGun()
	local gun, equipped = findGun()
	if not gun then return nil, false end
	if equipped then return gun, true end
	if Config.AutoShoot.EquipGun then
		local now = tick()
		if now >= state.nextEquipTry then
			state.nextEquipTry = now + 0.5
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				pcall(function() hum:EquipTool(gun) end)
			end
		end
		return gun, false -- espera a que el arma termine de equiparse
	end
	return gun, true -- sin auto-equipar: se intenta disparar igual
end

local function getShootOrigin()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local ok, pos = pcall(function()
		return (hrp.CFrame * CFrame.new(0, 0, hrp.Size.Z / 2)).Position
	end)
	if ok and typeof(pos) == "Vector3" then return pos end
	return hrp.Position
end

local function resolveAutoPart(plr)
	local char = getCharacter(plr)
	if not char then return nil end
	local sel = Config.AutoShoot.Part
	if sel == "Auto" then
		return char:FindFirstChild("Head")
			or char:FindFirstChild("UpperTorso")
			or char:FindFirstChild("Torso")
			or char:FindFirstChild("HumanoidRootPart")
	end
	local name = (sel == "Pecho" and "UpperTorso") or (sel == "Raiz" and "HumanoidRootPart") or "Head"
	return char:FindFirstChild(name)
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("Head")
		or char:FindFirstChild("HumanoidRootPart")
end

local function isAutoShootEnemy(plr)
	if plr == LocalPlayer then return false end
	if hasForceField(plr) then return false end
	if isTeammate(plr) then return false end
	if Config.AutoShoot.OnlyInMatch and not inSameMatch(plr) then return false end
	local f = Config.AutoShoot.TeamFilter
	if f == "Asesinos" then return getRole(plr) == "murderer" end
	if f == "Sheriffs" then return getRole(plr) == "sheriff" end
	return true
end

local function getAutoShootTarget(cam)
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil end
	local vp = cam.ViewportSize
	local center = Vector2.new(vp.X / 2, vp.Y / 2)
	local fovRadius = Config.AutoShoot.FOV
	local maxRange = Config.AutoShoot.Range
	local best, bestDist = nil, nil
	for _, plr in ipairs(Players:GetPlayers()) do
		if isAutoShootEnemy(plr) and isAlive(plr) then
			local part = resolveAutoPart(plr)
			if part then
				local studs = (part.Position - myRoot.Position).Magnitude
				if maxRange <= 0 or studs <= maxRange then
					local pos3, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen and pos3.Z > 0 then
						local px = Vector2.new(pos3.X, pos3.Y)
						local distPx = (px - center).Magnitude
						if fovRadius <= 0 or distPx <= fovRadius then
							if not (Config.AutoShoot.VisibleCheck and not isVisibleFrom(part, plr.Character)) then
								if not bestDist or distPx < bestDist then
									best, bestDist = plr, distPx
								end
							end
						end
					end
				end
			end
		end
	end
	return best
end

local function fireGunAt(part, targetPos, origin, gun)
	local rs = game:GetService("ReplicatedStorage")
	local remotes = rs:FindFirstChild("Remotes")
	local shootGun = remotes and remotes:FindFirstChild("ShootGun")
	if shootGun and shootGun:IsA("RemoteEvent") then
		-- Juego actual: (origen, posicionObjetivo, parteObjetivo, posicionObjetivo)
		shootGun:FireServer(origin, targetPos, part, targetPos)
		return true
	end
	local shootOld = remotes and remotes:FindFirstChild("Shoot")
	if shootOld and shootOld:IsA("RemoteEvent") then
		-- Version anterior del juego: (vector, vector, parteObjetivo, vector)
		shootOld:FireServer(Vector3.new(1, 1, 1), Vector3.new(1, 1, 1), part, Vector3.new(1, 1, 1))
		return true
	end
	-- Ultimo recurso: activar el arma como un clic normal (requiere estar mirando al objetivo)
	if gun then
		pcall(function() gun:Activate() end)
		if mouse1click then pcall(mouse1click) end
		return true
	end
	return false
end

local function autoShootStep()
	if not Config.AutoShoot.Enabled then
		state.autoTarget = nil
		return
	end
	local myChar = LocalPlayer.Character
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myHum or myHum.Health <= 0 then
		state.autoTarget = nil
		return
	end
	if Config.AutoShoot.OnlyInMatch and gameUsesMatchAttr() and LocalPlayer:GetAttribute("Match") == nil then
		state.autoTarget = nil
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local gun, ready = acquireGun()
	if not gun or not ready then
		state.autoTarget = nil
		return
	end
	local target = getAutoShootTarget(cam)
	state.autoTarget = target
	if not target then return end
	local part = resolveAutoPart(target)
	if not part then return end
	local ok, vel = pcall(function() return part.AssemblyLinearVelocity end)
	if not ok or typeof(vel) ~= "Vector3" then vel = Vector3.new(0, 0, 0) end
	local targetPos = part.Position + (vel * Config.AutoShoot.Prediction)
	if Config.AutoShoot.LookAtTarget then
		cam.CFrame = CFrame.new(cam.CFrame.Position, targetPos)
	end
	local now = tick()
	if now < state.autoShootNext then return end
	local origin = getShootOrigin()
	if not origin then return end
	local fired = false
	pcall(function()
		fired = fireGunAt(part, targetPos, origin, gun)
	end)
	if fired then
		state.autoShootNext = now + math.max(Config.AutoShoot.FireRate, 0.05)
	end
end

--//==========================================================================
--//  ESP
--//==========================================================================

local espGui = nil
if not HAS_DRAWING then
	espGui = Instance.new("ScreenGui")
	espGui.Name = "PerpixDuelus_ESP_Fallback"
	espGui.ResetOnSpawn = false
	espGui.IgnoreGuiInset = true
	espGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	local ok = pcall(function() espGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok then espGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

local function safeRemoveDrawing(d)
	pcall(function() d:Remove() end)
	pcall(function() d:Destroy() end)
end

local function removeESP(plr)
	local o = ESP_OBJECTS[plr]
	if not o then return end
	ESP_OBJECTS[plr] = nil
	if o.box then safeRemoveDrawing(o.box) end
	if o.boxFill then safeRemoveDrawing(o.boxFill) end
	if o.name then safeRemoveDrawing(o.name) end
	if o.dist then safeRemoveDrawing(o.dist) end
	if o.tracer then safeRemoveDrawing(o.tracer) end
	if o.healthBack then safeRemoveDrawing(o.healthBack) end
	if o.healthFill then safeRemoveDrawing(o.healthFill) end
	if o.chams then pcall(function() o.chams:Destroy() end) end
	if o.guiFolder then pcall(function() o.guiFolder:Destroy() end) end
end

local function createESP(plr)
	if ESP_OBJECTS[plr] then return end
	local o = {}
	if HAS_DRAWING then
		o.box        = Drawing.new("Square")
		o.boxFill    = Drawing.new("Square")
		o.name       = Drawing.new("Text")
		o.dist       = Drawing.new("Text")
		o.tracer     = Drawing.new("Line")
		o.healthBack = Drawing.new("Square")
		o.healthFill = Drawing.new("Square")

		o.box.Thickness = math.max(Config.ESP.Thickness, 1)
		o.box.Filled = false
		o.box.Transparency = 1
		o.box.Visible = false

		o.boxFill.Filled = true
		o.boxFill.Transparency = 0.55
		o.boxFill.Visible = false

		o.name.Size = 14
		o.name.Center = true
		o.name.Outline = true
		o.name.OutlineColor = Color3.fromRGB(0, 0, 0)
		o.name.Font = 2
		o.name.Visible = false

		o.dist.Size = 12
		o.dist.Center = true
		o.dist.Outline = true
		o.dist.OutlineColor = Color3.fromRGB(0, 0, 0)
		o.dist.Font = 2
		o.dist.Visible = false

		o.tracer.Thickness = 1
		o.tracer.Visible = false

		o.healthBack.Filled = true
		o.healthBack.Color = Color3.fromRGB(15, 15, 15)
		o.healthBack.Visible = false

		o.healthFill.Filled = true
		o.healthFill.Visible = false
	else
		local folder = Instance.new("Folder")
		folder.Name = plr.Name .. "_esp"
		folder.Parent = espGui
		o.guiFolder = folder

		o.box = Instance.new("Frame")
		o.box.BackgroundTransparency = 1
		o.box.BorderSizePixel = 0
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 1.2
		stroke.Parent = o.box
		o.boxStroke = stroke

		o.boxFill = Instance.new("Frame")
		o.boxFill.BorderSizePixel = 0
		o.boxFill.BackgroundTransparency = 0.6

		o.name = Instance.new("TextLabel")
		o.name.BackgroundTransparency = 1
		o.name.Font = Enum.Font.GothamBold
		o.name.TextSize = 13
		o.name.TextStrokeTransparency = 0.2
		o.name.TextXAlignment = Enum.TextXAlignment.Center

		o.dist = Instance.new("TextLabel")
		o.dist.BackgroundTransparency = 1
		o.dist.Font = Enum.Font.Gotham
		o.dist.TextSize = 12
		o.dist.TextStrokeTransparency = 0.2
		o.dist.TextXAlignment = Enum.TextXAlignment.Center

		o.tracer = Instance.new("Frame")
		o.tracer.BorderSizePixel = 0
		o.tracer.AnchorPoint = Vector2.new(0.5, 0.5)

		o.healthBack = Instance.new("Frame")
		o.healthBack.BorderSizePixel = 0
		o.healthBack.BackgroundColor3 = Color3.fromRGB(15, 15, 15)

		o.healthFill = Instance.new("Frame")
		o.healthFill.BorderSizePixel = 0

		for _, inst in ipairs({ o.box, o.boxFill, o.name, o.dist, o.tracer, o.healthBack, o.healthFill }) do
			inst.Visible = false
			inst.Parent = folder
		end
	end
	ESP_OBJECTS[plr] = o
end

local function setBoxVisible(o, visible)
	if o.box then o.box.Visible = visible and Config.ESP.Boxes end
	if o.boxFill then o.boxFill.Visible = visible and Config.ESP.FilledBoxes end
	if o.name then o.name.Visible = visible and Config.ESP.Names end
	if o.dist then o.dist.Visible = visible and Config.ESP.Distance end
	if o.tracer then o.tracer.Visible = visible and Config.ESP.Tracers end
	if o.healthBack then o.healthBack.Visible = visible and Config.ESP.HealthBar end
	if o.healthFill then o.healthFill.Visible = visible and Config.ESP.HealthBar end
end

local function updateESP(plr, o)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local root = getRoot(plr)
	local head = getHead(plr)
	local hum = getHumanoid(plr)
	local char = getCharacter(plr)
	local enabled = Config.ESP.Enabled and plr ~= LocalPlayer and root ~= nil and head ~= nil and isAlive(plr)
	local dist = 0
	if root then
		dist = (cam.CFrame.Position - root.Position).Magnitude
	end

	local color, role = getEspColor(plr)

	if enabled and Config.ESP.MaxDistance > 0 and dist > Config.ESP.MaxDistance then
		enabled = false
	end

	-- Chams (Highlight): se destruyen solos cuando el ESP o los chams se apagan
	if enabled and Config.ESP.Chams and char then
		if not o.chams or o.chams.Parent ~= char then
			if o.chams then pcall(function() o.chams:Destroy() end) end
			o.chams = Instance.new("Highlight")
			o.chams.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			o.chams.OutlineTransparency = 0
			o.chams.Parent = char
		end
		o.chams.FillColor = color
		o.chams.OutlineColor = color
		o.chams.FillTransparency = math.clamp(Config.ESP.ChamsFill, 0, 1)
	else
		if o.chams then
			pcall(function() o.chams:Destroy() end)
			o.chams = nil
		end
	end

	if not enabled then
		setBoxVisible(o, false)
		return
	end

	-- Proyeccion de la caja (top/bottom segun el tamano real del modelo)
	local sizeVec = Vector3.new(2, 5, 1)
	pcall(function()
		if char then sizeVec = char:GetExtentsSize() end
	end)
	sizeVec = Vector3.new(math.max(sizeVec.X, 1), math.max(sizeVec.Y, 3), math.max(sizeVec.Z, 1))

	local topP, topOn = cam:WorldToViewportPoint(root.Position + Vector3.new(0, sizeVec.Y / 2, 0))
	local botP, botOn = cam:WorldToViewportPoint(root.Position - Vector3.new(0, sizeVec.Y / 2, 0))
	if (not topOn and not botOn) or topP.Z <= 0 or botP.Z <= 0 then
		setBoxVisible(o, false)
		return
	end

	local cx = topP.X
	local boxH = math.abs(botP.Y - topP.Y)
	local boxW = boxH * (sizeVec.X / sizeVec.Y)
	if boxH < 6 or boxW < 3 then
		setBoxVisible(o, false)
		return
	end

	local left = cx - boxW / 2
	local top = math.min(topP.Y, botP.Y)

	setBoxVisible(o, true)

	if HAS_DRAWING then
		if o.box and o.box.Visible then
			o.box.Size = Vector2.new(boxW, boxH)
			o.box.Position = Vector2.new(left, top)
			o.box.Color = color
			o.box.Thickness = math.max(Config.ESP.Thickness, 1)
		end
		if o.boxFill and o.boxFill.Visible then
			o.boxFill.Size = Vector2.new(boxW, boxH)
			o.boxFill.Position = Vector2.new(left, top)
			o.boxFill.Color = color
		end
		if o.name and o.name.Visible then
			o.name.Text = getEspTag(plr) .. plr.Name
			o.name.Position = Vector2.new(cx, top - 17)
			o.name.Color = color
		end
		if o.dist and o.dist.Visible then
			o.dist.Text = string.format("%dm", math.floor(dist + 0.5))
			o.dist.Position = Vector2.new(cx, top + boxH + 2)
			o.dist.Color = color
		end
		if o.tracer and o.tracer.Visible then
			local viewport = cam.ViewportSize
			o.tracer.From = Vector2.new(viewport.X / 2, viewport.Y)
			o.tracer.To = Vector2.new(cx, top + boxH)
			o.tracer.Color = color
			o.tracer.Thickness = math.max(Config.ESP.Thickness, 1)
		end
		if o.healthBack and o.healthBack.Visible then
			local barW = 3
			o.healthBack.Size = Vector2.new(barW, boxH)
			o.healthBack.Position = Vector2.new(left - 6, top)
			local hpFrac = 0
			if hum then hpFrac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) end
			local fillH = boxH * hpFrac
			o.healthFill.Size = Vector2.new(barW, fillH)
			o.healthFill.Position = Vector2.new(left - 6, top + (boxH - fillH))
			o.healthFill.Color = Color3.fromRGB(math.floor(255 * (1 - hpFrac)), math.floor(230 * hpFrac), 40)
		end
	else
		-- Fallback de ESP con frames (ejecutores sin Drawing)
		if o.box and o.box.Visible then
			o.box.Position = UDim2.fromOffset(left, top)
			o.box.Size = UDim2.fromOffset(boxW, boxH)
			o.box.BackgroundTransparency = Config.ESP.FilledBoxes and 0.75 or 1
			o.boxStroke.Color = color
			o.boxStroke.Thickness = math.max(Config.ESP.Thickness, 1)
		end
		if o.boxFill and o.boxFill.Visible then
			o.boxFill.Position = UDim2.fromOffset(left, top)
			o.boxFill.Size = UDim2.fromOffset(boxW, boxH)
			o.boxFill.BackgroundColor3 = color
		end
		if o.name and o.name.Visible then
			o.name.Text = getEspTag(plr) .. plr.Name
			o.name.Position = UDim2.fromOffset(cx - 100, top - 18)
			o.name.Size = UDim2.fromOffset(200, 16)
			o.name.TextColor3 = color
		end
		if o.dist and o.dist.Visible then
			o.dist.Text = string.format("%dm", math.floor(dist + 0.5))
			o.dist.Position = UDim2.fromOffset(cx - 50, top + boxH + 2)
			o.dist.Size = UDim2.fromOffset(100, 14)
			o.dist.TextColor3 = color
		end
		if o.tracer and o.tracer.Visible then
			local viewport = cam.ViewportSize
			local a = Vector2.new(viewport.X / 2, viewport.Y)
			local b = Vector2.new(cx, top + boxH)
			local mid = (a + b) / 2
			local len = (b - a).Magnitude
			o.tracer.Position = UDim2.fromOffset(mid.X, mid.Y)
			o.tracer.Size = UDim2.fromOffset(len, math.max(Config.ESP.Thickness, 1))
			o.tracer.Rotation = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
			o.tracer.BackgroundColor3 = color
		end
		if o.healthBack and o.healthBack.Visible then
			o.healthBack.Position = UDim2.fromOffset(left - 6, top)
			o.healthBack.Size = UDim2.fromOffset(3, boxH)
			local hpFrac2 = 0
			if hum then hpFrac2 = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) end
			local fillH2 = boxH * hpFrac2
			o.healthFill.Position = UDim2.fromOffset(left - 6, top + (boxH - fillH2))
			o.healthFill.Size = UDim2.fromOffset(3, fillH2)
			o.healthFill.BackgroundColor3 = Color3.fromRGB(math.floor(255 * (1 - hpFrac2)), math.floor(230 * hpFrac2), 40)
		end
	end
end

--//==========================================================================
--//  CIRCULO DE FOV
--//==========================================================================

local fovCircle = nil
if HAS_DRAWING then
	fovCircle = Drawing.new("Circle")
	fovCircle.Thickness = 1
	fovCircle.NumSides = 64
	fovCircle.Filled = false
	fovCircle.Transparency = 1
	fovCircle.Visible = false
	table.insert(DRAWINGS, fovCircle)
end
local fovFrame = nil -- fallback sin Drawing (se crea junto a la UI)

local function updateFOVCircle()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local visible = Config.Aimbot.Enabled and Config.Aimbot.ShowFOV and Config.Aimbot.UseFOV
	local pos
	if Config.Aimbot.FOVCenter then
		local vp = cam.ViewportSize
		pos = Vector2.new(vp.X / 2, vp.Y / 2)
	else
		pos = UserInputService:GetMouseLocation()
	end
	if fovCircle then
		fovCircle.Position = pos
		fovCircle.Radius = Config.Aimbot.FOVSize
		fovCircle.Color = Config.Aimbot.FOVColor
		fovCircle.Visible = visible
	end
	if fovFrame then
		fovFrame.Visible = visible and not HAS_DRAWING
		if fovFrame.Visible then
			fovFrame.Position = UDim2.fromOffset(pos.X - Config.Aimbot.FOVSize, pos.Y - Config.Aimbot.FOVSize)
			fovFrame.Size = UDim2.fromOffset(Config.Aimbot.FOVSize * 2, Config.Aimbot.FOVSize * 2)
			fovFrame.UIStroke.Color = Config.Aimbot.FOVColor
		end
	end
end

--//==========================================================================
--//  INTERFAZ (UI propia, sin librerias externas)
--//==========================================================================

local UI = {
	Bg        = Config.Theme.Background, -- negro
	Panel     = Config.Theme.Panel,
	Element   = Config.Theme.Element,
	Stroke    = Config.Theme.Stroke,
	Text      = Config.Theme.Text,
	TextDim   = Config.Theme.TextDim,
	Accent    = Config.Theme.Accent,
	Font      = Enum.Font.Gotham,
	FontBold  = Enum.Font.GothamBold,
}

local gui = Instance.new("ScreenGui")
gui.Name = "PerpixDuelus_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
local parented = pcall(function()
	gui.Parent = (gethui and gethui()) or game:GetService("CoreGui")
end)
if not parented then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local function mk(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local main = mk("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(580, 400),
	Position = UDim2.new(0.5, -290, 0.5, -200),
	BackgroundColor3 = UI.Bg,
	BorderSizePixel = 0,
	Active = true,
	Draggable = true,
}, gui)
local mainCorner = mk("UICorner", { CornerRadius = UDim.new(0, 10) }, main)
mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, main)

--// Fondo de estrellas (se dibuja sobre el fondo negro y detras de los demas elementos)
local starLayer = mk("Frame", {
	Name = "Stars",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Active = false,
}, main)
local starCorner = mk("UICorner", { CornerRadius = UDim.new(0, 10) }, starLayer)

local STARS = {}
local starRebuildPending = false

local function rebuildStars()
	if not starLayer then return end
	for _, s in ipairs(STARS) do
		pcall(function() s.frame:Destroy() end)
	end
	STARS = {}
	if not Config.Theme.Stars.Enabled then return end
	local count = math.clamp(math.floor(Config.Theme.Stars.Count), 5, 150)
	local w = math.max(main.AbsoluteSize.X, 580)
	local h = math.max(main.AbsoluteSize.Y, 400)
	for i = 1, count do
		local f = Instance.new("Frame")
		f.Name = "Star"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = Config.Theme.Stars.Color
		f.BorderSizePixel = 0
		f.Active = false
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
		f.Parent = starLayer
		local s = { frame = f }
		s.size = 1 + math.random() * 2
		s.x = math.random() * w
		s.y = math.random() * h
		s.speedFactor = 0.35 + math.random() * 0.9
		s.phase = math.random() * math.pi * 2
		f.Size = UDim2.fromOffset(s.size, s.size)
		f.Position = UDim2.fromOffset(s.x, s.y)
		f.BackgroundTransparency = 0.25 + math.random() * 0.45
		table.insert(STARS, s)
	end
end

local function requestRebuildStars()
	if starRebuildPending then return end
	starRebuildPending = true
	task.delay(0.1, function()
		starRebuildPending = false
		rebuildStars()
	end)
end

local function updateStars(dt)
	if not Config.Theme.Stars.Enabled then return end
	if #STARS == 0 or not main.Visible then return end
	local speed = Config.Theme.Stars.Speed
	local vp = main.AbsoluteSize
	local w = math.max(vp.X, 1)
	local h = math.max(vp.Y, 1)
	local t = tick()
	local twinkle = Config.Theme.Stars.Twinkle
	for _, s in ipairs(STARS) do
		s.y = s.y + (speed * 14 * s.speedFactor) * dt
		if s.y > h + 4 then
			s.y = -4
			s.x = math.random() * w
		end
		if s.x > w then s.x = math.random() * w end
		s.frame.Position = UDim2.fromOffset(s.x, s.y)
		if twinkle then
			s.frame.BackgroundTransparency = 0.2 + 0.45 * (0.5 + 0.5 * math.sin(t * (1.2 + s.speedFactor) + s.phase))
		end
	end
end

local topbar = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = UI.Panel,
	BorderSizePixel = 0,
}, main)
local topbarCorner = mk("UICorner", { CornerRadius = UDim.new(0, 10) }, topbar)

mk("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 12, 0, 0),
	Size = UDim2.new(0.7, 0, 1, 0),
	Font = UI.FontBold,
	Text = "PERPIXDUELUS " .. VERSION_TEXT .. "  |  Murderers VS Sheriffs",
	TextSize = 14,
	TextColor3 = UI.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
}, topbar)

mk("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0.7, 0, 0, 0),
	Size = UDim2.new(0.3, -40, 1, 0),
	Font = UI.Font,
	Text = ExecutorName,
	TextSize = 12,
	TextColor3 = UI.TextDim,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, topbar)

local closeBtn = mk("TextButton", {
	Size = UDim2.fromOffset(26, 26),
	Position = UDim2.new(1, -30, 0.5, -13),
	BackgroundColor3 = Color3.fromRGB(200, 60, 60),
	Font = UI.FontBold,
	Text = "X",
	TextSize = 14,
	TextColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	AutoButtonColor = false,
}, topbar)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, closeBtn)

local tabColumn = mk("Frame", {
	Position = UDim2.new(0, 8, 0, 42),
	Size = UDim2.new(0, 130, 1, -50),
	BackgroundColor3 = UI.Panel,
	BorderSizePixel = 0,
}, main)
local tabCorner = mk("UICorner", { CornerRadius = UDim.new(0, 8) }, tabColumn)
mk("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, tabColumn)
mk("UIPadding", { PaddingTop = UDim.new(0, 8) }, tabColumn)

local contentHolder = mk("Frame", {
	Position = UDim2.new(0, 146, 0, 42),
	Size = UDim2.new(1, -154, 1, -50),
	BackgroundTransparency = 1,
}, main)

local TABS = {}
local TAB_BUTTONS = {}
local UI_REFRESH = {}

local function refreshAllUI()
	for _, fn in ipairs(UI_REFRESH) do
		pcall(fn)
	end
end

local function makeTab(name)
	local sf = mk("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = UI.Accent,
		Visible = false,
	}, contentHolder)
	mk("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sf)

	local btn = mk("TextButton", {
		Size = UDim2.new(1, -12, 0, 30),
		BackgroundColor3 = UI.Element,
		Font = UI.FontBold,
		Text = name,
		TextSize = 13,
		TextColor3 = UI.Text,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, tabColumn)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)

	TABS[name] = sf
	TAB_BUTTONS[name] = btn
	return sf
end

local function selectTab(name)
	state.currentTab = name
	for tabName, sf in pairs(TABS) do
		sf.Visible = (tabName == name)
		local btn = TAB_BUTTONS[tabName]
		btn.BackgroundColor3 = (tabName == name) and UI.Accent or UI.Element
	end
end

-- Componentes -------------------------------------------------------------

local function section(parent, text)
	local f = mk("Frame", {
		Size = UDim2.new(1, -8, 0, 22),
		BackgroundTransparency = 1,
		LayoutOrder = (#parent:GetChildren() + 1),
	}, parent)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Font = UI.FontBold,
		Text = string.upper(text),
		TextSize = 12,
		TextColor3 = UI.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	mk("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = UI.Stroke,
		BorderSizePixel = 0,
	}, f)
end

local function elementRow(parent, height)
	local order = #parent:GetChildren() + 1
	local f = mk("Frame", {
		Size = UDim2.new(1, -8, 0, height or 30),
		BackgroundColor3 = UI.Element,
		BorderSizePixel = 0,
		LayoutOrder = order,
	}, parent)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, f)
	return f, order
end

local function toggle(parent, text, getKey, setKey)
	local f = elementRow(parent, 30)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, f)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Font = UI.Font,
		Text = text,
		TextSize = 13,
		TextColor3 = UI.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, f)
	local box = mk("Frame", {
		Position = UDim2.new(1, -28, 0.5, -9),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = UI.Element,
		BorderSizePixel = 0,
	}, f)
	mk("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
	mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, box)
	local dot = mk("Frame", {
		Position = UDim2.new(0.5, -4, 0.5, -4),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, box)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)

	local function render()
		local stateOn = getKey()
		box.BackgroundColor3 = stateOn and UI.Accent or UI.Element
		dot.Visible = stateOn
	end
	btn.MouseButton1Click:Connect(function()
		setKey(not getKey())
		render()
		queueSave()
	end)
	render()
	table.insert(UI_REFRESH, render) -- permite refrescar el toggle con teclas rapidas
	return render
end

local function slider(parent, text, min, max, step, getKey, setKey)
	local f = elementRow(parent, 42)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 3),
		Size = UDim2.new(1, -20, 0, 16),
		Font = UI.Font,
		Text = text,
		TextSize = 12,
		TextColor3 = UI.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	local bar = mk("Frame", {
		Position = UDim2.new(0, 10, 1, -14),
		Size = UDim2.new(1, -20, 0, 6),
		BackgroundColor3 = Color3.fromRGB(22, 22, 30),
		BorderSizePixel = 0,
	}, f)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fillBar = mk("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = UI.Accent,
		BorderSizePixel = 0,
	}, bar)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, fillBar)
	local dot = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, bar)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)

	local fmt = (step < 1) and "%.2f" or "%.0f"
	local dragging = false

	local function render()
		local v = getKey()
		local rel = (v - min) / (max - min)
		fillBar.Size = UDim2.new(math.clamp(rel, 0, 1), 0, 1, 0)
		dot.Position = UDim2.new(math.clamp(rel, 0, 1), 0, 0.5, 0)
		label.Text = string.format("%s: " .. fmt, text, v)
	end

	local function setFromInput(io)
		local rel = (io.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)
		rel = math.clamp(rel, 0, 1)
		local v = min + rel * (max - min)
		v = math.floor(v / step + 0.5) * step
		v = math.clamp(v, min, max)
		setKey(v)
		render()
		queueSave()
	end

	bar.InputBegan:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromInput(io)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(io)
		if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch) then
			setFromInput(io)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	render()
end

-- Popups (se cierran al hacer clic fuera, sin romper el clic en las opciones)
local activePopup = nil
local activeCatcher = nil

local function closePopup()
	if activePopup then
		pcall(function() activePopup:Destroy() end)
		activePopup = nil
	end
	if activeCatcher then
		pcall(function() activeCatcher:Destroy() end)
		activeCatcher = nil
	end
end

local function openPopup(anchorBtn, buildContent)
	closePopup()
	local catcher = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 40,
	}, gui)
	local popup = mk("Frame", {
		Position = UDim2.fromOffset(anchorBtn.AbsolutePosition.X, anchorBtn.AbsolutePosition.Y + anchorBtn.AbsoluteSize.Y + 4),
		Size = UDim2.fromOffset(200, 10),
		BackgroundColor3 = UI.Panel,
		BorderSizePixel = 0,
		ZIndex = 50,
	}, gui)
	mk("UICorner", { CornerRadius = UDim.new(0, 8) }, popup)
	mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, popup)
	activePopup = popup
	activeCatcher = catcher
	catcher.MouseButton1Click:Connect(function()
		closePopup()
	end)
	local height = buildContent(popup)
	if type(height) == "number" then
		popup.Size = UDim2.fromOffset(200, height)
	end
	return popup
end

local function dropdown(parent, text, options, getKey, setKey)
	local f = elementRow(parent, 30)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = UI.Element,
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextSize = 13,
		TextColor3 = UI.Text,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	mk("UIPadding", { PaddingLeft = UDim.new(0, 10) }, btn)
	local function render()
		btn.Text = text .. ":  " .. tostring(getKey())
	end
	btn.MouseButton1Click:Connect(function()
		openPopup(btn, function(popup)
			mk("UIListLayout", { Padding = UDim.new(0, 2) }, popup)
			mk("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, popup)
			for _, opt in ipairs(options) do
				local ob = mk("TextButton", {
					Size = UDim2.new(1, 0, 0, 22),
					BackgroundColor3 = (opt == getKey()) and UI.Accent or UI.Element,
					Font = UI.Font,
					Text = tostring(opt),
					TextSize = 12,
					TextColor3 = UI.Text,
					BorderSizePixel = 0,
					AutoButtonColor = false,
					ZIndex = 51,
				}, popup)
				mk("UICorner", { CornerRadius = UDim.new(0, 5) }, ob)
				ob.MouseButton1Click:Connect(function()
					setKey(opt)
					render()
					queueSave()
					closePopup()
				end)
			end
			return (#options * 24) + 12
		end)
	end)
	render()
end

local PRESET_COLORS = {
	Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 140, 60), Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(90, 220, 90), Color3.fromRGB(60, 200, 200), Color3.fromRGB(60, 130, 255),
	Color3.fromRGB(150, 90, 255), Color3.fromRGB(255, 90, 200), Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(200, 200, 200), Color3.fromRGB(120, 120, 130), Color3.fromRGB(0, 0, 0),
}

local function colorPicker(parent, text, getKey, setKey)
	local f = elementRow(parent, 30)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, f)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Font = UI.Font,
		Text = text,
		TextSize = 13,
		TextColor3 = UI.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	local swatch = mk("Frame", {
		Position = UDim2.new(1, -32, 0.5, -10),
		Size = UDim2.fromOffset(20, 20),
		BorderSizePixel = 0,
	}, f)
	mk("UICorner", { CornerRadius = UDim.new(0, 5) }, swatch)
	mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, swatch)

	local function render()
		swatch.BackgroundColor3 = getKey()
	end
	btn.MouseButton1Click:Connect(function()
		openPopup(swatch, function(popup)
			mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, popup)
			mk("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, popup)
			local grid = mk("Frame", {
				Size = UDim2.new(1, 0, 0, 70),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				ZIndex = 51,
			}, popup)
			mk("UIGridLayout", {
				CellSize = UDim2.fromOffset(20, 20),
				CellPadding = UDim2.fromOffset(4, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}, grid)
			for _, c in ipairs(PRESET_COLORS) do
				local cb = mk("TextButton", {
					BackgroundColor3 = c,
					BorderSizePixel = 0,
					Text = "",
					AutoButtonColor = false,
					ZIndex = 51,
				}, grid)
				mk("UICorner", { CornerRadius = UDim.new(0, 4) }, cb)
				cb.MouseButton1Click:Connect(function()
					setKey(c)
					render()
					queueSave()
					closePopup()
				end)
			end
			return 86
		end)
	end)
	render()
end

local function keybind(parent, text, getKey, setKey)
	local f = elementRow(parent, 30)
	local btn = mk("TextButton", {
		Position = UDim2.new(1, -92, 0.5, -12),
		Size = UDim2.fromOffset(82, 24),
		BackgroundColor3 = UI.Panel,
		Font = UI.Font,
		Text = getKey().Name,
		TextSize = 12,
		TextColor3 = UI.Text,
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, f)
	mk("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)
	mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, btn)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -110, 1, 0),
		Font = UI.Font,
		Text = text,
		TextSize = 13,
		TextColor3 = UI.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, f)
	local function render()
		btn.Text = getKey().Name
	end
	btn.MouseButton1Click:Connect(function()
		btn.Text = "..."
		state.capturing = function(key)
			setKey(key)
			render()
			queueSave()
		end
		state.captureCancel = render
	end)
	render()
end

local function button(parent, text, callback)
	local f = elementRow(parent, 30)
	local btn = mk("TextButton", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = UI.Element,
		BackgroundTransparency = 1,
		Font = UI.FontBold,
		Text = text,
		TextSize = 13,
		TextColor3 = UI.Text,
		AutoButtonColor = true,
	}, f)
	btn.MouseButton1Click:Connect(callback)
	return btn
end

--//==========================================================================
--//  CONSTRUCCION DE PESTANAS
--//==========================================================================

local tabAim = makeTab("Aimbot")
local tabShoot = makeTab("Auto Shot")
local tabEsp = makeTab("ESP")
local tabSet = makeTab("Ajustes")

-- ---- Aimbot ----
section(tabAim, "Aimbot")
toggle(tabAim, "Activar aimbot",
	function() return Config.Aimbot.Enabled end,
	function(v) Config.Aimbot.Enabled = v end)
dropdown(tabAim, "Parte", { "Cabeza", "Pecho", "Raiz", "Auto" },
	function() return Config.Aimbot.TargetPart end,
	function(v) Config.Aimbot.TargetPart = v end)
dropdown(tabAim, "Objetivos", { "Todos", "Asesinos", "Sheriffs" },
	function() return Config.Aimbot.TeamFilter end,
	function(v) Config.Aimbot.TeamFilter = v end)
toggle(tabAim, "Ignorar companeros (solo equipo enemigo)",
	function() return Config.Aimbot.IgnoreTeammates end,
	function(v) Config.Aimbot.IgnoreTeammates = v end)
toggle(tabAim, "Solo jugadores de mi duelo",
	function() return Config.Aimbot.OnlyInMatch end,
	function(v) Config.Aimbot.OnlyInMatch = v end)
slider(tabAim, "Suavizado", 0, 100, 1,
	function() return Config.Aimbot.Smoothness end,
	function(v) Config.Aimbot.Smoothness = v end)
slider(tabAim, "Prediccion", 0, 1, 0.05,
	function() return Config.Aimbot.Prediction end,
	function(v) Config.Aimbot.Prediction = v end)
toggle(tabAim, "Chequeo de visibilidad",
	function() return Config.Aimbot.VisibleCheck end,
	function(v) Config.Aimbot.VisibleCheck = v end)

section(tabAim, "FOV")
toggle(tabAim, "Limitar por FOV",
	function() return Config.Aimbot.UseFOV end,
	function(v) Config.Aimbot.UseFOV = v end)
slider(tabAim, "Tamano FOV", 30, 600, 5,
	function() return Config.Aimbot.FOVSize end,
	function(v) Config.Aimbot.FOVSize = v end)
toggle(tabAim, "Mostrar circulo",
	function() return Config.Aimbot.ShowFOV end,
	function(v) Config.Aimbot.ShowFOV = v end)
toggle(tabAim, "FOV centrado",
	function() return Config.Aimbot.FOVCenter end,
	function(v) Config.Aimbot.FOVCenter = v end)
colorPicker(tabAim, "Color FOV",
	function() return Config.Aimbot.FOVColor end,
	function(v) Config.Aimbot.FOVColor = v end)

section(tabAim, "Tecla de apuntado")
toggle(tabAim, "Solo mientras se mantiene la tecla",
	function() return Config.Aimbot.UseKeyOnly end,
	function(v) Config.Aimbot.UseKeyOnly = v end)
keybind(tabAim, "Tecla aimbot",
	function() return Config.Aimbot.AimKey end,
	function(v) Config.Aimbot.AimKey = v end)

section(tabAim, "Hitbox (mas facil de golpear)")
toggle(tabAim, "Agrandar hitbox del enemigo",
	function() return Config.Aimbot.Hitbox.Enabled end,
	function(v) Config.Aimbot.Hitbox.Enabled = v end)
slider(tabAim, "Escala de la hitbox", 1, 3, 0.1,
	function() return Config.Aimbot.Hitbox.Scale end,
	function(v) Config.Aimbot.Hitbox.Scale = v end)
toggle(tabAim, "Hitbox visible en verde",
	function() return Config.Aimbot.Hitbox.Visible end,
	function(v) Config.Aimbot.Hitbox.Visible = v end)
colorPicker(tabAim, "Color de la hitbox",
	function() return Config.Aimbot.Hitbox.Color end,
	function(v) Config.Aimbot.Hitbox.Color = v end)
slider(tabAim, "Transparencia hitbox", 0, 0.9, 0.05,
	function() return Config.Aimbot.Hitbox.Transparency end,
	function(v) Config.Aimbot.Hitbox.Transparency = v end)

-- ---- Auto Shot (pestana independiente) ----
section(tabShoot, "Auto Shot")
toggle(tabShoot, "Activar auto shot",
	function() return Config.AutoShoot.Enabled end,
	function(v) Config.AutoShoot.Enabled = v end)
keybind(tabShoot, "Tecla rapida auto shot",
	function() return Config.AutoShoot.ToggleKey end,
	function(v) Config.AutoShoot.ToggleKey = v end)
dropdown(tabShoot, "Parte", { "Cabeza", "Pecho", "Raiz", "Auto" },
	function() return Config.AutoShoot.Part end,
	function(v) Config.AutoShoot.Part = v end)
dropdown(tabShoot, "Objetivos", { "Todos", "Asesinos", "Sheriffs" },
	function() return Config.AutoShoot.TeamFilter end,
	function(v) Config.AutoShoot.TeamFilter = v end)
slider(tabShoot, "Alcance en studs (0 = infinito)", 0, 2000, 25,
	function() return Config.AutoShoot.Range end,
	function(v) Config.AutoShoot.Range = v end)
slider(tabShoot, "FOV en pixeles (0 = pantalla completa)", 0, 600, 5,
	function() return Config.AutoShoot.FOV end,
	function(v) Config.AutoShoot.FOV = v end)
slider(tabShoot, "Cadencia entre disparos (seg)", 0.05, 2, 0.05,
	function() return Config.AutoShoot.FireRate end,
	function(v) Config.AutoShoot.FireRate = v end)
slider(tabShoot, "Prediccion de movimiento", 0, 1, 0.05,
	function() return Config.AutoShoot.Prediction end,
	function(v) Config.AutoShoot.Prediction = v end)

section(tabShoot, "Comportamiento")
toggle(tabShoot, "Equipar arma automaticamente",
	function() return Config.AutoShoot.EquipGun end,
	function(v) Config.AutoShoot.EquipGun = v end)
toggle(tabShoot, "Chequeo de visibilidad",
	function() return Config.AutoShoot.VisibleCheck end,
	function(v) Config.AutoShoot.VisibleCheck = v end)
toggle(tabShoot, "Mirar al objetivo al disparar",
	function() return Config.AutoShoot.LookAtTarget end,
	function(v) Config.AutoShoot.LookAtTarget = v end)
toggle(tabShoot, "Solo jugadores de mi duelo",
	function() return Config.AutoShoot.OnlyInMatch end,
	function(v) Config.AutoShoot.OnlyInMatch = v end)

-- ---- ESP ----
section(tabEsp, "General")
toggle(tabEsp, "Activar ESP",
	function() return Config.ESP.Enabled end,
	function(v) Config.ESP.Enabled = v end)
keybind(tabEsp, "Tecla rapida ESP",
	function() return Config.ESP.ToggleKey end,
	function(v) Config.ESP.ToggleKey = v end)
slider(tabEsp, "Grosor", 1, 4, 0.5,
	function() return Config.ESP.Thickness end,
	function(v) Config.ESP.Thickness = v end)
slider(tabEsp, "Distancia maxima (0 = infinita)", 0, 2000, 25,
	function() return Config.ESP.MaxDistance end,
	function(v) Config.ESP.MaxDistance = v end)

section(tabEsp, "Elementos")
toggle(tabEsp, "Cajas",
	function() return Config.ESP.Boxes end,
	function(v) Config.ESP.Boxes = v end)
toggle(tabEsp, "Cajas rellenas",
	function() return Config.ESP.FilledBoxes end,
	function(v) Config.ESP.FilledBoxes = v end)
toggle(tabEsp, "Tracers",
	function() return Config.ESP.Tracers end,
	function(v) Config.ESP.Tracers = v end)
toggle(tabEsp, "Nombres",
	function() return Config.ESP.Names end,
	function(v) Config.ESP.Names = v end)
toggle(tabEsp, "Distancia",
	function() return Config.ESP.Distance end,
	function(v) Config.ESP.Distance = v end)
toggle(tabEsp, "Barra de vida",
	function() return Config.ESP.HealthBar end,
	function(v) Config.ESP.HealthBar = v end)
toggle(tabEsp, "Chams (Highlight)",
	function() return Config.ESP.Chams end,
	function(v) Config.ESP.Chams = v end)
slider(tabEsp, "Transparencia chams", 0, 0.9, 0.05,
	function() return Config.ESP.ChamsFill end,
	function(v) Config.ESP.ChamsFill = v end)

section(tabEsp, "Colores por rol")
colorPicker(tabEsp, "Asesinos",
	function() return Config.ESP.ColorMurderer end,
	function(v) Config.ESP.ColorMurderer = v end)
colorPicker(tabEsp, "Sheriffs",
	function() return Config.ESP.ColorSheriff end,
	function(v) Config.ESP.ColorSheriff = v end)
colorPicker(tabEsp, "Neutrales",
	function() return Config.ESP.ColorNeutral end,
	function(v) Config.ESP.ColorNeutral = v end)
toggle(tabEsp, "Arcoiris",
	function() return Config.ESP.Rainbow end,
	function(v) Config.ESP.Rainbow = v end)

-- ---- Ajustes ----
section(tabSet, "Menu")
keybind(tabSet, "Tecla del menu",
	function() return Config.Menu.ToggleKey end,
	function(v) Config.Menu.ToggleKey = v end)
button(tabSet, "Guardar configuracion ahora", function()
	saveConfig()
	notify("PERPIXDUELUS", "Configuracion guardada", 2)
end)
button(tabSet, "Restablecer valores", function()
	local menuKey = Config.Menu.ToggleKey
	local espKey = Config.ESP.ToggleKey
	local autoKey = Config.AutoShoot.ToggleKey
	local mobX, mobY, mobLocked = Config.Mobile.X, Config.Mobile.Y, Config.Mobile.Locked
	Config = deepCopy(DEFAULT_CONFIG)
	Config.Menu.ToggleKey = menuKey
	Config.ESP.ToggleKey = espKey
	Config.AutoShoot.ToggleKey = autoKey
	Config.Mobile.X = mobX
	Config.Mobile.Y = mobY
	Config.Mobile.Locked = mobLocked
	if genv.PERPIXDUELUS then genv.PERPIXDUELUS.Config = Config end
	refreshAllUI()
	requestRebuildStars()
	queueSave()
	notify("PERPIXDUELUS", "Valores restablecidos (recarga el script para aplicar el tema)", 4)
end)
button(tabSet, "Descargar script (destruir)", function()
	destroyAll()
end)

section(tabSet, "Fondo negro con estrellas")
toggle(tabSet, "Mostrar estrellas",
	function() return Config.Theme.Stars.Enabled end,
	function(v)
		Config.Theme.Stars.Enabled = v
		requestRebuildStars()
	end)
slider(tabSet, "Cantidad de estrellas", 5, 150, 1,
	function() return Config.Theme.Stars.Count end,
	function(v)
		Config.Theme.Stars.Count = v
		requestRebuildStars()
	end)
slider(tabSet, "Velocidad de las estrellas", 0, 4, 0.25,
	function() return Config.Theme.Stars.Speed end,
	function(v) Config.Theme.Stars.Speed = v end)
toggle(tabSet, "Parpadeo (twinkle)",
	function() return Config.Theme.Stars.Twinkle end,
	function(v) Config.Theme.Stars.Twinkle = v end)
colorPicker(tabSet, "Color de las estrellas",
	function() return Config.Theme.Stars.Color end,
	function(v)
		Config.Theme.Stars.Color = v
		requestRebuildStars()
	end)

section(tabSet, "Info")
mk("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -8, 0, 106),
	Font = UI.Font,
	Text = "PERPIXDUELUS " .. VERSION_TEXT .. " - Aimbot + Hitbox + Auto Shot + ESP para Murderers VS Sheriffs [DUELS].\nHitbox: agranda al enemigo y lo pinta de verde (escala, color y transparencia en Aimbot).\nTeclas por defecto: K = menu | E = aimbot | V = auto shot | N = ESP.\nMovil: boton flotante AIM (ON/OFF) + candado FIJO/MOVER + boton MENU.\nEjecutor: " .. ExecutorName,
	TextSize = 12,
	TextColor3 = UI.TextDim,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	LayoutOrder = 999,
}, tabSet)

-- Circulo FOV fallback (sin Drawing)
if not HAS_DRAWING then
	fovFrame = mk("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	}, gui)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, fovFrame)
	local fs = mk("UIStroke", { Thickness = 1.5, Color = Config.Aimbot.FOVColor }, fovFrame)
	fovFrame.UIStroke = fs
end

-- Watermark
local watermark = mk("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 42),
	Size = UDim2.fromOffset(260, 22),
	BackgroundColor3 = UI.Bg,
	BackgroundTransparency = 0.25,
	Font = UI.FontBold,
	Text = "PERPIXDUELUS | ... FPS | " .. ExecutorName,
	TextSize = 12,
	TextColor3 = UI.Text,
	BorderSizePixel = 0,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, watermark)

--//==========================================================================
--//  BOTON FLOTANTE PARA MOVIL (Aimbot ON/OFF + candado FIJO/MOVER)
--//==========================================================================

local IS_TOUCH = UserInputService.TouchEnabled

local MOBILE_W, MOBILE_H = 84, 138

local mobileHolder, mobileLockBtn, mobileLockStroke, mobileLockText
local mobileLockBody, mobileLockShackle, mobileLockShackleStroke
local mobileAimBtn, mobileAimStroke, mobileAimTitle, mobileAimState
local mobileMenuBtn
local mobilePress = nil

local function getViewportSize()
	local cam = Workspace.CurrentCamera
	if cam then return cam.ViewportSize end
	return Vector2.new(1280, 720)
end

local function setMobilePos(x, y, save)
	local vp = getViewportSize()
	x = math.clamp(x, 0, math.max(vp.X - MOBILE_W, 0))
	y = math.clamp(y, 0, math.max(vp.Y - MOBILE_H, 0))
	mobileHolder.Position = UDim2.fromOffset(x, y)
	if save then
		Config.Mobile.X = math.floor(x)
		Config.Mobile.Y = math.floor(y)
		queueSave()
	end
end

local function resetMobilePos(save)
	local vp = getViewportSize()
	setMobilePos(math.max(vp.X - MOBILE_W - 16, 8), math.max(vp.Y * 0.45, 8), save)
end

mobileHolder = mk("Frame", {
	Name = "MobileAimbot",
	Size = UDim2.fromOffset(MOBILE_W, MOBILE_H),
	Position = UDim2.fromOffset(16, 16),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 30,
}, gui)

-- Candado (arriba del boton): FIJO = no se mueve | MOVER = se puede arrastrar
mobileLockBtn = mk("TextButton", {
	Position = UDim2.new(0.5, -32, 0, 0),
	Size = UDim2.fromOffset(64, 26),
	BackgroundColor3 = UI.Panel,
	BorderSizePixel = 0,
	Text = "",
	AutoButtonColor = false,
	ZIndex = 31,
}, mobileHolder)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, mobileLockBtn)
mobileLockStroke = mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, mobileLockBtn)

mobileLockShackle = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 15, 0.5, -4),
	Size = UDim2.fromOffset(9, 10),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 31,
}, mobileLockBtn)
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, mobileLockShackle)
mobileLockShackleStroke = mk("UIStroke", { Color = UI.Text, Thickness = 2 }, mobileLockShackle)

mobileLockBody = mk("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 15, 0.5, 3),
	Size = UDim2.fromOffset(14, 10),
	BackgroundColor3 = UI.Text,
	BorderSizePixel = 0,
	ZIndex = 32,
}, mobileLockBtn)
mk("UICorner", { CornerRadius = UDim.new(0, 3) }, mobileLockBody)

mobileLockText = mk("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 26, 0, 0),
	Size = UDim2.new(0, 36, 1, 0),
	Font = UI.FontBold,
	Text = "FIJO",
	TextSize = 10,
	TextColor3 = UI.Text,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 32,
}, mobileLockBtn)

-- Boton principal: AIM ON / OFF (tocar = activar/desactivar aimbot)
mobileAimBtn = mk("TextButton", {
	Position = UDim2.new(0.5, -39, 0, 28),
	Size = UDim2.fromOffset(78, 78),
	BackgroundColor3 = Color3.fromRGB(24, 24, 34),
	BorderSizePixel = 0,
	Text = "",
	AutoButtonColor = false,
	ZIndex = 31,
}, mobileHolder)
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, mobileAimBtn)
mobileAimStroke = mk("UIStroke", { Color = UI.Stroke, Thickness = 2 }, mobileAimBtn)

mobileAimTitle = mk("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0.10, 0),
	Size = UDim2.new(1, 0, 0.42, 0),
	Font = UI.FontBold,
	Text = "AIM",
	TextSize = 20,
	TextColor3 = UI.Text,
	ZIndex = 32,
}, mobileAimBtn)

mobileAimState = mk("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0.50, 0),
	Size = UDim2.new(1, 0, 0.36, 0),
	Font = UI.FontBold,
	Text = "OFF",
	TextSize = 15,
	TextColor3 = UI.TextDim,
	ZIndex = 32,
}, mobileAimBtn)

-- Boton extra para abrir/cerrar el menu (en movil no hay tecla K)
mobileMenuBtn = mk("TextButton", {
	Position = UDim2.new(0.5, -35, 0, 110),
	Size = UDim2.fromOffset(70, 22),
	BackgroundColor3 = UI.Panel,
	BorderSizePixel = 0,
	Font = UI.FontBold,
	Text = "MENU",
	TextSize = 11,
	TextColor3 = UI.Text,
	AutoButtonColor = false,
	ZIndex = 31,
}, mobileHolder)
mk("UICorner", { CornerRadius = UDim.new(0, 6) }, mobileMenuBtn)
mk("UIStroke", { Color = UI.Stroke, Thickness = 1 }, mobileMenuBtn)

local MOBILE_CACHE = {}

local function mobileVisuals()
	local on = Config.Aimbot.Enabled
	local locked = Config.Mobile.Locked
	local gold = Color3.fromRGB(255, 205, 70)

	if on then
		mobileAimBtn.BackgroundColor3 = UI.Accent
		mobileAimState.Text = "ON"
		mobileAimState.TextColor3 = Color3.new(1, 1, 1)
		mobileAimStroke.Color = locked and Color3.fromRGB(195, 175, 255) or gold
	else
		mobileAimBtn.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
		mobileAimState.Text = "OFF"
		mobileAimState.TextColor3 = UI.TextDim
		mobileAimStroke.Color = locked and UI.Stroke or gold
	end

	if locked then
		mobileLockText.Text = "FIJO"
		mobileLockText.TextColor3 = UI.Text
		mobileLockBody.BackgroundColor3 = UI.Text
		mobileLockShackleStroke.Color = UI.Text
		mobileLockShackle.Position = UDim2.new(0, 15, 0.5, -4)
		mobileLockShackle.Rotation = 0
		mobileLockStroke.Color = UI.Stroke
		mobileLockBtn.BackgroundColor3 = UI.Panel
	else
		mobileLockText.Text = "MOVER"
		mobileLockText.TextColor3 = gold
		mobileLockBody.BackgroundColor3 = gold
		mobileLockShackleStroke.Color = gold
		mobileLockShackle.Position = UDim2.new(0, 18, 0.5, -6)
		mobileLockShackle.Rotation = 28
		mobileLockStroke.Color = gold
		mobileLockBtn.BackgroundColor3 = Color3.fromRGB(46, 38, 16)
	end

	mobileMenuBtn.Text = main.Visible and "CERRAR" or "MENU"
	mobileMenuBtn.Visible = Config.Mobile.ShowMenuButton
	mobileHolder.Visible = IS_TOUCH and Config.Mobile.ShowButton

	MOBILE_CACHE.on = on
	MOBILE_CACHE.locked = locked
	MOBILE_CACHE.show = Config.Mobile.ShowButton
	MOBILE_CACHE.menuShow = Config.Mobile.ShowMenuButton
	MOBILE_CACHE.menuOpen = main.Visible
end

local function syncMobile()
	if MOBILE_CACHE.on == Config.Aimbot.Enabled
		and MOBILE_CACHE.locked == Config.Mobile.Locked
		and MOBILE_CACHE.show == Config.Mobile.ShowButton
		and MOBILE_CACHE.menuShow == Config.Mobile.ShowMenuButton
		and MOBILE_CACHE.menuOpen == main.Visible then
		return
	end
	mobileVisuals()
end

local function finishMobilePress(press)
	if mobilePress ~= press then return end
	mobilePress = nil
	if press.moved then
		setMobilePos(mobileHolder.Position.X.Offset, mobileHolder.Position.Y.Offset, true)
		return
	end
	-- toque corto = activar / desactivar aimbot
	Config.Aimbot.Enabled = not Config.Aimbot.Enabled
	refreshAllUI()
	queueSave()
	notify("PERPIXDUELUS", "Aimbot: " .. (Config.Aimbot.Enabled and "ACTIVADO" or "DESACTIVADO"), 1)
end

local function updateMobilePress(pos)
	local press = mobilePress
	if not press then return end
	local dx = pos.X - press.startX
	local dy = pos.Y - press.startY
	if not press.moved and (dx * dx + dy * dy) > 64 then
		press.moved = true
	end
	if press.moved and press.canDrag then
		setMobilePos(press.holderX + dx, press.holderY + dy, false)
	end
end

mobileAimBtn.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if mobilePress then return end
	local press = {
		input = input,
		startX = input.Position.X,
		startY = input.Position.Y,
		holderX = mobileHolder.Position.X.Offset,
		holderY = mobileHolder.Position.Y.Offset,
		moved = false,
		canDrag = not Config.Mobile.Locked,
	}
	mobilePress = press
	input.Changed:Connect(function()
		if input.UserInputState == Enum.UserInputState.End then
			finishMobilePress(press)
		else
			updateMobilePress(input.Position)
		end
	end)
end)

track(UserInputService.InputChanged:Connect(function(input)
	if not mobilePress then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		updateMobilePress(input.Position)
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if mobilePress and mobilePress.input == input then
		finishMobilePress(mobilePress)
	end
end))

mobileLockBtn.MouseButton1Click:Connect(function()
	Config.Mobile.Locked = not Config.Mobile.Locked
	if Config.Mobile.Locked then
		Config.Mobile.X = math.floor(mobileHolder.Position.X.Offset)
		Config.Mobile.Y = math.floor(mobileHolder.Position.Y.Offset)
	end
	queueSave()
	syncMobile()
end)

mobileMenuBtn.MouseButton1Click:Connect(function()
	main.Visible = not main.Visible
	state.menuHidden = not main.Visible
end)

-- Posicion inicial del boton movil
if type(Config.Mobile.X) == "number" and type(Config.Mobile.Y) == "number" and Config.Mobile.X >= 0 and Config.Mobile.Y >= 0 then
	setMobilePos(Config.Mobile.X, Config.Mobile.Y, false)
else
	resetMobilePos(false)
end
mobileVisuals()

-- Nota en la pestana Aimbot + ajustes en Ajustes
mk("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -8, 0, 30),
	Font = UI.Font,
	Text = "Movil: boton flotante AIM con candado arriba. Toca AIM para ON/OFF; toca el candado (FIJO/MOVER) para desbloquearlo y arrastrarlo.",
	TextSize = 11,
	TextColor3 = UI.TextDim,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	LayoutOrder = 998,
}, tabAim)

section(tabSet, "Movil")
toggle(tabSet, "Mostrar boton flotante (movil)",
	function() return Config.Mobile.ShowButton end,
	function(v) Config.Mobile.ShowButton = v end)
toggle(tabSet, "Mostrar boton MENU (movil)",
	function() return Config.Mobile.ShowMenuButton end,
	function(v) Config.Mobile.ShowMenuButton = v end)
button(tabSet, "Centrar boton movil", function()
	resetMobilePos(true)
	notify("PERPIXDUELUS", "Boton movil centrado", 1)
end)
mk("TextLabel", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -8, 0, 44),
	Font = UI.Font,
	Text = "Boton movil: AIM = activar/desactivar aimbot. Candado arriba: FIJO (no se mueve) / MOVER (arrastralo con el dedo). La posicion se guarda sola.",
	TextSize = 11,
	TextColor3 = UI.TextDim,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	LayoutOrder = 997,
}, tabSet)

--//==========================================================================
--//  INPUT GLOBAL (tecla menu + captura de teclas + teclas rapidas)
--//==========================================================================

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if state.capturing then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			local fn = state.capturing
			local cancel = state.captureCancel
			state.capturing = nil
			state.captureCancel = nil
	mobilePress = nil
			if input.KeyCode ~= Enum.KeyCode.Escape then
				fn(input.KeyCode)
			elseif cancel then
				cancel()
			end
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		if input.UserInputType == Enum.UserInputType.MouseButton2 and not gameProcessed then
			state.aimKeyHeld = true
		end
		return
	end
	if input.KeyCode == Config.Menu.ToggleKey then
		main.Visible = not main.Visible
		state.menuHidden = not main.Visible
		return
	end
	if gameProcessed then return end
	if input.KeyCode == Config.Aimbot.AimKey then
		state.aimKeyHeld = true
	elseif input.KeyCode == Config.ESP.ToggleKey then
		Config.ESP.Enabled = not Config.ESP.Enabled
		refreshAllUI()
		queueSave()
		notify("PERPIXDUELUS", "ESP: " .. (Config.ESP.Enabled and "ACTIVADO" or "DESACTIVADO"), 1)
	elseif input.KeyCode == Config.AutoShoot.ToggleKey then
		Config.AutoShoot.Enabled = not Config.AutoShoot.Enabled
		state.autoShootNext = 0
		refreshAllUI()
		queueSave()
		notify("PERPIXDUELUS", "Auto Shot: " .. (Config.AutoShoot.Enabled and "ACTIVADO" or "DESACTIVADO"), 1)
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Keyboard then
		if input.KeyCode == Config.Aimbot.AimKey then
			state.aimKeyHeld = false
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		state.aimKeyHeld = false
	end
end))

closeBtn.MouseButton1Click:Connect(function()
	main.Visible = false
	state.menuHidden = true
end)

--//==========================================================================
--//  LOOPS DE RENDER
--//==========================================================================

track(RunService.RenderStepped:Connect(function(dt)
	pcall(aimStep, dt)
	pcall(autoShootStep)
	syncMobile()
	updateFOVCircle()
	updateStars(dt)
	local cam = Workspace.CurrentCamera
	if cam then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				createESP(plr)
				pcall(updateESP, plr, ESP_OBJECTS[plr])
			end
		end
	end
	state.frames = state.frames + 1
end))

task.spawn(function()
	while state.alive do
		local waited = 0
		local last = state.frames
		task.wait(0.5)
		waited = 0.5
		local counted = state.frames - last
		state.fps = math.floor(counted / math.max(waited, 0.01) + 0.5)
		state.frames = state.frames - counted -- evita acumulacion infinita
		if Config.Watermark.Enabled then
			watermark.Visible = true
			watermark.Text = string.format("PERPIXDUELUS | %d FPS | %s", state.fps, ExecutorName)
		else
			watermark.Visible = false
		end
	end
end)

track(Players.PlayerRemoving:Connect(function(plr)
	removeESP(plr)
	restoreHitbox(plr)
	ROLES[plr] = nil
	if state.target == plr then state.target = nil end
	if state.autoTarget == plr then state.autoTarget = nil end
end))

--//==========================================================================
--//  DESTRUIR / LIMPIAR
--//==========================================================================

function destroyAll()
	if not state.alive then return end
	state.alive = false
	state.capturing = nil
	state.captureCancel = nil
	pcall(saveConfig)
	for _, conn in ipairs(CONNECTIONS) do
		pcall(function() conn:Disconnect() end)
	end
	for _, d in ipairs(DRAWINGS) do
		safeRemoveDrawing(d)
	end
	for plr in pairs(ESP_OBJECTS) do
		removeESP(plr)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		restoreHitbox(plr)
	end
	if fovCircle then safeRemoveDrawing(fovCircle) fovCircle = nil end
	closePopup()
	pcall(function() gui:Destroy() end)
	if espGui then pcall(function() espGui:Destroy() end) end
	if genv then
		genv.PERPIXDUELUS = nil
		genv.MVS_HUB = nil
	end
	notify("PERPIXDUELUS", "Script descargado", 2)
end

local handle = {
	Destroy = destroyAll,
	Config = Config,
	Version = VERSION_TEXT,
}
genv.PERPIXDUELUS = handle
genv.MVS_HUB = handle

--//==========================================================================
--//  ARRANQUE
--//==========================================================================

selectTab("Aimbot")
main.Visible = Config.Menu.OpenOnLoad
rebuildStars()

notify("PERPIXDUELUS " .. VERSION_TEXT,
	"Cargado en " .. ExecutorName .. " | Hitbox verde: " .. (Config.Aimbot.Hitbox.Enabled and "ON" or "OFF") .. " | K = menu | V = auto shot | N = ESP", 4)
print("[PERPIXDUELUS] Cargado correctamente. Ejecutor: " .. ExecutorName .. " | Drawing: " .. tostring(HAS_DRAWING))

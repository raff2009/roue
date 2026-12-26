--!strict
-- Les touches. Roblox nomme les touches selon leur place sur un clavier QWERTY :
-- la touche A d'un AZERTY s'appelle donc KeyCode.Q ici. À l'écran, on affiche toujours la vraie lettre.
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local CV = require(Vertige.Config.Vol)
local CC = require(Vertige.Config.Camera)
local Contexte = require(script.Parent.Contexte)
local Entrees = {}
local K = Enum.KeyCode

Entrees.touches = { souris = K.LeftControl, cableG = K.Q, cableD = K.E, espace = K.Space, bond = K.S, recharger = K.R, serum = K.F, lames = K.One, lances = K.Two, ravitailler = K.F, course = K.LeftShift, reglages = K.P, menu = K.Tab, avant = K.W, gauche = K.A, arriere = K.S, droite = K.D }
local ACTIONS: { [string]: string } = {
	One = "lames", Two = "lances", KeypadOne = "lames", KeypadTwo = "lances", DPadLeft = "lames", DPadRight = "lances", DPadUp = "ravitailler",
	Q = "cableG", E = "cableD", Space = "espace", R = "recharger", F = "serum", LeftShift = "course", LeftControl = "souris", RightControl = "souris", P = "reglages", O = "essais", Tab = "menu",
	ButtonL1 = "cableG", ButtonR1 = "cableD", ButtonA = "espace", ButtonX = "recharger", ButtonY = "serum",
	ButtonB = "bond", ButtonStart = "menu", ButtonR2 = "frapper", ButtonL2 = "saisir", ButtonL3 = "course",
}
Entrees.tenues = {} :: { [string]: boolean }
Entrees.tactile = Vector3.zero -- direction du joystick à l'écran
Entrees.sprint = false -- manche poussé à fond : on court

-- Vrai quand la souris est bloquée au centre (donné par la caméra au lancement).
Entrees.souris = function(): boolean
	return true
end

-- Nom de la touche sur le clavier du joueur.
function Entrees.lettre(action: string): string
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return ""
	end
	local code = Entrees.touches[action]
	if not code then
		return ""
	elseif code == K.Space then
		return "Espace"
	elseif code == K.LeftShift then
		return "Maj"
	elseif code == K.LeftControl then
		return "Ctrl"
	elseif code == K.Tab then
		return "Tab"
	elseif code.Value >= K.One.Value and code.Value <= K.Nine.Value then
		return tostring(code.Value - K.Zero.Value) -- le chiffre, même sur un clavier français
	end
	local ok, s = pcall(function()
		return UserInputService:GetStringForKeyCode(code)
	end)
	return if ok and s and s ~= "" then s else code.Name
end

function Entrees.appuyer(action: string)
	if Entrees.tenues[action] then
		return
	end
	Entrees.tenues[action] = true
	Contexte.dire("appui", action)
end
function Entrees.relacher(action: string)
	if Entrees.tenues[action] then
		Entrees.tenues[action] = nil
		Contexte.dire("relache", action)
	end
end
function Entrees.toutRelacher()
	for a in table.clone(Entrees.tenues) do
		Entrees.relacher(a)
	end
end

-- Direction voulue : x = droite, z = arrière (comme Z, Q, S, D).
local manette = Vector3.zero
function Entrees.direction(): Vector3
	if Contexte.bloque then
		return Vector3.zero
	end
	local x, z = 0, 0
	if UserInputService:IsKeyDown(K.W) or UserInputService:IsKeyDown(K.Up) then
		z -= 1
	end
	if UserInputService:IsKeyDown(K.S) or UserInputService:IsKeyDown(K.Down) then
		z += 1
	end
	if UserInputService:IsKeyDown(K.A) or UserInputService:IsKeyDown(K.Left) then
		x -= 1
	end
	if UserInputService:IsKeyDown(K.D) or UserInputService:IsKeyDown(K.Right) then
		x += 1
	end
	Entrees.sprint = manette.Magnitude > 0.95 or Entrees.tactile.Magnitude > 0.95
	local d = Vector3.new(x, 0, z) + manette + Entrees.tactile
	return if d.Magnitude > 1 then d.Unit else d
end

local dernierS = -1
function Entrees.demarrer(tourner: (Vector2, number) -> ())
	-- Le jeu gère lui-même les déplacements : on coupe les commandes par défaut.
	task.spawn(function()
		local ok = pcall(function()
			local scripts = (Players.LocalPlayer :: Player):WaitForChild("PlayerScripts")
			local module = scripts:WaitForChild("PlayerModule", 10)
			if module then
				(require(module :: any) :: any):GetControls():Disable()
			end
		end)
		local _ = ok
	end)
	UserInputService.InputBegan:Connect(function(i: InputObject, pris: boolean)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			if not pris then
				Entrees.appuyer("frapper")
			end
			return
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
			-- Souris libre : le clic droit tourne la caméra, il ne sert donc pas à se protéger.
			if not pris and Entrees.souris() then
				Entrees.appuyer("saisir")
			end
			return
		end
		if pris and i.UserInputType == Enum.UserInputType.Keyboard then
			return
		end
		local a = ACTIONS[i.KeyCode.Name]
		if a then
			Entrees.appuyer(a)
		end
		if i.KeyCode == K.ButtonB then
			Contexte.dire("appui", "retour") -- ferme les menus à la manette
		end
		if i.KeyCode == K.S and not pris then
			local t = os.clock()
			if t - dernierS < CV.DoubleAppui then
				Contexte.dire("appui", "bond")
				dernierS = -1
			else
				dernierS = t
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			Entrees.relacher("frapper")
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
			Entrees.relacher("saisir")
		else
			local a = ACTIONS[i.KeyCode.Name]
			if a then
				Entrees.relacher(a)
			end
		end
	end)
	local stick = Vector2.new()
	UserInputService.InputChanged:Connect(function(i: InputObject)
		if i.KeyCode == K.Thumbstick1 then
			local p = i.Position
			manette = if p.Magnitude > 0.18 then Vector3.new(p.X, 0, -p.Y) else Vector3.zero
		elseif i.KeyCode == K.Thumbstick2 then
			local p = i.Position
			stick = if p.Magnitude > 0.14 then Vector2.new(p.X, -p.Y) else Vector2.new()
		end
	end)
	Contexte.sur("image", function(dt: number)
		if stick.Magnitude > 0 and Contexte.ecran == "jeu" then
			tourner(stick, CC.SensibiliteManette * dt)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(Entrees.toutRelacher)
end

return Entrees

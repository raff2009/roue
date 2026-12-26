--!nocheck
-- Un faux Roblox pour essayer le vrai code du jeu sans Studio.
-- Chaque propriété, fonction et événement est vérifié avec la liste officielle (tests/api.json) :
-- une faute de nom ou de type donne une erreur, comme dans Roblox. Le temps est simulé.
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local Faux = {}
local API = serde.decode("json", fs.readFile("tests/api.json"))
local V3, CF, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
Faux.erreurs = {}
Faux.avis = {}
Faux.stats = {}
Faux.temps = 100
Faux.cote = "serveur"
Faux.joueurCote = {}
Faux.latence = 0.05
local vraiTypeof, vraiErreur = typeof, error

-- Correctif : Lune inverse CFrame.lookAt.
local CFrameJuste
do
	local function regarde(p, dir, haut)
		local z = -dir.Unit
		local x = (haut or V3.new(0, 1, 0)):Cross(z)
		x = if x.Magnitude < 1e-5 then V3.new(1, 0, 0) else x.Unit
		return CF.fromMatrix(p, x, z:Cross(x), z)
	end
	CFrameJuste = setmetatable({
		lookAt = function(a, b, haut) return regarde(a, b - a, haut) end,
		lookAlong = function(a, dir, haut) return regarde(a, dir, haut) end,
		new = function(a, b, ...)
			if vraiTypeof(a) == "Vector3" and vraiTypeof(b) == "Vector3" then return regarde(a, b - a) end
			if a == nil then return CF.new() end
			if b == nil then return CF.new(a) end
			return CF.new(a, b, ...)
		end,
	}, { __index = CF })
end

local compte = {}
local function noter(liste, texte)
	compte[texte] = (compte[texte] or 0) + 1
	if compte[texte] == 1 then
		table.insert(liste, texte)
	end
end
function Faux.erreur(e)
	noter(Faux.erreurs, `[{Faux.cote}] {e}`)
end

------------------------------------------------------------------ Temps et tâches
local file = {}
local coteDe = setmetatable({}, { __mode = "k" })
local function reprendre(co, ...)
	local avant = Faux.cote
	Faux.cote = coteDe[co] or avant
	local r = table.pack(coroutine.resume(co, ...))
	if not r[1] then
		Faux.erreur(tostring(r[2]) .. "\n" .. debug.traceback(co))
	end
	Faux.cote = avant
end
local function fil(f, cote)
	if type(f) == "thread" then
		return f
	end
	local co = coroutine.create(f)
	coteDe[co] = cote or Faux.cote
	return co
end
local function planifier(t, co, ...)
	table.insert(file, { t = t, co = co, args = table.pack(...), n = #file })
end
local task_ = {}
Faux.task = task_ -- pour lancer une tâche depuis un essai
function task_.spawn(f, ...)
	local co = fil(f)
	reprendre(co, ...)
	return co
end
function task_.defer(f, ...)
	local co = fil(f)
	planifier(Faux.temps, co, ...)
	return co
end
function task_.delay(d, f, ...)
	local co = fil(f)
	planifier(Faux.temps + math.max(d or 0, 1e-4), co, ...)
	return co
end
function task_.wait(d)
	local t = Faux.temps
	planifier(t + math.max(d or 0, 1e-4), coroutine.running())
	coroutine.yield()
	return Faux.temps - t
end
function task_.cancel(co)
	for i = #file, 1, -1 do
		if file[i].co == co then
			table.remove(file, i)
		end
	end
end
function task_.synchronize() end
function task_.desynchronize() end
local function taches()
	for _ = 1, 40 do
		local pret, reste = {}, {}
		for _, x in file do
			if x.t <= Faux.temps then table.insert(pret, x) else table.insert(reste, x) end
		end
		if #pret == 0 then return end
		file = reste
		table.sort(pret, function(a, b) return if a.t == b.t then a.n < b.n else a.t < b.t end)
		for _, x in pret do
			if coroutine.status(x.co) == "suspended" then
				reprendre(x.co, table.unpack(x.args, 1, x.args.n))
			end
		end
	end
end

------------------------------------------------------------------ Signaux
local Connexion = {}
Connexion.__index = Connexion
Connexion.__type = "RBXScriptConnection"
function Connexion:Disconnect()
	self.Connected = false
	local i = table.find(self.__s.l, self)
	if i then table.remove(self.__s.l, i) end
end
local Signal = {}
Signal.__index = Signal
Signal.__type = "RBXScriptSignal"
function Faux.signal(nom, retenir)
	return setmetatable({ l = {}, nom = nom, retenir = retenir, attente = {} }, Signal)
end
local function connecter(s, f, une)
	if type(f) ~= "function" then vraiErreur("Connect attend une fonction", 3) end
	local c = setmetatable({ __s = s, f = f, une = une, cote = Faux.cote, Connected = true }, Connexion)
	table.insert(s.l, c)
	if s.retenir then
		local a = s.attente[Faux.cote]
		if a then
			s.attente[Faux.cote] = nil
			for _, x in a do task_.defer(f, table.unpack(x, 1, x.n)) end
		end
	end
	return c
end
function Signal:Connect(f) return connecter(self, f, false) end
function Signal:Once(f) return connecter(self, f, true) end
function Signal:Wait()
	local co = coroutine.running()
	connecter(self, function(...) reprendre(co, ...) end, true)
	return coroutine.yield()
end
-- cote : ne prévient que ce côté-là (messages réseau).
local function emettre(s, cote, ...)
	local n = 0
	for _, c in table.clone(s.l) do
		if c.Connected and (cote == nil or c.cote == cote) then
			n += 1
			if c.une then c:Disconnect() end
			local co = coroutine.create(c.f)
			coteDe[co] = c.cote
			reprendre(co, ...)
		end
	end
	if n == 0 and s.retenir and cote then
		s.attente[cote] = s.attente[cote] or {}
		if #s.attente[cote] < 256 then table.insert(s.attente[cote], table.pack(...)) end
	end
end
Faux.emettre = emettre

------------------------------------------------------------------ Instances
local Inst = {}
Inst.__type = "Instance"
Inst.__tostring = function(s) return rawget(s, "__nom") end
local METHODES = {} -- [classe][méthode]
local DEFAUTS = {
	Part = { Size = V3.new(4, 1.2, 2), Shape = Enum.PartType.Block }, WedgePart = { Size = V3.new(4, 1.2, 2) }, CornerWedgePart = { Size = V3.new(4, 1.2, 2) },
	BasePart = { Size = V3.new(4, 1.2, 2), CanCollide = true, CanQuery = true, CanTouch = true, CastShadow = true, Color = roblox.Color3.fromRGB(163, 162, 165), Material = Enum.Material.Plastic },
	Camera = { FieldOfView = 70, ViewportSize = roblox.Vector2.new(1920, 1080), CFrame = CF.new(0, 20, 40), Focus = CF.new() },
	Humanoid = { Health = 100, MaxHealth = 100, WalkSpeed = 26, HipHeight = 2, RigType = Enum.HumanoidRigType.R15 },
	GuiObject = { Visible = true, BackgroundTransparency = 0, Active = false, AnchorPoint = roblox.Vector2.new(0, 0), Size = roblox.UDim2.new(), Position = roblox.UDim2.new() },
	ScreenGui = { Enabled = true }, UIStroke = { Enabled = true, Thickness = 1 }, UIGradient = { Enabled = true }, Sound = { Volume = 0.5, PlaybackSpeed = 1, IsLoaded = true, TimeLength = 1 },
	ParticleEmitter = { Enabled = true, Rate = 20 }, Beam = { Enabled = true, Segments = 10 }, Trail = { Enabled = true }, Light = { Enabled = true },
	Attachment = { Visible = false }, Weld = { Enabled = true }, JointInstance = { Enabled = true }, Constraint = { Enabled = true }, PostEffect = { Enabled = true },
	Workspace = { Gravity = 196.2 }, UIScale = { Scale = 1 }, Model = { }, TextLabel = { TextSize = 14 }, TextButton = { TextSize = 14 }, TextBox = { TextSize = 14 }, SoundGroup = { Volume = 0.5 },
	AudioPlayer = { Volume = 1, PlaybackSpeed = 1, AutoLoad = true, IsReady = true, TimeLength = 400 }, AudioFader = { Volume = 1 }, AudioFilter = { Frequency = 2000 }, AudioStreamWriter = { SampleRate = 48000 }, Wire = { Connected = true },
	ScrollingFrame = { ScrollBarThickness = 12 }, Highlight = { Enabled = true }, BillboardGui = { Enabled = true }, SurfaceGui = { Enabled = true }, SpecialMesh = { Scale = V3.new(1, 1, 1) },
	EditableMesh = {}, Player = { AccountAge = 100 },
}
Faux.DEFAUTS = DEFAUTS
local TYPES = {
	float = 0, double = 0, int = 0, int64 = 0, bool = false, string = "", ContentId = "", ProtectedString = "", BinaryString = "",
	Vector3 = V3.new(), Vector2 = roblox.Vector2.new(), CFrame = CF.new(), Color3 = roblox.Color3.new(), UDim2 = roblox.UDim2.new(), UDim = roblox.UDim.new(),
	NumberRange = roblox.NumberRange.new(0), Content = roblox.Content.none, BrickColor = roblox.BrickColor.new("Medium stone grey"),
	NumberSequence = roblox.NumberSequence.new(1), ColorSequence = roblox.ColorSequence.new(roblox.Color3.new(1, 1, 1)), Rect = roblox.Rect.new(0, 0, 0, 0),
}
local lignees = {}
local function lignee(classe)
	local l = lignees[classe]
	if not l then
		l = {}
		local c = classe
		while c and API[c] do
			table.insert(l, c)
			c = API[c].s
		end
		lignees[classe] = l
	end
	return l
end
local membres = {}
local function membre(classe, nom)
	local m = membres[classe]
	if not m then m = {}; membres[classe] = m end
	local x = m[nom]
	if x == nil then
		x = false
		for _, c in lignee(classe) do
			local y = API[c].m[nom]
			if y then x = y; break end
		end
		m[nom] = x
	end
	return x
end
Faux.membre = membre
local function estInstance(x) return type(x) == "table" and getmetatable(x) == Inst end
Faux.estInstance = estInstance
local function typeDe(x)
	if type(x) == "table" then
		local m = getmetatable(x)
		if type(m) == "table" and m.__type then return m.__type end
		return "table"
	end
	return vraiTypeof(x)
end
Faux.typeof = typeDe

local articulations = setmetatable({}, { __mode = "k" }) -- pièce -> soudure qui la porte
Faux.articulations = articulations
local dehors -- voir plus bas
local function cfDe(p)
	local j = articulations[p]
	if j and rawget(j, "__parent") then
		local q = rawget(j, "__p")
		if q.Part0 and q.Part1 == p and q.Enabled ~= false then
			local t = if j.__c == "Motor6D" then (q.Transform or CF.new()) else CF.new()
			return cfDe(q.Part0) * (q.C0 or CF.new()) * t * (q.C1 or CF.new()):Inverse()
		end
	end
	return p.__p.CFrame or CF.new()
end
Faux.cf = cfDe
local function classeDe(self, c) return table.find(lignee(rawget(self, "__c")), c) ~= nil end

-- Place d'un point d'attache ou d'un os dans le monde, os par os.
local function monde(a)
	local q, ici = rawget(a, "__parent"), a.__p.CFrame or CF.new()
	if not q then return ici end
	return if classeDe(q, "BasePart") then cfDe(q) * ici elseif classeDe(q, "Attachment") then monde(q) * ici else ici
end
local LECTURES = {
	BasePart = {
		CFrame = cfDe, Position = function(p) return cfDe(p).Position end,
		Orientation = function(p) local x, y, z = cfDe(p):ToOrientation(); return V3.new(math.deg(x), math.deg(y), math.deg(z)) end,
		AssemblyMass = function(p) return rawget(p, "__p").__masse or 15 end, Mass = function() return 2 end,
		AssemblyRootPart = function(p) return p end,
	},
	Attachment = {
		WorldPosition = function(a) return monde(a).Position end,
		WorldCFrame = function(a) return monde(a) end,
		Position = function(a) return (a.__p.CFrame or CF.new()).Position end,
		Orientation = function(a) local x, y, z = (a.__p.CFrame or CF.new()):ToOrientation(); return V3.new(math.deg(x), math.deg(y), math.deg(z)) end,
	},
	AudioPlayer = { IsPlaying = function(s) return s.__p.__joue == true end, IsReady = function(s) return not (Faux.sonsRefuses and Faux.sonsRefuses[s.Asset]) end },
	Sound = { Playing = function(s) return s.__p.__joue == true end, IsPlaying = function(s) return s.__p.__joue == true end },
	GuiObject = {
		AbsoluteSize = function() return roblox.Vector2.new(200, 60) end, AbsolutePosition = function() return roblox.Vector2.new(100, 100) end,
	},
	UIListLayout = { AbsoluteContentSize = function() return roblox.Vector2.new(200, 300) end }, UIGridLayout = { AbsoluteContentSize = function() return roblox.Vector2.new(200, 300) end },
	LayerCollector = { AbsoluteSize = function() return roblox.Vector2.new(1920, 1080) end },
	Players = { LocalPlayer = function() return Faux.joueurCote[Faux.cote] end },
	Workspace = { CurrentCamera = function(w) local c = Faux.cameras[Faux.cote]; if not c and Faux.cote ~= "serveur" then c = Faux.nouvelle("Camera"); c.__parent = w; Faux.cameras[Faux.cote] = c end; return c end },
	Humanoid = { FloorMaterial = function(h) return if h.__p.__sol then Enum.Material.Grass else Enum.Material.Air end },
	Player = { Character = function(j) return j.__p.Character end },
}
Faux.cameras = {}
local ECRITURES = {
	BasePart = {
		CFrame = function(p, v) p.__p.CFrame = v end,
		Position = function(p, v) p.__p.CFrame = CF.new(v) * cfDe(p).Rotation end,
		Orientation = function(p, v) p.__p.CFrame = CF.new(cfDe(p).Position) * CF.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) end,
	},
	Attachment = {
		Position = function(a, v) a.__p.CFrame = CF.new(v) * (a.__p.CFrame or CF.new()).Rotation end,
		Orientation = function(a, v) a.__p.CFrame = CF.new((a.__p.CFrame or CF.new()).Position) * CF.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z)) end,
		WorldPosition = function(a, v) local q = a.__parent; a.__p.CFrame = CF.new(if q and classeDe(q, "BasePart") then cfDe(q):PointToObjectSpace(v) else v) end,
		WorldCFrame = function(a, v) local q = a.__parent; a.__p.CFrame = if q and classeDe(q, "BasePart") then cfDe(q):ToObjectSpace(v) else v end,
	},
	BasePart = { Size = function(p, v)
		-- Roblox limite chaque pièce à 2048 studs par côté : au-delà, la forme serait écrasée.
		if math.max(v.X, v.Y, v.Z) > 2048.01 then vraiErreur(`Size : {v} dépasse 2048`, 3) end
		p.__p.Size = v
	end },
	JointInstance = { Part1 = function(j, v) j.__p.Part1 = v; if v then articulations[v] = j end end },
	Workspace = { CurrentCamera = function(_, v) Faux.cameras[Faux.cote] = v end },
	Humanoid = { Health = function(h, v)
		local avant = h.__p.Health or 100
		h.__p.Health = math.clamp(v, 0, h.__p.MaxHealth or 100)
		if avant ~= h.__p.Health then emettre(h.HealthChanged, nil, h.__p.Health) end
		if h.__p.Health <= 0 and avant > 0 then emettre(h.Died, nil) end
	end },
}
local function chercher(tab, classe, nom)
	for _, c in lignee(classe) do
		local t = tab[c]
		if t and t[nom] ~= nil then return t[nom] end
	end
	return nil
end
local function enfant(self, nom)
	for _, e in rawget(self, "__enfants") do
		if rawget(e, "__nom") == nom then return e end
	end
	return nil
end
Inst.__index = function(self, k)
	if string.byte(k, 1) == 95 and string.byte(k, 2) == 95 then return nil end
	local c = rawget(self, "__c")
	if k == "Name" then return rawget(self, "__nom") elseif k == "Parent" then return rawget(self, "__parent") elseif k == "ClassName" then return c end
	local m = membre(c, k)
	if m then
		if m.d then noter(Faux.avis, `{c}.{k} est déconseillé par Roblox`) end
		if m.k == "P" then
			local l = chercher(LECTURES, c, k)
			if l then return l(self) end
			local v = rawget(self, "__p")[k]
			if v ~= nil then return v end
			v = chercher(DEFAUTS, c, k)
			if v ~= nil then return v end
			if m.c == "E" then return Enum[m.t]:GetEnumItems()[1] end
			return TYPES[m.t]
		elseif m.k == "E" then
			local s = rawget(self, "__s")[k]
			if not s then
				s = Faux.signal(c .. "." .. k, k == "OnServerEvent" or k == "OnClientEvent")
				rawget(self, "__s")[k] = s
			end
			return s
		elseif m.k == "F" then
			local f = chercher(METHODES, c, k)
			if f then
				return function(o, ...)
					if not estInstance(o) then vraiErreur(`Expected ':' not '.' calling member function {k}`, 2) end
					return f(o, ...)
				end
			end
			return function(o)
				if not estInstance(o) then vraiErreur(`Expected ':' not '.' calling member function {k}`, 2) end
				noter(Faux.avis, `{c}:{k}() simulé à vide`)
				return nil
			end
		else
			return rawget(self, "__p")[k]
		end
	end
	local e = enfant(self, k)
	if e then return e end
	vraiErreur(`{k} is not a valid member of {c} "{rawget(self, "__nom")}"`, 2)
end
local NOMBRES = { float = true, double = true, int = true, int64 = true }
local function verifierType(m, v, c, k)
	local t = typeDe(v)
	if m.c == "C" then
		if v ~= nil and t ~= "Instance" then vraiErreur(`{c}.{k} attend une Instance, reçu {t}`, 3) end
		if v ~= nil and not classeDe(v, m.t) then vraiErreur(`{c}.{k} attend {m.t}, reçu {v.__c}`, 3) end
	elseif NOMBRES[m.t] then
		if t ~= "number" then vraiErreur(`{c}.{k} attend un nombre, reçu {t}`, 3) end
		if v ~= v then noter(Faux.erreurs, `{c}.{k} reçoit un nombre invalide (nan)\n{debug.traceback()}`) end
	elseif m.t == "bool" then
		if t ~= "boolean" then vraiErreur(`{c}.{k} attend vrai/faux, reçu {t}`, 3) end
	elseif m.t == "string" or m.t == "ContentId" then
		if t ~= "string" and t ~= "number" then vraiErreur(`{c}.{k} attend un texte, reçu {t}`, 3) end
	elseif m.c == "E" then
		if t ~= "EnumItem" then vraiErreur(`{c}.{k} attend Enum.{m.t}, reçu {t}`, 3) end
		local ok = false
		for _, x in Enum[m.t]:GetEnumItems() do if x == v then ok = true; break end end
		if not ok then vraiErreur(`{c}.{k} attend Enum.{m.t}, reçu {tostring(v)}`, 3) end
	elseif m.c == "D" then
		local att = string.gsub(m.t, "%?$", "")
		if v == nil and att ~= m.t then return end
		if t ~= att and not (att == "Content" and t == "FauxContent") then vraiErreur(`{c}.{k} attend {att}, reçu {t}`, 3) end
		if t == "Vector3" and (v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z) then noter(Faux.erreurs, `{c}.{k} reçoit un vecteur invalide (nan)\n{debug.traceback()}`) end
		if t == "CFrame" and (v.X ~= v.X or v.LookVector.X ~= v.LookVector.X) then noter(Faux.erreurs, `{c}.{k} reçoit un CFrame invalide (nan)\n{debug.traceback()}`) end
	end
end
Inst.__newindex = function(self, k, v)
	if string.byte(k, 1) == 95 and string.byte(k, 2) == 95 then rawset(self, k, v) return end
	local c = rawget(self, "__c")
	if rawget(self, "__detruit") and k == "Parent" and v ~= nil then
		vraiErreur(`The Parent property of {rawget(self, "__nom")} is locked`, 2)
	end
	if k == "Name" then
		if type(v) ~= "string" then vraiErreur("Name attend un texte", 2) end
		rawset(self, "__nom", v)
		return
	elseif k == "Parent" then
		if v ~= nil and not estInstance(v) then vraiErreur(`{c}.Parent attend une Instance, reçu {typeDe(v)}`, 2) end
		local ancien = rawget(self, "__parent")
		if ancien == v then return end
		if ancien then
			local l = rawget(ancien, "__enfants")
			local i = table.find(l, self)
			if i then table.remove(l, i) end
		end
		if ancien then Faux.etiquetes(self, ancien, "-") end
		rawset(self, "__parent", v)
		if v then
			table.insert(rawget(v, "__enfants"), self)
			local s = rawget(v, "__s").ChildAdded
			if s then emettre(s, nil, self) end
			Faux.etiquetes(self, v, "+")
		end
		Faux.change(self)
		return
	end
	local m = membre(c, k)
	if not m then vraiErreur(`{k} is not a valid member of {c} "{rawget(self, "__nom")}"`, 2) end
	if m.k == "C" then rawget(self, "__p")[k] = v; return end
	if m.k ~= "P" then vraiErreur(`{c}.{k} ne peut pas être écrit`, 2) end
	if m.r then vraiErreur(`{c}.{k} est en lecture seule`, 2) end
	if m.d then noter(Faux.avis, `{c}.{k} est déconseillé par Roblox`) end
	verifierType(m, v, c, k)
	local e = chercher(ECRITURES, c, k)
	if e then e(self, v) else rawget(self, "__p")[k] = v end
	local s = rawget(self, "__s")["~" .. k]
	if s then emettre(s, nil) end
end
Faux.version = 0
function Faux.change(p) -- la grille des collisions doit être refaite
	if classeDe(p, "BasePart") then
		if rawget(p, "__p").CanQuery ~= false then Faux.version += 1 end -- une pièce que les rayons ignorent ne change rien
	elseif #rawget(p, "__enfants") > 0 then Faux.version += 1 end
end
function Faux.nouvelle(classe, parent)
	local i = setmetatable({ __c = classe, __nom = classe, __p = {}, __enfants = {}, __s = {}, __attr = {}, __tags = {}, __parent = nil }, Inst)
	Faux.stats[classe] = (Faux.stats[classe] or 0) + 1
	if parent then i.Parent = parent end
	return i
end

------------------------------------------------------------------ Fonctions des instances
METHODES.Instance = {
	IsA = function(s, c) return classeDe(s, c) end,
	GetChildren = function(s) return table.clone(s.__enfants) end,
	GetDescendants = function(s)
		local r = {}
		local function f(x) for _, e in x.__enfants do table.insert(r, e); f(e) end end
		f(s)
		return r
	end,
	FindFirstChild = function(s, n, rec)
		if type(n) ~= "string" then vraiErreur("FindFirstChild attend un texte", 3) end
		local e = enfant(s, n)
		if e or not rec then return e end
		for _, x in s:GetDescendants() do if x.__nom == n then return x end end
		return nil
	end,
	FindFirstChildOfClass = function(s, c) for _, e in s.__enfants do if e.__c == c then return e end end return nil end,
	FindFirstChildWhichIsA = function(s, c, rec) for _, e in (if rec then s:GetDescendants() else s.__enfants) do if classeDe(e, c) then return e end end return nil end,
	FindFirstAncestorOfClass = function(s, c) local p = s.__parent; while p do if p.__c == c then return p end; p = p.__parent end return nil end,
	FindFirstAncestorWhichIsA = function(s, c) local p = s.__parent; while p do if classeDe(p, c) then return p end; p = p.__parent end return nil end,
	FindFirstAncestor = function(s, n) local p = s.__parent; while p do if p.__nom == n then return p end; p = p.__parent end return nil end,
	WaitForChild = function(s, n, max)
		local t = Faux.temps
		while true do
			local e = enfant(s, n)
			if e then return e end
			if max and Faux.temps - t > max then return nil end
			if Faux.temps - t > 20 then vraiErreur(`WaitForChild sans fin : {s.__nom}.{n}`, 3) end
			task_.wait()
		end
	end,
	IsDescendantOf = function(s, a) local p = s.__parent; while p do if p == a then return true end; p = p.__parent end return false end,
	IsAncestorOf = function(s, d) return d:IsDescendantOf(s) end,
	GetFullName = function(s) local n, p = s.__nom, s.__parent; while p and p.__c ~= "DataModel" do n = p.__nom .. "." .. n; p = p.__parent end return n end,
	ClearAllChildren = function(s) for _, e in table.clone(s.__enfants) do e:Destroy() end end,
	Destroy = function(s)
		if s.__detruit then return end
		local d = s.__s.Destroying
		if d then emettre(d, nil) end
		for _, e in table.clone(s.__enfants) do e:Destroy() end
		s.Parent = nil
		for _, sg in s.__s do for _, c in table.clone(sg.l) do c:Disconnect() end end
		rawset(s, "__detruit", true)
	end,
	Clone = function(s)
		local corresp = {}
		local function copier(x)
			local n = Faux.nouvelle(x.__c)
			corresp[x] = n
			n.__nom = x.__nom
			for k, v in x.__p do n.__p[k] = v end
			for k, v in x.__attr do n.__attr[k] = v end
			for k in x.__tags do n.__tags[k] = true end
			rawset(n, "__source", rawget(x, "__source"))
			for _, e in x.__enfants do
				local y = copier(e)
				rawset(y, "__parent", n)
				table.insert(n.__enfants, y)
			end
			return n
		end
		local r = copier(s)
		for _, n in corresp do
			for k, v in n.__p do if estInstance(v) and corresp[v] then n.__p[k] = corresp[v] end end
			if classeDe(n, "JointInstance") and n.__p.Part1 then articulations[n.__p.Part1] = n end
		end
		for _, n in corresp do Faux.marquer(n) end
		return r
	end,
	GetAttribute = function(s, k) return s.__attr[k] end,
	SetAttribute = function(s, k, v)
		if type(v) == "table" then vraiErreur("un attribut ne peut pas être une table", 3) end
		local a = s.__attr[k]; s.__attr[k] = v
		if a ~= v then local sg = s.__s["@" .. k]; if sg then emettre(sg, nil) end; if s.__s.AttributeChanged then emettre(s.__s.AttributeChanged, nil, k) end end
	end,
	GetAttributes = function(s) return table.clone(s.__attr) end,
	GetAttributeChangedSignal = function(s, k) s.__s["@" .. k] = s.__s["@" .. k] or Faux.signal("@" .. k); return s.__s["@" .. k] end,
	GetPropertyChangedSignal = function(s, k)
		local m = membre(s.__c, k)
		if not m and k ~= "Parent" and k ~= "Name" then vraiErreur(`{k} is not a valid property name`, 3) end
		s.__s["~" .. k] = s.__s["~" .. k] or Faux.signal("~" .. k)
		return s.__s["~" .. k]
	end,
	AddTag = function(s, t) if s.__tags[t] then return end s.__tags[t] = true; Faux.marquer(s); Faux.etiquete(s, t, "+") end,
	HasTag = function(s, t) return s.__tags[t] == true end,
	RemoveTag = function(s, t) if s.__tags[t] then s.__tags[t] = nil; Faux.etiquete(s, t, "-") end end,
	GetTags = function(s) local r = {}; for t in s.__tags do table.insert(r, t) end return r end,
}
local etiquettes = {}
function Faux.marquer(n)
	for t in n.__tags do
		etiquettes[t] = etiquettes[t] or setmetatable({}, { __mode = "k" })
		etiquettes[t][n] = true
	end
end
local jeu
local function dansLeJeu(x) while x do if x == jeu then return true end; x = x.__parent end return false end
-- Ce qui est rangé côté serveur n'existe pas chez les joueurs.
local function cacheAuxJoueurs(x)
	while x do
		if x.__c == "ServerStorage" or x.__c == "ServerScriptService" then return true end
		x = x.__parent
	end
	return false
end
function Faux.etiquete(n, t, signe)
	local s = Faux.collection and rawget(Faux.collection, "__s")[signe .. t]
	if s and dansLeJeu(n) then emettre(s, if cacheAuxJoueurs(n) then "serveur" else nil, n) end
end
-- Prévient les scripts qui suivent une étiquette quand un objet entre dans le jeu ou en sort.
function Faux.etiquetes(x, parent, signe)
	if next(rawget(x, "__tags")) == nil and #rawget(x, "__enfants") == 0 then return end
	local cs = Faux.collection
	if not cs or not dansLeJeu(parent) then return end
	local cache = cacheAuxJoueurs(parent)
	local function voir(n)
		for t in rawget(n, "__tags") do
			local s = rawget(cs, "__s")[signe .. t]
			if s then
				if not cache then emettre(s, nil, n) else emettre(s, "serveur", n) end
			end
		end
		for _, e in table.clone(rawget(n, "__enfants")) do voir(e) end
	end
	voir(x)
end
METHODES.CollectionService = {
	GetTagged = function(_, t)
		local r = {}
		local joueur = Faux.cote ~= "serveur"
		for n in etiquettes[t] or {} do if n.__tags[t] and dansLeJeu(n) and not (joueur and cacheAuxJoueurs(n)) then table.insert(r, n) end end
		return r
	end,
	GetInstanceAddedSignal = function(s, t) Faux.collection = s; s.__s["+" .. t] = s.__s["+" .. t] or Faux.signal("+" .. t); return s.__s["+" .. t] end,
	GetInstanceRemovedSignal = function(s, t) Faux.collection = s; s.__s["-" .. t] = s.__s["-" .. t] or Faux.signal("-" .. t); return s.__s["-" .. t] end,
	HasTag = function(_, o, t) return o.__tags[t] == true end, AddTag = function(_, o, t) o:AddTag(t) end,
}
local function boite(m)
	local min, max = V3.new(1e9, 1e9, 1e9), V3.new(-1e9, -1e9, -1e9)
	for _, p in m:GetDescendants() do
		if classeDe(p, "BasePart") then
			local c = cfDe(p).Position
			local h = p.Size / 2
			min, max = min:Min(c - h), max:Max(c + h)
		end
	end
	return CF.new((min + max) / 2), max - min
end
METHODES.Model = { GetBoundingBox = boite, GetExtentsSize = function(m) return select(2, boite(m)) end,
	ScaleTo = function(m, e) -- comme Roblox : la taille des pièces et la place des os changent aussi
		local k = e / (m.__p.__echelle or 1)
		m.__p.__echelle = e
		for _, d in m:GetDescendants() do
			if d.ClassName == "Bone" then d.CFrame = d.CFrame.Rotation + d.CFrame.Position * k elseif classeDe(d, "BasePart") then d.Size = d.Size * k end
		end
	end, GetScale = function(m) return m.__p.__echelle or 1 end }
local function pivot(s)
	if classeDe(s, "BasePart") then return cfDe(s) end
	local p = s.__p.PrimaryPart or enfant(s, "HumanoidRootPart")
	if p then return cfDe(p) end
	return (boite(s))
end
METHODES.PVInstance = {
	GetPivot = pivot,
	PivotTo = function(s, cf)
		if classeDe(s, "BasePart") then s.__p.CFrame = cf; return end
		local avant = pivot(s)
		local rel = cf * avant:Inverse()
		for _, p in s:GetDescendants() do
			if classeDe(p, "BasePart") and not (articulations[p] and articulations[p].__parent) then p.__p.CFrame = rel * cfDe(p) end
		end
	end,
}
METHODES.BasePart = {
	ApplyImpulse = function(p, j)
		if typeDe(j) ~= "Vector3" then vraiErreur("ApplyImpulse attend un Vector3", 3) end
		if j.X ~= j.X then noter(Faux.erreurs, "ApplyImpulse reçoit nan\n" .. debug.traceback()) return end
		p.__p.AssemblyLinearVelocity = (p.__p.AssemblyLinearVelocity or V3.new()) + j / p.AssemblyMass
	end,
	SetNetworkOwner = function() end, GetMass = function() return 2 end, GetNetworkOwner = function() return nil end,
}
METHODES.Humanoid = {
	TakeDamage = function(h, d) h.Health = h.Health - d end,
	ChangeState = function(h, e) h.__p.__etat = e; emettre(h.StateChanged, nil, e, e) end, GetState = function(h) return h.__p.__etat or Enum.HumanoidStateType.Running end,
	SetStateEnabled = function(_, e, v) if typeDe(e) ~= "EnumItem" or type(v) ~= "boolean" then vraiErreur("SetStateEnabled : mauvais arguments", 3) end end,
	Move = function(h, d) h.__p.MoveDirection = d end, GetAppliedDescription = function() return Faux.nouvelle("HumanoidDescription") end,
	LoadAnimation = function() vraiErreur("Humanoid:LoadAnimation est obsolète") end,
	AddAccessory = function() end, GetAccessories = function() return {} end, UnequipTools = function() end,
}
METHODES.Animator = { GetPlayingAnimationTracks = function() return {} end, LoadAnimation = function(_, x) local t = Faux.nouvelle("AnimationTrack"); t.__p.Length = 1.5; t.__p.Animation = x; return t end }
METHODES.Sound = {
	Play = function(s) s.__p.__joue = true; Faux.stats["♪" .. s.__nom] = (Faux.stats["♪" .. s.__nom] or 0) + 1; if not s.Looped then task_.delay(0.5, function() s.__p.__joue = false; emettre(s.Ended, nil, "") end) end end,
	Stop = function(s) s.__p.__joue = false end, Pause = function(s) s.__p.__joue = false end, Resume = function(s) s.__p.__joue = true end,
}
METHODES.AudioPlayer = {
	Play = function(s, quand)
		if quand ~= nil and type(quand) ~= "number" then vraiErreur("AudioPlayer:Play attend une heure", 3) end
		s.__p.__joue = true; s.__p.__depart = quand
		Faux.stats["♪" .. s.__nom] = (Faux.stats["♪" .. s.__nom] or 0) + 1
		if Faux.surSon then Faux.surSon(s) end
		local r = s.PlaybackRegion
		local n = (s.__p.__n or 0) + 1; s.__p.__n = n
		if not s.Looping then task_.delay(math.min(3, r.Max - r.Min) / math.max(0.05, s.PlaybackSpeed), function() if s.__p.__n == n then s.__p.__joue = false; emettre(s.Ended, nil) end end) end
	end,
	Stop = function(s) s.__p.__joue = false; s.__p.__n = (s.__p.__n or 0) + 1 end,
}
METHODES.AudioEmitter = { SetDistanceAttenuation = function(_, c)
	for d, v in c do if type(d) ~= "number" or type(v) ~= "number" or d < 0 or v < 0 or v > 1 then vraiErreur("courbe de distance incorrecte", 3) end end
end }
METHODES.AudioStreamWriter = {
	Space = function(s) return math.floor(4096 - math.max(0, (s.__p.__jusqua or 0) - Faux.temps) * 48000) end, -- le tampon se vide en temps réel
	Write = function(s, canaux)
		local n = buffer.len(canaux[1]) / 4
		if #canaux ~= (if s.Layout == Enum.AudioChannelLayout.Stereo then 2 else 1) then vraiErreur("AudioStreamWriter : mauvais nombre de canaux", 3) end
		s.__p.__jusqua = math.max(s.__p.__jusqua or 0, Faux.temps) + n / 48000
		if Faux.surEcoute then Faux.surEcoute(s, canaux) end
		return n
	end,
}
METHODES.SoundService = { GetMixerTime = function() return Faux.temps end }
METHODES.ParticleEmitter = { Emit = function(p, n) if n ~= nil and type(n) ~= "number" then vraiErreur("Emit attend un nombre", 3) end if Faux.surEmit then Faux.surEmit(p, n or 16) end end, Clear = function() end }
METHODES.Debris = { AddItem = function(_, o, t) task_.delay(t or 10, function() if o then o:Destroy() end end) end }
-- Tweens : la valeur finale est posée à la fin.
METHODES.TweenService = {
	Create = function(_, o, info, buts)
		if typeDe(info) ~= "TweenInfo" then vraiErreur("Create attend un TweenInfo", 3) end
		for k, v in buts do
			local m = membre(o.__c, k)
			if not m or m.k ~= "P" then vraiErreur(`TweenService:Create : {k} n'existe pas sur {o.__c}`, 3) end
			verifierType(m, v, o.__c, k)
		end
		local t = Faux.nouvelle("Tween")
		t.__p.__o, t.__p.__buts, t.__p.__duree = o, buts, info.Time + info.DelayTime
		return t
	end,
	GetValue = function(_, a, style, dir) if typeDe(style) ~= "EnumItem" or typeDe(dir) ~= "EnumItem" then vraiErreur("GetValue : mauvais arguments", 3) end return a end,
}
METHODES.TweenBase = {
	Play = function(t) local n = (t.__p.__n or 0) + 1; t.__p.__n = n; task_.delay(t.__p.__duree, function() if t.__p.__n == n then if not t.__p.__o.__detruit then for k, v in t.__p.__buts do t.__p.__o[k] = v end end; emettre(t.Completed, nil, Enum.PlaybackState.Completed) end end) end,
	Cancel = function(t) t.__p.__n = (t.__p.__n or 0) + 1 end, Pause = function() end,
}
METHODES.Camera = {
	WorldToViewportPoint = function(c, p) local r = c.CFrame:PointToObjectSpace(p); return V3.new(960 - r.X / math.min(r.Z, -0.1) * 760, 540 + r.Y / math.min(r.Z, -0.1) * 760, -r.Z), r.Z < 0 end,
	WorldToScreenPoint = function(c, p) return c:WorldToViewportPoint(p) end,
	ViewportPointToRay = function(c) return { Origin = c.CFrame.Position, Direction = c.CFrame.LookVector } end,
	GetRenderCFrame = function(c) return c.CFrame end,
}
METHODES.UserInputService = {
	GetStringForKeyCode = function(_, k) local t = { Q = "A", A = "Q", W = "Z", Z = "W" }; return t[k.Name] or k.Name end,
	IsKeyDown = function(_, k) return Faux.touches[k.Name] == true end, IsMouseButtonPressed = function(_, b) return Faux.touches[b.Name] == true end,
	GetMouseLocation = function() return roblox.Vector2.new(960, 540) end, GetMouseDelta = function() local d = Faux.souris; Faux.souris = roblox.Vector2.new(); return d end,
	GetConnectedGamepads = function() return {} end, GetGamepadState = function() return {} end, GetLastInputType = function() return Enum.UserInputType.Keyboard end,
	GetFocusedTextBox = function() return nil end, GetImageForKeyCode = function() return "" end, GetPlatform = function() return Enum.Platform.Windows end,
}
DEFAUTS.UserInputService = { KeyboardEnabled = true, MouseEnabled = true, TouchEnabled = false, GamepadEnabled = false }
Faux.touches = {}
Faux.souris = roblox.Vector2.new()
METHODES.GuiService = { GetGuiInset = function() return roblox.Vector2.new(0, 58), roblox.Vector2.new(0, 0) end, IsTenFootInterface = function() return false end, Select = function() end }
METHODES.StarterGui = { SetCoreGuiEnabled = function() end, SetCore = function() end }
METHODES.ContextActionService = { BindAction = function() end, UnbindAction = function() end, BindActionAtPriority = function() end }
METHODES.ContentProvider = { PreloadAsync = function() end }
METHODES.Path2D = { SetControlPoints = function(t, l)
	if #l < 2 or #l > 250 then vraiErreur("Path2D : il faut de 2 à 250 points", 3) end
	for _, p in l do if typeDe(p) ~= "Path2DControlPoint" then vraiErreur("SetControlPoints attend des Path2DControlPoint", 3) end end
	t.__p.__points = l
end }
METHODES.HttpService = { GenerateGUID = function() Faux.guid = (Faux.guid or 0) + 1; return "guid-" .. Faux.guid end, JSONEncode = function(_, x) return serde.encode("json", x) end, JSONDecode = function(_, x) return serde.decode("json", x) end }
METHODES.EncodingService = {
	Base64Decode = function(_, b) return Faux.base64(b) end,
	DecompressBuffer = function(_, b, a) return buffer.fromstring(serde.decompress(if a == "Enum.CompressionAlgorithm.Zstd" then "zstd" else "zlib", buffer.tostring(b))) end,
}
METHODES.TextService = { GetTextBoundsAsync = function(_, p) if type(p.Text) ~= "string" or typeDe(p.Font) ~= "Font" then vraiErreur("GetTextBoundsAsync : Text et Font attendus", 3) end return roblox.Vector2.new((utf8.len(p.Text) or #p.Text) * p.Size * 0.47, p.Size) end, GetTextSize = function(_, t, s) return roblox.Vector2.new(#t * s * 0.5, s) end }
METHODES.MarketplaceService = {}
METHODES.PolicyService = { GetPolicyInfoForPlayerAsync = function() if Faux.police == "panne" then vraiErreur("panne", 2) end return { ArePaidRandomItemsRestricted = Faux.police == true, AreAdsAllowed = true } end }
METHODES.TextChatService = {}

-- Images et modèles construits par le code
-- Faux.refus = true : comme Roblox quand « Allow Mesh / Image APIs » n'est pas activé.
-- Le compte Roblox : ce que l'installation y enregistre. Faux.panne(nom, essai) peut renvoyer une erreur.
Faux.compte = {}
local TYPES = { EditableMesh = "Mesh", EditableImage = "Image" }
local function publier(o, sorte, d)
	if not Faux.edition then error({ Code = "UnsupportedContext", Message = "play test" }, 0) end
	if not estInstance(o) or TYPES[o.ClassName] ~= sorte.Name then error({ Code = "InvalidArgument", Message = "object" }, 0) end
	if type(d.Name) ~= "string" then error({ Code = "InvalidArgument", Message = "Name" }, 0) end
	if sorte.Name == "Mesh" and o.__p.__t == 0 then error({ Code = "InvalidArgument", Message = "maillage vide" }, 0) end
	if sorte.Name == "Image" and (o.__p.__ecrits or 0) ~= o.__p.Size.X * o.__p.Size.Y then error({ Code = "InvalidArgument", Message = "image incomplète" }, 0) end
	Faux.envois = (Faux.envois or 0) + 1
	local panne = Faux.panne and Faux.panne(d.Name, Faux.envois)
	if panne then error(panne, 0) end
	Faux.env.task.wait(0.2)
	table.insert(Faux.compte, { nom = d.Name, sorte = sorte.Name, os = o.__p.__os, px = o.__p.__px, min = o.__p.__min, max = o.__p.__max })
	return #Faux.compte
end
local function adresse(c) -- objet ou adresse derrière un Content
	local t = getmetatable(c)
	if type(t) == "table" and t.__o then return t.__o, t.__fige end
	local n = tonumber(string.match(tostring(c.Uri or ""), "^rbxassetid://(%d+)$"))
	local x = n and Faux.compte[n]
	if not x then vraiErreur("contenu introuvable : " .. tostring(c.Uri), 3) end
	return { __p = { __os = x.os, __min = x.min, __max = x.max } }, false, x.sorte
end
-- La place des objets modifiables. En jeu, l'ordinateur n'en a qu'un peu (environ 80 Mo, images et maillages ensemble) :
-- un maillage neuf y réserve le maximum possible, une copie à taille fixe seulement ce qu'elle pèse, une version figée rien du tout.
-- Dans l'éditeur (Faux.edition), pas de limite.
Faux.budget, Faux.occupe, Faux.pointe, Faux.pleins = 80, 0, 0, 0
local MAILLAGE = 9.5
function Faux.place(prix)
	if Faux.edition or Faux.occupe + prix <= Faux.budget then return true end
	Faux.pleins += 1
	return false
end
function Faux.reserver(o, prix)
	Faux.occupe += prix; Faux.pointe = math.max(Faux.pointe, Faux.occupe)
	rawset(o, "__prix", prix)
end
METHODES.AssetService = {
	CreatePlatformContentAsync = function(_, o, s, d) if Faux.ancien then vraiErreur("CreatePlatformContentAsync is not a valid member of AssetService", 3) end return { Uri = "rbxassetid://" .. publier(o, s, d) .. "&version=1" } end,
	CreateAssetAsync = function(_, o, s, d) return Enum.CreateAssetResult.Success, publier(o, s, d) end,
	CreateEditableMesh = function() if Faux.refus then vraiErreur("EditableMesh APIs are not enabled for this experience", 3) end if not Faux.place(MAILLAGE) then return nil end local m = Faux.nouvelle("EditableMesh"); Faux.reserver(m, MAILLAGE); m.__p.__v, m.__p.__t, m.__p.__uv, m.__p.__os, m.__p.__po = 0, 0, 0, {}, 0; return m end,
	CreateEditableMeshAsync = function(_, c, o)
		if Faux.refus then vraiErreur("EditableMesh APIs are not enabled for this experience", 3) end
		Faux.env.task.wait(0.05)
		local m, fige = adresse(c)
		if m.__detruit and not fige then vraiErreur("CreateEditableMeshAsync : maillage détruit", 3) end
		local prix = if o and o.FixedSize == false then MAILLAGE else math.max(0.02, MAILLAGE * math.max(m.__p.__v / 60000, m.__p.__t / 20000))
		if not Faux.place(prix) then return nil end
		local n = Faux.nouvelle("EditableMesh"); Faux.reserver(n, prix)
		for k, v in m.__p do if string.sub(k, 1, 2) == "__" then n.__p[k] = v end end
		n.__p.FixedSize = not (o and o.FixedSize == false)
		if Faux.copieSansOs then n.__p.__os, n.__p.__po = {}, 0 end
		return n
	end,
	CreateEditableImage = function(_, o) if Faux.refus then vraiErreur("EditableImage APIs are not enabled for this experience", 3) end if typeDe(o.Size) ~= "Vector2" then vraiErreur("CreateEditableImage attend Size", 3) end; if o.Size.X > 1024 or o.Size.Y > 1024 then vraiErreur("CreateEditableImage : 1024 au plus", 3) end local prix = o.Size.X * o.Size.Y * 4 / 1048576; if not Faux.place(prix) then return nil end local i = Faux.nouvelle("EditableImage"); Faux.reserver(i, prix); i.__p.Size = o.Size; return i end,
	CreateDataModelContentAsync = function(_, c) if typeDe(c) ~= "Content" and typeDe(c) ~= "FauxContent" then vraiErreur("CreateDataModelContentAsync attend un Content", 3) end local n = table.clone(getmetatable(c) or {}); n.__fige = true; Faux.env.task.wait(0.03); if n.__o.__detruit then vraiErreur("CreateDataModelContentAsync : objet détruit", 3) end if Faux.sansFige then return "Enum.CreateContentResult.StorageLimitExceeded", roblox.Content.none end return "Enum.CreateContentResult.Success", setmetatable({}, n) end,
	CreateMeshPartAsync = function(_, c, o) local p = Faux.nouvelle("MeshPart"); local m, fige, sorte = adresse(c); if sorte and sorte ~= "Mesh" then vraiErreur("CreateMeshPartAsync : ce n'est pas un maillage", 3) end local t = if m.__p.__min then m.__p.__max - m.__p.__min else V3.new(1, 1, 1); p.__p.Size, p.__p.MeshSize = t, t; p.__p.__maillage = m; -- la taille du maillage, comme dans Roblox
		 p.__p.__options = o; if m.__detruit and not fige then vraiErreur("CreateMeshPartAsync : maillage détruit", 3) end p.__p.__fige = fige; p.__p.HasSkinnedMesh = #(m.__p.__os or {}) > 0 and (not fige or Faux.figeAvecOs == true) and not Faux.sansOs; return p end,
	CreateSurfaceAppearanceAsync = function(_, d) for k in d do if not table.find({ "ColorMap", "NormalMap", "MetalnessMap", "RoughnessMap", "EmissiveMask" }, k) then vraiErreur("CreateSurfaceAppearanceAsync : clé " .. k, 3) end end local a = Faux.nouvelle("SurfaceAppearance"); a.__p.__cartes = d; return a end,
}
-- Ce qui est affiché alors que son maillage ou son image a été jeté : dans Roblox, on verrait un vide ou un damier.
function Faux.vides(racines)
	local liste = {}
	local function mort(c)
		local t = c and getmetatable(c)
		return type(t) == "table" and t.__o ~= nil and not t.__fige and t.__o.__detruit == true
	end
	for _, r in racines do
		for _, d in r:GetDescendants() do
			if d.ClassName == "MeshPart" and d.__p.__maillage and not d.__p.__fige and d.__p.__maillage.__detruit then table.insert(liste, d:GetFullName() .. " (forme)") end
			if d.ClassName == "MeshPart" and mort(d.__p.TextureContent) then table.insert(liste, d:GetFullName() .. " (texture)") end
			if d.ClassName == "SurfaceAppearance" and d.__p.__cartes then for _, c in d.__p.__cartes do if mort(c) then table.insert(liste, d:GetFullName() .. " (peinture)") end end end
			if d.ClassName == "ImageLabel" and mort(d.__p.ImageContent) then table.insert(liste, d:GetFullName() .. " (image)") end
		end
	end
	return liste
end
local function jeterObjet(o)
	if rawget(o, "__detruit") then return end
	rawset(o, "__detruit", true)
	Faux.occupe -= rawget(o, "__prix") or 0
end
METHODES.EditableMesh = {
	Destroy = jeterObjet,
	GetBones = function(m) local l = {}; for i in m.__p.__os do l[i] = i end; return l end,
	AddVertex = function(m, v) if typeDe(v) ~= "Vector3" then vraiErreur("AddVertex attend un Vector3", 3) end m.__p.__v += 1; local a, b = m.__p.__min or v, m.__p.__max or v; m.__p.__min = V3.new(math.min(a.X, v.X), math.min(a.Y, v.Y), math.min(a.Z, v.Z)); m.__p.__max = V3.new(math.max(b.X, v.X), math.max(b.Y, v.Y), math.max(b.Z, v.Z)); return m.__p.__v end,
	AddTriangle = function(m, a, b, c) for _, i in { a, b, c } do if type(i) ~= "number" or i < 1 or i > m.__p.__v then vraiErreur("AddTriangle : sommet inconnu", 3) end end m.__p.__t += 1; return m.__p.__t end,
	AddNormal = function(m, v) if v ~= nil and typeDe(v) ~= "Vector3" then vraiErreur("AddNormal attend un Vector3", 3) end m.__p.__no = (m.__p.__no or 0) + 1; return m.__p.__no end,
	SetFaceNormals = function(m, f, l) if #l ~= 3 or f < 1 or f > m.__p.__t then vraiErreur("SetFaceNormals : mauvais arguments", 3) end for _, i in l do if i < 1 or i > (m.__p.__no or 0) then vraiErreur("SetFaceNormals : normale inconnue", 3) end end end,
	AddUV = function(m, v) if typeDe(v) ~= "Vector2" then vraiErreur("AddUV attend un Vector2", 3) end m.__p.__uv += 1; return m.__p.__uv end,
	SetFaceUVs = function(m, f, l) if #l ~= 3 or f < 1 or f > m.__p.__t then vraiErreur("SetFaceUVs : mauvais arguments", 3) end for _, i in l do if i < 1 or i > m.__p.__uv then vraiErreur("SetFaceUVs : uv inconnue", 3) end end end,
	AddBone = function(m, o) if type(o.Name) ~= "string" or typeDe(o.CFrame) ~= "CFrame" then vraiErreur("AddBone : Name et CFrame attendus", 3) end if type(o.Virtual) ~= "boolean" or Faux.refusOs then vraiErreur(if Faux.refusOs then "os refusés" else "Missing bone Virtual value", 3) end if o.ParentId and (o.ParentId < 1 or o.ParentId > #m.__p.__os) then vraiErreur("AddBone : parent inconnu", 3) end table.insert(m.__p.__os, o); return #m.__p.__os end,
	SetVertexBones = function(m, v, l) for _, b in l do if b < 1 or b > #m.__p.__os then vraiErreur("SetVertexBones : os inconnu", 3) end end m.__p.__n = #l end,
	SetVertexBoneWeights = function(m, v, l) local s = 0; for _, w in l do s += w end; if math.abs(s - 1) > 0.02 or #l ~= m.__p.__n then vraiErreur("SetVertexBoneWeights : somme " .. s, 3) end m.__p.__po += 1 end,
	GetCenter = function(m) return if m.__p.__min then (m.__p.__min + m.__p.__max) / 2 else V3.new() end, GetSize = function(m) return if m.__p.__min then m.__p.__max - m.__p.__min else V3.new(1, 1, 1) end,
}
METHODES.EditableImage = { Destroy = jeterObjet, WritePixelsBuffer = function(i, p, t, b) if buffer.len(b) ~= t.X * t.Y * 4 then vraiErreur("WritePixelsBuffer : taille du buffer", 3) end i.__p.__ecrits = (i.__p.__ecrits or 0) + t.X * t.Y; i.__p.__px = i.__p.__px or {}; i.__p.__px[p.Y] = b end }

-- Réseau
local function copie(x, prof)
	local t = typeDe(x)
	if t == "table" then
		local n, tout = 0, 0
		for _ in x do tout += 1 end
		n = #x
		if n > 0 and n ~= tout then noter(Faux.erreurs, "Réseau : table moitié liste moitié dictionnaire (Roblox en perdrait une partie)\n" .. debug.traceback()) end
		local r = {}
		for k, v in x do
			if type(k) ~= "string" and type(k) ~= "number" then noter(Faux.erreurs, "Réseau : clé de table interdite " .. typeDe(k) .. "\n" .. debug.traceback()) continue end
			if type(k) == "number" and n == 0 then noter(Faux.erreurs, "Réseau : liste à trous\n" .. debug.traceback()) end
			r[k] = copie(v)
		end
		return r
	elseif t == "function" or t == "thread" then
		noter(Faux.erreurs, "Réseau : une fonction ne peut pas être envoyée\n" .. debug.traceback())
		return nil
	elseif t == "Instance" then
		return if dansLeJeu(x) then x else nil
	elseif t == "buffer" then
		local b = buffer.create(buffer.len(x)); buffer.copy(b, 0, x); return b
	end
	return x
end
local function envoi(s, sens, cote, joueur, ...)
	local a = table.pack(...)
	for i = 1, a.n do a[i] = copie(a[i]) end
	local cle = "↔ " .. s.__nom
	Faux.stats[cle] = (Faux.stats[cle] or 0) + 1
	if s.__c == "UnreliableRemoteEvent" then
		local taille = 0
		for i = 1, a.n do taille += if type(a[i]) == "buffer" then buffer.len(a[i]) else 12 end
		if taille > 1000 then noter(Faux.erreurs, "UnreliableRemoteEvent trop gros : " .. taille) return end
	end
	local co = coroutine.create(function()
		if joueur then emettre(s[sens], cote, joueur, table.unpack(a, 1, a.n)) else emettre(s[sens], cote, table.unpack(a, 1, a.n)) end
	end)
	coteDe[co] = cote
	planifier(Faux.temps + Faux.latence, co)
end
local remote = {
	FireServer = function(s, ...)
		if Faux.cote == "serveur" then vraiErreur("FireServer can only be called from the client", 3) end
		envoi(s, "OnServerEvent", "serveur", Faux.joueurCote[Faux.cote], ...)
	end,
	FireClient = function(s, j, ...)
		if Faux.cote ~= "serveur" then vraiErreur("FireClient can only be called from the server", 3) end
		if not estInstance(j) or j.__c ~= "Player" then vraiErreur("FireClient: player argument must be a Player object", 3) end
		if j.__p.__cote and j.__parent then envoi(s, "OnClientEvent", j.__p.__cote, nil, ...) end
	end,
	FireAllClients = function(s, ...)
		if Faux.cote ~= "serveur" then vraiErreur("FireAllClients can only be called from the server", 3) end
		for cote in Faux.joueurCote do envoi(s, "OnClientEvent", cote, nil, ...) end
	end,
}
METHODES.RemoteEvent, METHODES.UnreliableRemoteEvent, METHODES.BaseRemoteEvent = remote, remote, remote

METHODES.RunService = {
	IsServer = function() return Faux.cote == "serveur" end, IsClient = function() return Faux.cote ~= "serveur" end,
	IsStudio = function() return Faux.studio ~= false end, IsRunning = function() return not Faux.edition end, IsEdit = function() return false end, IsRunMode = function() return false end,
	BindToRenderStep = function(_, n, p, f)
		if type(p) ~= "number" or type(f) ~= "function" then vraiErreur("BindToRenderStep : mauvais arguments", 3) end
		Faux.rendus[Faux.cote] = Faux.rendus[Faux.cote] or {}
		table.insert(Faux.rendus[Faux.cote], { n = n, p = p, f = f })
		table.sort(Faux.rendus[Faux.cote], function(a, b) return a.p < b.p end)
	end,
	UnbindFromRenderStep = function(_, n) for i, x in Faux.rendus[Faux.cote] or {} do if x.n == n then table.remove(Faux.rendus[Faux.cote], i) return end end end,
}
Faux.rendus = {}

-- Sauvegarde et mémoire partagée
Faux.disque = {}
local function profond(x) if type(x) ~= "table" then return x end local r = {}; for k, v in x do r[k] = profond(v) end return r end
METHODES.DataStoreService = { GetDataStore = function(_, n) local d = Faux.nouvelle("DataStore"); d.__nom = n; Faux.disque[n] = Faux.disque[n] or {}; return d end }
local function sauvable(x, ou)
	local t = typeDe(x)
	if t == "table" then for k, v in x do if type(k) ~= "string" and type(k) ~= "number" then vraiErreur("DataStore : clé interdite") end sauvable(v, ou .. "." .. tostring(k)) end
	elseif t ~= "string" and t ~= "number" and t ~= "boolean" and t ~= "nil" then vraiErreur("DataStore : " .. ou .. " ne peut pas être sauvegardé (" .. t .. ")") end
end
METHODES.GlobalDataStore = {
	UpdateAsync = function(d, k, f)
		if Faux.pannes and Faux.pannes > 0 then Faux.pannes -= 1; vraiErreur("DataStore en panne (essai)") end
		local r = f(profond(Faux.disque[d.__nom][k]), {})
		if r ~= nil then sauvable(r, "profil"); Faux.disque[d.__nom][k] = profond(r) end
		task_.wait(0.05)
		return r
	end,
	GetAsync = function(d, k) task_.wait(0.05) return profond(Faux.disque[d.__nom][k]) end,
	SetAsync = function(d, k, v) sauvable(v, k); Faux.disque[d.__nom][k] = profond(v) end,
}
METHODES.TeleportService = { TeleportAsync = function(_, place, joueurs, o) Faux.teleports = Faux.teleports or {}; table.insert(Faux.teleports, { place = place, joueurs = joueurs, o = o }) return Faux.nouvelle("TeleportAsyncResult") end }
METHODES.TeleportOptions = { SetTeleportData = function(o, d) o.__p.__d = d end, GetTeleportData = function(o) return o.__p.__d end }
METHODES.MemoryStoreService = { GetSortedMap = function() return Faux.memoire("MemoryStoreSortedMap") end, GetHashMap = function() return Faux.memoire("MemoryStoreHashMap") end }
function Faux.memoire(c) local m = Faux.nouvelle(c); m.__p.__d = {}; return m end
METHODES.MemoryStoreHashMap = { SetAsync = function(m, k, v) m.__p.__d[k] = v end, GetAsync = function(m, k) return m.__p.__d[k] end, RemoveAsync = function(m, k) m.__p.__d[k] = nil end }
METHODES.MemoryStoreSortedMap = { SetAsync = function(m, k, v) m.__p.__d[k] = v end, GetAsync = function(m, k) return m.__p.__d[k] end, RemoveAsync = function(m, k) m.__p.__d[k] = nil end, GetRangeAsync = function(m) local r = {}; for k, v in m.__p.__d do table.insert(r, { key = k, value = v }) end return r end }

------------------------------------------------------------------ Rayons et sol
local grille, grilleV, gMap = {}, -1, nil
local CASE = 24
local function refaire()
	grille = {}
	grilleV = Faux.version
	local ws = Faux.workspace
	for _, p in ws:GetDescendants() do
		if classeDe(p, "BasePart") and p.__c ~= "Terrain" and p.CanQuery and p.Anchored then
			local cf, t = cfDe(p), p.Size
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local e = V3.new(math.abs(x.X) * t.X + math.abs(y.X) * t.Y + math.abs(z.X) * t.Z, 0, math.abs(x.Z) * t.X + math.abs(y.Z) * t.Y + math.abs(z.Z) * t.Z) / 2
			local b = { p = p, cf = cf, h = t / 2 }
			for i = math.floor((cf.X - e.X) / CASE), math.floor((cf.X + e.X) / CASE) do
				for j = math.floor((cf.Z - e.Z) / CASE), math.floor((cf.Z + e.Z) / CASE) do
					local k = i * 100000 + j
					grille[k] = grille[k] or {}
					table.insert(grille[k], b)
				end
			end
		end
	end
end
local function solTerrain(x, z)
	local T = Faux.sol
	local y = if T then T[math.floor(x / 4) * 100000 + math.floor(z / 4)] else nil
	return if y == nil and T and Faux.hauteurLoin then Faux.hauteurLoin(x, z) else y
end
Faux.solTerrain = solTerrain
local function boiteRayon(b, o, d, r)
	local lo, ld = b.cf:PointToObjectSpace(o), b.cf:VectorToObjectSpace(d)
	local t0, t1, axe, signe = 0, 1, nil, 0
	for _, a in { "X", "Y", "Z" } do
		local h, p, v = b.h[a] + r, lo[a], ld[a]
		if math.abs(v) < 1e-9 then
			if math.abs(p) > h then return nil end
		else
			local a0, a1 = (-h - p) / v, (h - p) / v
			local s = -1
			if a0 > a1 then a0, a1 = a1, a0; s = 1 end
			if a0 > t0 then t0 = a0; axe = a; signe = s end
			t1 = math.min(t1, a1)
			if t0 > t1 then return nil end
		end
	end
	if not axe then return nil end -- départ à l'intérieur : ignoré comme dans Roblox
	local n = b.cf:VectorToWorldSpace(V3.new(if axe == "X" then signe else 0, if axe == "Y" then signe else 0, if axe == "Z" then signe else 0))
	return t0, n
end
local function passe(p, par)
	if not par then return true end
	local dedans = false
	for _, f in par.FilterDescendantsInstances do
		if p == f or p:IsDescendantOf(f) then dedans = true; break end
	end
	if par.FilterType == Enum.RaycastFilterType.Include then return dedans end
	return not dedans
end
function Faux.rayon(o, d, par, r)
	if typeDe(o) ~= "Vector3" or typeDe(d) ~= "Vector3" then vraiErreur("Raycast attend deux Vector3", 3) end
	if o.X ~= o.X or d.X ~= d.X then noter(Faux.erreurs, "Raycast reçoit nan\n" .. debug.traceback()) return nil end
	if par ~= nil and typeDe(par) ~= "RaycastParams" then vraiErreur("Raycast attend des RaycastParams", 3) end
	if grilleV ~= Faux.version then refaire() end
	r = r or 0
	local mieux, normale, piece = 2, nil, nil
	local L = math.max(math.abs(d.X), math.abs(d.Z))
	local n = math.ceil(L / (CASE * 0.5)) + 1
	local vus, filtres = {}, {}
	local marge = math.ceil(r / CASE)
	for k = 0, n do
		local i, j = math.floor((o.X + d.X * k / n) / CASE), math.floor((o.Z + d.Z * k / n) / CASE)
		for a = -1 - marge, 1 + marge do for c = -1 - marge, 1 + marge do
			local g = grille[(i + a) * 100000 + j + c]
			if g and not vus[g] then
				vus[g] = true
				for _, b in g do
					if not vus[b] then
						vus[b] = true
						local t, nn = boiteRayon(b, o, d, r)
						if t and t < mieux and passe(b.p, par) then mieux, normale, piece = t, nn, b.p end
					end
				end
			end
		end end
		if piece and mieux < k / n - 0.05 then break end
	end
	if passe(Faux.terrain, par) and Faux.sol then
		local pas = math.max(1, math.ceil(d.Magnitude / 3))
		for k = 0, pas do
			local u = k / pas
			if u > mieux then break end
			local p = o + d * u
			local y = solTerrain(p.X, p.Z)
			if y and p.Y - r < y then
				if k > 0 or p.Y > y - 4 then mieux, normale, piece = u, V3.new(0, 1, 0), Faux.terrain end
				break
			end
		end
	end
	if not piece then return nil end
	return { Instance = piece, Position = o + d * mieux, Normal = normale, Distance = d.Magnitude * mieux, Material = Enum.Material.Grass }
end
METHODES.WorldRoot = {
	Raycast = function(_, o, d, p) return Faux.rayon(o, d, p) end,
	Spherecast = function(_, o, r, d, p) if type(r) ~= "number" then vraiErreur("Spherecast : rayon", 3) end return Faux.rayon(o, d, p, r) end,
	Blockcast = function(_, cf, t, d, p) return Faux.rayon(cf.Position, d, p, math.min(t.X, t.Y, t.Z) / 2) end,
	GetPartBoundsInRadius = function() return {} end, GetPartBoundsInBox = function() return {} end, BulkMoveTo = function(_, l, c) if #l ~= #c then vraiErreur("BulkMoveTo : listes inégales", 3) end for i, p in l do p.__p.CFrame = c[i] end end,
}
METHODES.Lighting = METHODES.Lighting or {}
-- Le soleil se lève à l'est (+X) et se couche à l'ouest (-X), un peu vers le sud selon la latitude.
METHODES.Lighting.GetSunDirection = function(l)
	local a, la = l.ClockTime / 24 * math.pi * 2, math.rad(l.GeographicLatitude)
	local h = -math.cos(a)
	return require("@lune/roblox").Vector3.new(math.sin(a), h * math.cos(la), h * math.sin(la))
end
METHODES.Workspace = { GetServerTimeNow = function() return 1.7e9 + Faux.temps end }
-- Seules matières que le vrai terrain de Roblox accepte.
local MATIERES_TERRAIN = {}
for _, n in { "Asphalt", "Basalt", "Brick", "Cobblestone", "Concrete", "CrackedLava", "Glacier", "Grass", "Ground", "Ice", "LeafyGrass", "Limestone", "Mud", "Pavement", "Rock", "Salt", "Sand", "Sandstone", "Slate", "Snow", "WoodPlanks", "Water", "Air" } do
	MATIERES_TERRAIN[n] = true
end
METHODES.Terrain = {
	Clear = function() Faux.sol, Faux.solMat = nil, nil end,
	FillBlock = function(_, cf, t, m) if typeDe(cf) ~= "CFrame" or typeDe(t) ~= "Vector3" or typeDe(m) ~= "EnumItem" then vraiErreur("FillBlock : mauvais arguments", 3) end end,
	SetMaterialColor = function(_, m, c)
		if typeDe(m) ~= "EnumItem" or typeDe(c) ~= "Color3" then vraiErreur("SetMaterialColor : mauvais arguments", 3) end
		if not MATIERES_TERRAIN[m.Name] or m.Name == "Water" or m.Name == "Air" then vraiErreur(`SetMaterialColor : {m.Name}`, 3) end
		Faux.couleursSol = Faux.couleursSol or {}
		Faux.couleursSol[m.Name] = c
	end,
	-- Seule la surface est retenue par le faux terrain : le dessous est rempli de la même matière.
	ReadVoxels = function(_, reg, res)
		if res ~= 4 then vraiErreur("ReadVoxels : résolution 4", 3) end
		local t = reg.Size
		local nx, ny, nz = t.X / 4, t.Y / 4, t.Z / 4
		local min = reg.CFrame.Position - t / 2
		if min.X % 4 ~= 0 or min.Y % 4 ~= 0 or min.Z % 4 ~= 0 then vraiErreur("ReadVoxels : région non alignée sur 4", 3) end
		if nx * ny * nz > 4194304 then vraiErreur("ReadVoxels : région trop grande", 3) end
		local mats, occ = { Size = t / 4 }, { Size = t / 4 }
		for i = 1, nx do
			mats[i], occ[i] = {}, {}
			for j = 1, ny do mats[i][j], occ[i][j] = {}, {} end
			for k = 1, nz do
				local c = math.floor((min.X + (i - 1) * 4) / 4) * 100000 + math.floor((min.Z + (k - 1) * 4) / 4)
				local y, m = Faux.sol and Faux.sol[c], Faux.solMat and Faux.solMat[c]
				for j = 1, ny do
					local plein = if y then math.clamp((y - min.Y) / 4 - (j - 1), 0, 1) else 0
					mats[i][j][k] = if plein > 0 then m or Enum.Material.Grass else Enum.Material.Air
					occ[i][j][k] = plein
				end
			end
		end
		return mats, occ
	end,
	WriteVoxels = function(_, reg, res, mats, occ)
		if res ~= 4 then vraiErreur("WriteVoxels : résolution 4", 3) end
		local t = reg.Size
		local nx, ny, nz = t.X / 4, t.Y / 4, t.Z / 4
		if #mats ~= nx or #mats[1] ~= ny or #mats[1][1] ~= nz or #occ ~= nx or #occ[1] ~= ny or #occ[1][1] ~= nz then vraiErreur(`WriteVoxels : tailles {#mats},{#mats[1]},{#mats[1][1]} au lieu de {nx},{ny},{nz}`, 3) end
		local min = reg.CFrame.Position - t / 2
		if min.X % 4 ~= 0 or min.Y % 4 ~= 0 or min.Z % 4 ~= 0 then vraiErreur("WriteVoxels : région non alignée sur 4", 3) end
		if nx * ny * nz > 4194304 then vraiErreur("WriteVoxels : région trop grande", 3) end
		Faux.sol = Faux.sol or {}
		for i = 1, nx do for k = 1, nz do
			local y = nil
			for j = ny, 1, -1 do
				local o = occ[i][j][k]
				if o > 0 then
					if mats[i][j][k] == Enum.Material.Air then vraiErreur("WriteVoxels : air plein", 3) end
					if o == 1 and k % 4 == 0 and not MATIERES_TERRAIN[mats[i][j][k].Name] then vraiErreur(`WriteVoxels : {mats[i][j][k].Name} n'existe pas pour le terrain`, 3) end
					y = min.Y + (j - 1) * 4 + o * 4
					Faux.solMat = Faux.solMat or {}
					Faux.solMat[math.floor((min.X + (i - 1) * 4) / 4) * 100000 + math.floor((min.Z + (k - 1) * 4) / 4)] = mats[i][j][k]
					break
				end
			end
			if y then Faux.sol[math.floor((min.X + (i - 1) * 4) / 4) * 100000 + math.floor((min.Z + (k - 1) * 4) / 4)] = y end
		end end
	end,
}

------------------------------------------------------------------ Joueurs
local function personnage(j)
	local m = Faux.nouvelle("Model")
	m.__nom = j.__nom
	local P = {}
	local function piece(n, t)
		local p = Faux.nouvelle("Part", m)
		p.Name = n
		p.Size = t
		p.CanCollide = n == "HumanoidRootPart" or n == "UpperTorso" or n == "LowerTorso" or n == "Head"
		p.CanQuery = true
		P[n] = p
		return p
	end
	piece("HumanoidRootPart", V3.new(2, 2, 1))
	for n, t in { LowerTorso = V3.new(2, 0.4, 1), UpperTorso = V3.new(2, 1.6, 1), Head = V3.new(1.2, 1.2, 1.2), LeftUpperArm = V3.new(1, 1.17, 1), LeftLowerArm = V3.new(1, 1.05, 1), LeftHand = V3.new(1, 0.3, 1), RightUpperArm = V3.new(1, 1.17, 1), RightLowerArm = V3.new(1, 1.05, 1), RightHand = V3.new(1, 0.3, 1), LeftUpperLeg = V3.new(1, 1.22, 1), LeftLowerLeg = V3.new(1, 1.19, 1), LeftFoot = V3.new(1, 0.3, 1), RightUpperLeg = V3.new(1, 1.22, 1), RightLowerLeg = V3.new(1, 1.19, 1), RightFoot = V3.new(1, 0.3, 1) } do piece(n, t) end
	local function joint(nom, a, b, c0, c1)
		local x = Faux.nouvelle("Motor6D", P[b])
		x.Name = nom
		x.Part0, x.Part1 = P[a], P[b]
		x.C0, x.C1 = CF.new(c0), CF.new(c1)
	end
	joint("Root", "HumanoidRootPart", "LowerTorso", V3.new(0, -1, 0), V3.new(0, -0.2, 0))
	joint("Waist", "LowerTorso", "UpperTorso", V3.new(0, 0.2, 0), V3.new(0, -0.8, 0))
	joint("Neck", "UpperTorso", "Head", V3.new(0, 0.8, 0), V3.new(0, -0.6, 0))
	for _, s in { { "Left", -1 }, { "Right", 1 } } do
		joint(s[1] .. "Shoulder", "UpperTorso", s[1] .. "UpperArm", V3.new(s[2], 0.56, 0), V3.new(-s[2] * 0.5, 0.39, 0))
		joint(s[1] .. "Elbow", s[1] .. "UpperArm", s[1] .. "LowerArm", V3.new(0, -0.33, 0), V3.new(0, 0.26, 0))
		joint(s[1] .. "Wrist", s[1] .. "LowerArm", s[1] .. "Hand", V3.new(0, -0.5, 0), V3.new(0, 0.13, 0))
		joint(s[1] .. "Hip", "LowerTorso", s[1] .. "UpperLeg", V3.new(s[2] * 0.5, -0.2, 0), V3.new(0, 0.42, 0))
		joint(s[1] .. "Knee", s[1] .. "UpperLeg", s[1] .. "LowerLeg", V3.new(0, -0.4, 0), V3.new(0, 0.38, 0))
		joint(s[1] .. "Ankle", s[1] .. "LowerLeg", s[1] .. "Foot", V3.new(0, -0.55, 0), V3.new(0, 0.1, 0))
	end
	local h = Faux.nouvelle("Humanoid", m)
	Faux.nouvelle("Animator", h)
	local at = Faux.nouvelle("Attachment", P.HumanoidRootPart); at.__nom = "RootAttachment"
	m.PrimaryPart = P.HumanoidRootPart
	return m
end
METHODES.Player = {
	LoadCharacterAsync = function(j)
		if Faux.cote ~= "serveur" then vraiErreur("LoadCharacterAsync : serveur seulement", 3) end
		if j.__p.Character then j.__p.Character:Destroy() end
		local m = personnage(j)
		j.__p.Character = m
		m.Parent = Faux.workspace
		task_.wait(0.1)
		emettre(j.CharacterAdded, nil, m)
	end,
	RequestStreamAroundAsync = function(_, p) if typeDe(p) ~= "Vector3" then vraiErreur("RequestStreamAroundAsync attend un Vector3", 3) end end, Kick = function(j, m) noter(Faux.erreurs, "Kick : " .. tostring(m)); j.Parent = nil end, GetJoinData = function(j) return j.__p.__arrivee or {} end,
	GetMouse = function() return Faux.nouvelle("PlayerMouse") end, IsFriendsWithAsync = function() return false end, Move = function() end,
}
METHODES.Players = {
	GetPlayers = function(s) local r = {}; for _, e in s.__enfants do if e.__c == "Player" then table.insert(r, e) end end return r end,
	GetPlayerFromCharacter = function(s, m) for _, e in s.__enfants do if e.__p.Character == m then return e end end return nil end,
	GetPlayerByUserId = function(s, id) for _, e in s.__enfants do if e.UserId == id then return e end end return nil end,
	GetUserThumbnailAsync = function(_, id) return "rbxthumb://type=AvatarHeadShot&id=" .. id, true end,
	GetHumanoidDescriptionFromUserIdAsync = function() return Faux.nouvelle("HumanoidDescription") end,
	CreateHumanoidModelFromDescriptionAsync = function() return personnage({ __nom = "Soldat" }) end,
	CreateHumanoidModelFromUserIdAsync = function() return personnage({ __nom = "Soldat" }) end,
}
METHODES.DataModel = { GetService = function(s, n)
	if not API[n] then vraiErreur(`'{n}' is not a valid Service name`, 3) end
	for _, e in s.__enfants do if e.__c == n then return e end end
	return Faux.nouvelle(n, s)
end, BindToClose = function(_, f) Faux.fermeture = { f = f, cote = Faux.cote } end, IsLoaded = function() return true end }
METHODES.ServiceProvider = METHODES.DataModel
METHODES.ContentProvider = { PreloadAsync = function(_, l) Faux.precharges = l; for _, x in l do if not estInstance(x) then vraiErreur("PreloadAsync attend des objets", 3) end end end }

jeu = Faux.nouvelle("DataModel")
jeu.__nom = "game"
jeu.__p.JobId, jeu.__p.PlaceId, jeu.__p.PrivateServerId, jeu.__p.PrivateServerOwnerId = "", 0, "", 0
Faux.jeu = jeu
Faux.workspace = Faux.nouvelle("Workspace", jeu)
Faux.terrain = Faux.nouvelle("Terrain", Faux.workspace)
Faux.workspace.__p.Terrain = Faux.terrain
Faux.joueurs = Faux.nouvelle("Players", jeu)

------------------------------------------------------------------ Autres types
local function outil(nom, t) return setmetatable(t, { __type = nom }) end
local env = {}
for _, k in { "Vector3", "Vector2", "Color3", "UDim", "UDim2", "Enum", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "NumberRange", "Font", "PhysicalProperties", "Rect", "BrickColor", "Region3", "Ray" } do env[k] = roblox[k] end
env.CFrame = CFrameJuste
-- Énumérations trop récentes pour Lune
local RECENTES = { CompressionAlgorithm = { Zstd = "Enum.CompressionAlgorithm.Zstd" }, CreateContentResult = { Success = "Enum.CreateContentResult.Success" }, PreferredInput = { KeyboardAndMouse = "KeyboardAndMouse", Gamepad = "Gamepad", Touch = "Touch", MicroGamepad = "MicroGamepad" } }
env.Enum = setmetatable({}, { __index = function(_, k) return RECENTES[k] or Enum[k] end })
env.Content = { none = roblox.Content.none, fromUri = roblox.Content.fromUri, fromObject = function(o) if not estInstance(o) then vraiErreur("Content.fromObject attend un objet", 2) end return setmetatable({}, { __type = "FauxContent", __o = o }) end, fromAssetId = function() return roblox.Content.none end }
env.Instance = { new = function(c, p)
	local a = API[c]
	if not a or a.nc or a.sv then vraiErreur(`Unable to create an Instance of type "{c}"`, 2) end
	return Faux.nouvelle(c, p)
end }
env.TweenInfo = { new = function(t, s, d, r, i, w)
	if s ~= nil and typeDe(s) ~= "EnumItem" then vraiErreur("TweenInfo : style", 2) end
	return outil("TweenInfo", { Time = t or 1, EasingStyle = s, EasingDirection = d, RepeatCount = r or 0, Reverses = i or false, DelayTime = w or 0 })
end }
-- Lune oublie la deuxième valeur de NumberSequence.new(a, b) et ColorSequence.new(a, b).
env.NumberSequence = { new = function(a, b) return if b ~= nil then roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, a), roblox.NumberSequenceKeypoint.new(1, b) }) else roblox.NumberSequence.new(a) end }
env.ColorSequence = { new = function(a, b) return if b ~= nil then roblox.ColorSequence.new({ roblox.ColorSequenceKeypoint.new(0, a), roblox.ColorSequenceKeypoint.new(1, b) }) else roblox.ColorSequence.new(a) end }
env.Path2DControlPoint = { new = function(p, g, d)
	for _, u in { p, g or p, d or p } do if typeDe(u) ~= "UDim2" then vraiErreur("Path2DControlPoint attend des UDim2", 2) end end
	return outil("Path2DControlPoint", { Position = p, LeftTangent = g, RightTangent = d })
end }
local MODELE_RAYON = { FilterDescendantsInstances = true, FilterType = true, IgnoreWater = true, CollisionGroup = true, RespectCanCollide = true, BruteForceAllSlow = true, MaxParts = true }
local function params(nom) return function()
	return setmetatable({}, { __type = nom, __d = { FilterDescendantsInstances = {}, FilterType = Enum.RaycastFilterType.Exclude, IgnoreWater = false }, __index = function(s, k) if k == "AddToFilter" then return function(o, l) table.insert(o.FilterDescendantsInstances, l) end end if not MODELE_RAYON[k] then vraiErreur(k .. " n'existe pas sur " .. nom, 2) end return getmetatable(s).__d[k] end, __newindex = function(s, k, v) if not MODELE_RAYON[k] then vraiErreur(k .. " n'existe pas sur " .. nom, 2) end getmetatable(s).__d[k] = v end })
end end
env.RaycastParams, env.OverlapParams = { new = params("RaycastParams") }, { new = params("OverlapParams") }
-- Dates : jours depuis 1970, calendrier grégorien.
env.DateTime = {
	fromUniversalTime = function(a, m, j)
		local y = if m <= 2 then a - 1 else a
		local s = math.floor(y / 400)
		local r = y - s * 400
		local d = math.floor((153 * (m + (if m > 2 then -3 else 9)) + 2) / 5) + (j or 1) - 1
		return { UnixTimestamp = (s * 146097 + r * 365 + math.floor(r / 4) - math.floor(r / 100) + d - 719468) * 86400 }
	end,
}
env.Random = { new = function(g)
	local e = (g or 12345) % 4294967296
	local function u() e = (e * 1664525 + 1013904223) % 4294967296; return (e // 256) / 16777216 end
	return { NextNumber = function(_, a, b) if a then return a + (b - a) * u() end return u() end, NextInteger = function(_, a, b) return math.min(b, math.floor(a + (b - a + 1) * u())) end, NextUnitVector = function() return V3.new(u() - 0.5, u() - 0.5, u() - 0.5).Unit end, Shuffle = function(_, l) for i = #l, 2, -1 do local k = math.floor(u() * i) + 1; l[i], l[k] = l[k], l[i] end end }
end }
env.task = task_
env.typeof = typeDe
env.game, env.workspace = jeu, Faux.workspace
env.warn = function(...) local t = {}; for i, x in table.pack(...) do if i ~= "n" then t[i] = tostring(x) end end noter(Faux.avis, "warn : " .. table.concat(t, " ")) end
env.print = function(...) if Faux.bavard then print(...) end end
env.tick = nil
env.time = function() return Faux.temps end
env.os = { clock = function() return Faux.temps end, time = function() return (Faux.date or 1798200000) + math.floor(Faux.temps) end, date = os.date }
env.shared, env._G = {}, {}
for _, k in { "string", "table", "math", "coroutine", "buffer", "bit32", "utf8", "debug", "pairs", "ipairs", "next", "select", "type", "tostring", "tonumber", "pcall", "xpcall", "error", "assert", "setmetatable", "getmetatable", "rawget", "rawset", "rawequal", "rawlen", "unpack", "vector" } do env[k] = getfenv()[k] end
-- Étiquettes du MicroProfiler : absentes de Lune, vérifiées ici (chaque ouverture doit être refermée).
local ouvertes = 0
env.debug = { profilebegin = function(n) if type(n) ~= "string" then error("profilebegin attend un nom", 2) end ouvertes += 1 end, profileend = function() ouvertes -= 1; if ouvertes < 0 then ouvertes = 0; error("profileend sans profilebegin", 2) end end, traceback = debug.traceback, info = debug.info, setmemorycategory = function() end }
-- Un appel protégé rend le côté d'origine
env.coroutine = table.clone(coroutine)
env.coroutine.create = function(f) return fil(f) end
env.coroutine.resume = function(co, ...) coteDe[co] = coteDe[co] or Faux.cote; return coroutine.resume(co, ...) end
Faux.env = env

local caches = {}
local function executer(s, cote)
	local e = table.clone(env)
	e.script = s
	e.require = function(m)
		if not estInstance(m) or m.__c ~= "ModuleScript" then vraiErreur("require attend un ModuleScript, reçu " .. tostring(m), 2) end
		local cote2 = Faux.cote
		caches[cote2] = caches[cote2] or {}
		local c = caches[cote2][m]
		if c == nil then
			caches[cote2][m] = "en cours"
			local r = executer(m, cote2)
			caches[cote2][m] = { v = r }
			return r
		elseif c == "en cours" then
			vraiErreur("Requires en boucle : " .. m:GetFullName(), 2)
		end
		return c.v
	end
	local source = rawget(s, "__source")
	local f = luau.load(if type(source) == "string" then source else source(), { debugName = s:GetFullName(), environment = e, injectGlobals = false, codegenEnabled = true })
	return f()
end
function Faux.requerir(m, cote)
	local avant = Faux.cote
	Faux.cote = cote or avant
	local e = { }
	local r
	caches[Faux.cote] = caches[Faux.cote] or {}
	if caches[Faux.cote][m] then r = caches[Faux.cote][m].v else caches[Faux.cote][m] = "en cours"; r = executer(m, Faux.cote); caches[Faux.cote][m] = { v = r } end
	Faux.cote = avant
	return r, e
end

-- Range un dossier de fichiers dans le faux jeu, comme Rojo.
function Faux.dossier(chemin, parent)
	for _, n in fs.readDir(chemin) do
		local c = chemin .. "/" .. n
		if fs.isDir(c) then
			-- Un dossier qui contient init.luau devient un module, comme avec Rojo.
			local init = fs.isFile(c .. "/init.luau")
			local d = Faux.nouvelle(if init then "ModuleScript" else "Folder", parent)
			d.__nom = n
			if init then rawset(d, "__source", fs.readFile(c .. "/init.luau")) end
			Faux.dossier(c, d)
		elseif n ~= "init.luau" then
			local base, genre = string.match(n, "^(.-)%.(%a+)%.luau$")
			local classe = "ModuleScript"
			if genre == "server" then classe = "Script" elseif genre == "client" then classe = "LocalScript" else base = string.gsub(n, "%.luau$", "") end
			local s = Faux.nouvelle(classe, parent)
			s.__nom = base
			rawset(s, "__source", fs.readFile(c))
		end
	end
end
function Faux.lancerScripts(racine, classe, cote)
	for _, s in racine:GetDescendants() do
		if s.__c == classe then
			local co = coroutine.create(function() executer(s, cote) end)
			coteDe[co] = cote
			reprendre(co)
		end
	end
end
-- Fait arriver un joueur. Renvoie le Player.
function Faux.arriver(nom, id, donnees)
	local j = Faux.nouvelle("Player")
	j.__nom = nom
	j.__p.UserId, j.__p.DisplayName, j.__p.__cote, j.__p.__arrivee = id, nom, "joueur" .. id, donnees
	Faux.joueurCote["joueur" .. id] = j
	Faux.nouvelle("PlayerGui", j)
	Faux.nouvelle("PlayerScripts", j)
	Faux.nouvelle("Backpack", j)
	j.Parent = Faux.joueurs
	emettre(Faux.joueurs.PlayerAdded, nil, j)
	return j
end
function Faux.partir(j)
	emettre(Faux.joueurs.PlayerRemoving, nil, j)
	Faux.joueurCote[j.__p.__cote] = nil
	if j.__p.Character then j.__p.Character:Destroy() end
	j.Parent = nil
end

-- Physique très simple : une boule par personnage, avec gravité, forces et collisions.
local function physique(dt)
	for _, j in Faux.joueurs:GetPlayers() do
		local c = j.__p.Character
		local r = c and enfant(c, "HumanoidRootPart")
		if r and not r.Anchored then
			local v = r.__p.AssemblyLinearVelocity or V3.new()
			local g = Faux.workspace.Gravity
			local a = V3.new(0, -g, 0)
			for _, f in r.__enfants do
				if f.__c == "VectorForce" and f.Enabled then a += f.Force / r.AssemblyMass end
			end
			v += a * dt
			local h = enfant(c, "Humanoid")
			local etat = h and h.__p.__etat
			local p = cfDe(r).Position
			local sol
			local etats = Enum.HumanoidStateType
			if etat ~= etats.Physics and h then
				local d = h.__p.MoveDirection or V3.new()
				v = V3.new(d.X * h.WalkSpeed, v.Y, d.Z * h.WalkSpeed)
			end
			local pas = v * dt
			if r.CanCollide then
				-- Trois tentatives de glisse contre les obstacles
				for _ = 1, 3 do
					if pas.Magnitude < 1e-4 then break end
					local par = env.RaycastParams.new()
					par.FilterDescendantsInstances = { c }
					local x = Faux.rayon(p, pas, par, 1.2)
					if not x then break end
					local n = x.Normal
					pas -= n * (pas:Dot(n) - 0.001)
					v -= n * math.min(0, v:Dot(n))
				end
			end
			p += pas
			if r.CanCollide then
				local par = env.RaycastParams.new()
				par.FilterDescendantsInstances = { c }
				local bas = Faux.rayon(p, V3.new(0, -3.2, 0), par, 0.3)
				if bas and v.Y <= 1 then
					sol = true
					p = V3.new(p.X, math.max(p.Y, bas.Position.Y + 3), p.Z)
					v = V3.new(v.X, math.max(0, v.Y), v.Z)
				end
			end
			if h then h.__p.__sol = sol end
			r.__p.AssemblyLinearVelocity = v
			r.__p.CFrame = CF.new(p) * cfDe(r).Rotation
		end
	end
end
-- Avance d'une image, dans l'ordre de Roblox.
function Faux.image(dt)
	Faux.temps += dt
	taches()
	local rs = jeu:GetService("RunService")
	for cote, j in table.clone(Faux.joueurCote) do
		for _, x in table.clone(Faux.rendus[cote] or {}) do
			local co = coroutine.create(x.f)
			coteDe[co] = cote
			reprendre(co, dt)
		end
	end
	for _, n in { "RenderStepped", "PreRender", "PreAnimation" } do
		if rs.__s[n] then emettre(rs.__s[n], nil, dt) end
	end
	if rs.__s.Stepped then emettre(rs.__s.Stepped, nil, Faux.temps, dt) end
	if rs.__s.PreSimulation then emettre(rs.__s.PreSimulation, nil, dt) end
	physique(dt)
	if rs.__s.PostSimulation then emettre(rs.__s.PostSimulation, nil, dt) end
	if rs.__s.Heartbeat then emettre(rs.__s.Heartbeat, nil, dt) end
end
function Faux.avancer(duree, dt)
	dt = dt or 1 / 60
	for _ = 1, math.ceil(duree / dt - 1e-6) do Faux.image(dt) end
end
-- Envoie une touche comme si le joueur l'avait appuyée.
function Faux.touche(nom, bas)
	Faux.touches[nom] = bas
	local e = Enum.KeyCode
	local ok, k = pcall(function() return e[nom] end)
	local i = { KeyCode = if ok then k else e.Unknown, UserInputType = if ok then Enum.UserInputType.Keyboard else Enum.UserInputType[nom], UserInputState = if bas then Enum.UserInputState.Begin else Enum.UserInputState.End, Position = V3.new(960, 540, 0), Delta = V3.new() }
	emettre(jeu:GetService("UserInputService")[if bas then "InputBegan" else "InputEnded"], nil, i, false)
end
-- Clique sur un bouton de l'interface.
-- Change la taille de l'écran d'un joueur.
function Faux.ecran(cote, l, h)
	local c = Faux.cameras[cote]
	c.__p.ViewportSize = roblox.Vector2.new(l, h)
	if c.__s["~ViewportSize"] then emettre(c.__s["~ViewportSize"], nil) end
end
function Faux.cliquer(b, cote)
	local c = Faux.cote
	Faux.cote = cote or c
	for _, n in { "MouseButton1Click", "Activated" } do if b.__s[n] then emettre(b.__s[n], nil) end end
	Faux.cote = c
end
-- Écrit un arbre d'interface en JSON, pour le dessiner hors de Roblox.
local GARDE = { "Size", "Position", "AnchorPoint", "AutomaticSize", "Visible", "ZIndex", "LayoutOrder", "Rotation", "ClipsDescendants", "BackgroundColor3", "BackgroundTransparency", "Text", "TextSize", "FontFace", "TextColor3", "TextTransparency", "TextXAlignment", "TextYAlignment", "TextWrapped", "TextTruncate", "TextStrokeTransparency", "TextStrokeColor3", "RichText", "LineHeight", "PlaceholderText", "PlaceholderColor3", "ImageTransparency", "ImageColor3", "ScaleType", "GroupTransparency", "Enabled", "DisplayOrder", "Scale", "Padding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "HorizontalFlex", "VerticalFlex", "CellSize", "CellPadding", "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom", "CornerRadius", "Thickness", "Transparency", "Color", "Color3", "Closed", "ApplyStrokeMode", "MinSize", "MaxSize", "AspectRatio", "Offset", "TileSize", "ImageRectOffset", "ImageRectSize", "LineJoinMode" }
local function ecrit(v)
	local t = typeDe(v)
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } elseif t == "UDim" then return { v.Scale, v.Offset } elseif t == "Vector2" then return { v.X, v.Y }
	elseif t == "Color3" then return { v.R, v.G, v.B } elseif t == "EnumItem" then return v.Name elseif t == "Font" then return { f = v.Family, w = v.Weight.Value }
	elseif t == "ColorSequence" then local r = {}; for _, k in v.Keypoints do table.insert(r, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end return r
	elseif t == "NumberSequence" then local r = {}; for _, k in v.Keypoints do table.insert(r, { k.Time, k.Value }) end return r
	elseif t == "number" or t == "string" or t == "boolean" then return v end
	return nil
end
function Faux.arbre(o)
	local r = { c = o.__c, n = o.__nom, p = {}, a = {}, e = {} }
	for _, k in GARDE do if o.__p[k] ~= nil then r.p[k] = ecrit(o.__p[k]) end end
	for k, v in o.__attr do r.a[k] = ecrit(v) end
	if o.__p.__points then
		r.p.__points = {}
		for _, q in o.__p.__points do table.insert(r.p.__points, { p = ecrit(q.Position), g = q.LeftTangent and ecrit(q.LeftTangent), d = q.RightTangent and ecrit(q.RightTangent) }) end
	end
	for _, e in o.__enfants do table.insert(r.e, Faux.arbre(e)) end
	return r
end
function Faux.base64(b)
	local s = buffer.tostring(b)
	local T = {}
	for i = 0, 63 do T[string.byte(string.sub("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i + 1, i + 1))] = i end
	local n = #s
	local fin = if string.sub(s, -2) == "==" then 2 elseif string.sub(s, -1) == "=" then 1 else 0
	local r = buffer.create(n / 4 * 3 - fin)
	local o = 0
	for i = 1, n, 4 do
		local x = T[string.byte(s, i)] * 262144 + T[string.byte(s, i + 1)] * 4096 + (T[string.byte(s, i + 2)] or 0) * 64 + (T[string.byte(s, i + 3)] or 0)
		for _, v in { x // 65536, x // 256 % 256, x % 256 } do if o < buffer.len(r) then buffer.writeu8(r, o, v); o += 1 end end
	end
	return r
end
function Faux.bilan()
	for _, a in Faux.avis do print("  avis :", a, if compte[a] > 1 then `(x{compte[a]})` else "") end
	for _, e in Faux.erreurs do print("  ERREUR", if compte[e] > 1 then `(x{compte[e]})` else "", e) end
	return #Faux.erreurs
end
return Faux

--!nocheck
-- Charge les modules purs du jeu hors de Roblox, avec Lune.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Charge = {}
local RACINE = "src/partage/"
local cache = {}
local env = {}
for _, k in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum", "Instance", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint", "NumberRange", "Font", "PhysicalProperties", "Rect", "BrickColor", "Region3" } do
	env[k] = roblox[k]
end
-- Lune inverse CFrame.lookAt (la rotation sort transposée). On le recalcule comme dans Roblox.
do
	local vrai, V3 = roblox.CFrame, roblox.Vector3
	local function regarde(p, dir, haut)
		local z = -dir.Unit
		local x = (haut or V3.new(0, 1, 0)):Cross(z)
		x = if x.Magnitude < 1e-5 then V3.new(1, 0, 0) else x.Unit
		return vrai.fromMatrix(p, x, z:Cross(x), z)
	end
	env.CFrame = setmetatable({
		lookAt = function(a, b, haut) return regarde(a, b - a, haut) end,
		lookAlong = function(a, dir, haut) return regarde(a, dir, haut) end,
	}, { __index = vrai })
end
Charge.env = env
local function noeud(chemin)
	return setmetatable({ __chemin = chemin }, { __index = function(t, k)
		local c = rawget(t, "__chemin")
		if k == "Parent" then return noeud(string.match(c, "^(.*)/[^/]+$") or "") end
		if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return noeud(if c == "" then n else c .. "/" .. n) end end
		return noeud(if c == "" then k else c .. "/" .. k)
	end })
end
function Charge.module(chemin)
	if cache[chemin] then return cache[chemin].v end
	local e = table.clone(env)
	e.script = noeud(chemin)
	e.require = function(n) return Charge.module(n.__chemin) end
	local f = luau.load(fs.readFile(RACINE .. chemin .. ".luau"), { debugName = chemin, environment = e, injectGlobals = true, codegenEnabled = true })
	local v = f()
	cache[chemin] = { v = v }
	return v
end
return Charge

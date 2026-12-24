--!strict
-- Titan normal : lent et lourd tant qu'il n'a vu personne, puis il court tout droit pour attraper.
local Commun = require(script.Parent.Commun)
local Normal = {}
function Normal.penser(t: any, dt: number)
	Commun.penser(t, dt)
end
return Normal

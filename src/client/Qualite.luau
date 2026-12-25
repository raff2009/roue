--!strict
-- LA QUALITÉ D'IMAGE. En automatique, le jeu mesure lui-même sa fluidité et choisit basse, moyenne ou haute.
-- Un téléphone commence en moyenne, un ordinateur en haute. Ça baisse vite si ça rame, et ça remonte doucement.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Monde).QualiteAuto
local Contexte = require(script.Parent.Contexte)
local Qualite = {}
local ORDRE = { "basse", "moyenne", "haute" }

local telephone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local cran = if telephone then 2 else 3
local plafond = cran -- plus haut cran encore permis
local temps, images, mauvais, bons, calme = 0, 0, 0, 0, C.attente

local function appliquer()
	if Contexte.options.qualiteAuto ~= false and Contexte.options.qualite ~= ORDRE[cran] then
		Contexte.options.qualite = ORDRE[cran]
		Contexte.dire("options")
	end
end
Qualite.appliquer = appliquer

-- À appeler à chaque image, avec sa vraie durée.
function Qualite.avancer(dt: number)
	if Contexte.options.qualiteAuto == false then
		return
	end
	calme -= dt
	if Contexte.ecran ~= "jeu" or calme > 0 or dt > 0.5 then -- chargements et fenêtre mise de côté ne comptent pas
		temps, images = 0, 0
		return
	end
	temps += dt
	images += 1
	if temps < C.mesure then
		return
	end
	local ips = images / temps
	temps, images = 0, 0
	local voulu = if telephone then C.telephone else C.ordinateur
	if ips < voulu * 0.86 then
		mauvais, bons = mauvais + 1, 0
	elseif ips > voulu * 0.97 then
		mauvais, bons = 0, bons + 1
	else
		mauvais = math.max(0, mauvais - 1)
	end
	if mauvais >= 2 and cran > 1 then
		plafond = cran -- ce cran est trop lourd : il faudra être longtemps fluide pour y revenir
		cran -= 1
		mauvais, bons, calme = 0, 0, C.attente
		appliquer()
	elseif cran < 3 and bons >= (if cran + 1 >= plafond then C.remonter * 4 else C.remonter) then
		cran += 1
		mauvais, bons, calme = 0, 0, C.attente
		appliquer()
	end
end

return Qualite

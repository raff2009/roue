--!strict
-- Les achats, côté joueur : la fenêtre d'achat de Roblox pour les Robux, et le pack qui dépanne quand il manque de l'or.
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Achats = {}

-- cle : l'identifiant d'un pack, d'un objet en Robux, ou « pass_<numéro> ». numero : le produit créé sur le site Roblox.
function Achats.robux(cle: string, numero: number)
	if numero > 0 then
		pcall(function()
			MarketplaceService:PromptProductPurchase(Contexte.joueur, numero)
		end)
	elseif RunService:IsStudio() then
		Reseau.Demande:FireServer("essayerProduit", cle)
	else
		Contexte.dire("avis", "Cet article arrive bientôt.")
	end
end
-- Le vrai prix, demandé à Roblox une fois le produit créé. En attendant, celui de Config/Boutique.
local prix: { [number]: number } = {}
function Achats.prix(numero: number, prevu: number, recu: (number) -> ())
	recu(prix[numero] or prevu)
	if numero > 0 and not prix[numero] then
		task.spawn(function()
			local ok, d = pcall(function(): any
				return MarketplaceService:GetProductInfoAsync(numero, Enum.InfoType.Product)
			end)
			if ok and d and d.PriceInRobux then
				prix[numero] = d.PriceInRobux
				recu(d.PriceInRobux)
			end
		end)
	end
end
-- Le plus petit pack qui couvre ce qui manque (ou le plus gros).
function Achats.pack(monnaie: string, manque: number): any
	local mieux, gros: any = nil, nil
	for _, p in Butin.Packs do
		local n = p[monnaie]
		if n then
			if n >= manque and (not mieux or n < mieux[monnaie]) then
				mieux = p
			end
			if not gros or n > gros[monnaie] then
				gros = p
			end
		end
	end
	return mieux or gros
end

return Achats

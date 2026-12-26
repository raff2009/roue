--!strict
-- L'aide : quatre conseils pour bien commencer.
local Kit = require(script.Parent.Kit)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Aide = {}

-- Icône, titre, texte. Ajoute une ligne pour ajouter un conseil.
local CONSEILS = {
	{ "missions", "PREMIÈRE MISSION ?", "Commence par le terrain d'entraînement : JOUER, puis MISSIONS, puis S'ENTRAÎNER. Tu y apprends à voler sans danger." },
	{ "cible", "VISE LA NUQUE", "Un titan ne tombe que si tu coupes sa nuque, en arrivant vite et par derrière." },
	{ "reservoir", "GAZ ET LAMES", "Des caisses de ravitaillement rechargent ton gaz et tes lames. Elles sont montrées en mission." },
	{ "amis", "JOUE AVEC TES AMIS", "Choisis une mission, puis AVEC MES AMIS. Donne-leur le code de ton escouade : ils l'écrivent dans REJOINDRE." },
}

function Aide.construire(parent: Frame): any
	local z = Kit.defile(parent, D2(0, 0), UDim2.fromScale(1, 1))
	Kit.liste(z, "y", 14)
	Kit.marges(z, 6, 6)
	for i, m in CONSEILS do
		local c = Kit.carte(z, nil, D(1, -12, 0, 102), C.Fond, { rayon = 18, motif = true, props = { LayoutOrder = i } })
		Kit.icone(c, m[1], 80, nil, nil, D(0, 12, 0.5, 0), V2(0, 0.5))
		Kit.texte(c, m[2], 24, { pos = D2(108, 10), dim = D(1, -124, 0, 30) })
		Kit.texte(c, m[3], 17, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(108, 42), dim = D(1, -124, 0, 52) })
	end
	return {
		ouvrir = function()
			Kit.cascade(z)
		end,
	}
end

return Aide

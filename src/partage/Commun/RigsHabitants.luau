--!strict
-- Squelettes des habitants (fichier écrit par outils/habitants/livrer.py, ne pas modifier à la main).
local V = Vector3.new
local H: any = {}
H.Os = { "bassin", "colonne", "buste", "cou", "tete", "epauleG", "coudeG", "poignetG", "epauleD", "coudeD", "poignetD", "hancheG", "genouG", "chevilleG", "orteilG", "hancheD", "genouD", "chevilleD", "orteilD" }
H.Parents = ({ false, "bassin", "colonne", "buste", "cou", "buste", "epauleG", "coudeG", "buste", "epauleD", "coudeD", "bassin", "hancheG", "genouG", "chevilleG", "bassin", "hancheD", "genouD", "chevilleD" } :: { any })
H.Palettes = 5
H.Rigs = {
	homme = { bassin = V(0, 0.537, -0.0039), colonne = V(-0, 0.6276, 0.0091), buste = V(0, 0.6627, 0.0138), cou = V(0, 0.8606, -0.0086), tete = V(0, 0.9158, -0.0269), epauleG = V(-0.1076, 0.8006, -0.0123), coudeG = V(-0.2032, 0.691, -0.011), poignetG = V(-0.2793, 0.6187, -0.1183), epauleD = V(0.1076, 0.8006, -0.0123), coudeD = V(0.2032, 0.691, -0.011), poignetD = V(0.2793, 0.6187, -0.1183), hancheG = V(-0.0628, 0.5339, 0.0022), genouG = V(-0.0873, 0.2901, -0.0176), chevilleG = V(-0.1123, 0.0414, -0.0108), orteilG = V(-0.1185, 0.0162, -0.0905), hancheD = V(0.0628, 0.5339, 0.0022), genouD = V(0.0873, 0.2901, -0.0176), chevilleD = V(0.1123, 0.0414, -0.0108), orteilD = V(0.1185, 0.0162, -0.0905) },
	paysan = { bassin = V(0, 0.5418, -0.0039), colonne = V(0, 0.6319, 0.0101), buste = V(0, 0.6659, 0.0203), cou = V(0, 0.8622, -0.0072), tete = V(0, 0.9145, -0.0243), epauleG = V(-0.1061, 0.8021, -0.0088), coudeG = V(-0.2009, 0.6966, -0.012), poignetG = V(-0.2728, 0.6284, -0.1134), epauleD = V(0.1061, 0.8021, -0.0088), coudeD = V(0.2009, 0.6966, -0.012), poignetD = V(0.2728, 0.6284, -0.1134), hancheG = V(-0.0656, 0.5318, 0.0022), genouG = V(-0.0884, 0.2982, -0.0168), chevilleG = V(-0.1073, 0.0405, -0.0051), orteilG = V(-0.1135, 0.0164, -0.0856), hancheD = V(0.0656, 0.5318, 0.0022), genouD = V(0.0884, 0.2982, -0.0168), chevilleD = V(0.1073, 0.0405, -0.0051), orteilD = V(0.1135, 0.0164, -0.0856) },
	femme = { bassin = V(0, 0.5186, -0.0146), colonne = V(0, 0.6035, 0), buste = V(0, 0.6604, -0.0076), cou = V(0, 0.8461, 0.0007), tete = V(0, 0.9157, -0.0254), epauleG = V(-0.0966, 0.7942, -0.013), coudeG = V(-0.1952, 0.6863, -0.0154), poignetG = V(-0.264, 0.6112, -0.1001), epauleD = V(0.0966, 0.7942, -0.013), coudeD = V(0.1952, 0.6863, -0.0154), poignetD = V(0.264, 0.6112, -0.1001), hancheG = V(-0.0617, 0.5116, -0.0108), genouG = V(-0.0843, 0.2801, -0.0298), chevilleG = V(-0.1035, 0.0429, -0.0185), orteilG = V(-0.1108, 0.0155, -0.0929), hancheD = V(0.0617, 0.5116, -0.0108), genouD = V(0.0843, 0.2801, -0.0298), chevilleD = V(0.1035, 0.0429, -0.0185), orteilD = V(0.1108, 0.0155, -0.0929) },
	garde = { bassin = V(0, 0.537, -0.0039), colonne = V(-0, 0.6276, 0.0091), buste = V(0, 0.6627, 0.0138), cou = V(0, 0.8606, -0.0086), tete = V(0, 0.9158, -0.0269), epauleG = V(-0.1076, 0.8006, -0.0123), coudeG = V(-0.2032, 0.691, -0.011), poignetG = V(-0.2793, 0.6187, -0.1183), epauleD = V(0.1076, 0.8006, -0.0123), coudeD = V(0.2032, 0.691, -0.011), poignetD = V(0.2793, 0.6187, -0.1183), hancheG = V(-0.0628, 0.5339, 0.0022), genouG = V(-0.0873, 0.2901, -0.0176), chevilleG = V(-0.1123, 0.0414, -0.0108), orteilG = V(-0.1185, 0.0162, -0.0905), hancheD = V(0.0628, 0.5339, 0.0022), genouD = V(0.0873, 0.2901, -0.0176), chevilleD = V(0.1123, 0.0414, -0.0108), orteilD = V(0.1185, 0.0162, -0.0905) },
}
-- Les os d’un habitant, avec leur place (hauteur du corps = 1).
function H.osDe(sorte: string): { any }
	local l = {}
	for i, nom in H.Os do
		l[i] = { nom = nom, parent = H.Parents[i] or nil, place = H.Rigs[sorte][nom] }
	end
	return l
end
return H

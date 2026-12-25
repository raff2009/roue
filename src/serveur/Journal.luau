--!strict
-- Le journal des sérums gagnés en mission : qui, quel titan, quelle mission, quand. Pour vérifier en cas de bug ou de triche.
-- Il s'enregistre dans le stockage « Vertige_Journal_Serums », une fiche par joueur (clé j_ suivi de son numéro).
local DataStoreService = game:GetService("DataStoreService")
local Journal = {}
Journal.derniers = {} :: { any } -- ceux de ce serveur, du plus vieux au plus récent
local MAX = 200

function Journal.noter(j: Player, id: string, mission: string, reglages: any, source: string)
	local ligne = { titan = id, mission = mission, map = reglages.id, rang = reglages.rang, source = source, date = os.time(), serveur = game.JobId }
	table.insert(Journal.derniers, { joueur = j.UserId, ligne = ligne })
	if #Journal.derniers > MAX then
		table.remove(Journal.derniers, 1)
	end
	local cle = "j_" .. j.UserId
	task.spawn(function()
		for essai = 1, 5 do
			local ok, erreur = pcall(function()
				DataStoreService:GetDataStore("Vertige_Journal_Serums"):UpdateAsync(cle, function(ancien: any)
					local l = if type(ancien) == "table" then ancien else {}
					table.insert(l, ligne)
					while #l > MAX do
						table.remove(l, 1)
					end
					return l
				end)
			end)
			if ok then
				return
			elseif essai == 5 then
				warn(`VERTIGE : sérum {id} gagné par {cle} (mission {mission}), pas noté dans le journal : {erreur}`)
			end
			task.wait(essai * 2)
		end
	end)
end

return Journal

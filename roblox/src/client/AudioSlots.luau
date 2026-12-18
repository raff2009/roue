-- Emplacements audio. Chaque entrée crée un Sound dans le SoundGroup indiqué.
-- soundId : renseigner avec un identifiant rbxassetid://... dont vous avez les droits d'usage.
--           Vide = aucun son (pas d'erreur). Ne rien inventer : ces identifiants sont à fournir.
-- Groupes : Musique, Ambiance, Effets, Interface (réglables séparément dans Audio.setGroupVolume).
return {
	lobbyAmbience = { group = "Ambiance", soundId = "", looped = true, volume = 0.35 },
	calmMusic = { group = "Musique", soundId = "", looped = true, volume = 0.30 },
	uiClick = { group = "Interface", soundId = "", looped = false, volume = 0.50 },
	purchase = { group = "Effets", soundId = "", looped = false, volume = 0.70 },
	crateOpen = { group = "Effets", soundId = "", looped = false, volume = 0.80 },
	rareUnlock = { group = "Effets", soundId = "", looped = false, volume = 0.90 },
}

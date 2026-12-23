--!strict
-- Range les positions des titans dans un petit bloc de données : 12 octets par titan.
local Paquet = {}
export type Ligne = { id: number, x: number, y: number, z: number, lacet: number, vitesse: number, regard: number }
local E = 20 -- précision : 1/20 de stud
local TAILLE = 12

function Paquet.ecrire(instant: number, lignes: { Ligne }): buffer
	local b = buffer.create(8 + #lignes * TAILLE)
	buffer.writef64(b, 0, instant)
	for i, l in lignes do
		local o = 8 + (i - 1) * TAILLE
		buffer.writeu8(b, o, l.id)
		buffer.writeu8(b, o + 1, l.regard)
		buffer.writei16(b, o + 2, math.clamp(math.round(l.x * E), -32767, 32767))
		buffer.writei16(b, o + 4, math.clamp(math.round(l.y * E), -32767, 32767))
		buffer.writei16(b, o + 6, math.clamp(math.round(l.z * E), -32767, 32767))
		buffer.writei16(b, o + 8, math.round(((l.lacet + math.pi) % (2 * math.pi) - math.pi) / math.pi * 32767))
		buffer.writeu16(b, o + 10, math.clamp(math.round(l.vitesse * 100), 0, 65535))
	end
	return b
end

function Paquet.lire(b: buffer): (number, { Ligne })
	local lignes = {}
	for i = 1, (buffer.len(b) - 8) // TAILLE do
		local o = 8 + (i - 1) * TAILLE
		lignes[i] = {
			id = buffer.readu8(b, o), regard = buffer.readu8(b, o + 1),
			x = buffer.readi16(b, o + 2) / E, y = buffer.readi16(b, o + 4) / E, z = buffer.readi16(b, o + 6) / E,
			lacet = buffer.readi16(b, o + 8) / 32767 * math.pi, vitesse = buffer.readu16(b, o + 10) / 100,
		}
	end
	return buffer.readf64(b, 0), lignes
end

return Paquet

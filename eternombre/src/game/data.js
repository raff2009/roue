// Données du jeu : objets, boutiques, marchands, coffres et rumeurs (texte en français).
// Champs d'un objet :
//   price  : prix d'achat chez le marchand        sell : prix de revente chez Grubnik
//   slot   : emplacement d'équipement              stats : dégâts (dmg), vitesse (spd), défense (def)
//   use    : effet à l'usage (pct, heal, buff/buffs, reveal, raw, mystery)
//   throw  : à lancer, réservé au combat           rune : type de rune appliquée à une lame

export const ITEMS = {
  // Potions (Morvax)
  potion_heal: { name: 'Potion de soin', cat: 'potion', color: '#c8282f', icon: 'flask', desc: 'Rend 50 % de vie.', use: { pct: 50 }, rarity: 'peu_commun' },
  potion_heal_big: { name: 'Grande potion de soin', cat: 'potion', color: '#6e0c14', icon: 'flask', desc: 'Rend 100 % de vie.', use: { pct: 100 }, rarity: 'rare' },
  potion_force: { name: 'Potion de force', cat: 'potion', color: '#e0802a', icon: 'flask', desc: 'Dégâts ×1,5 pendant 60 s. Aura orange.', use: { buff: ['force', 'Force', 60] }, rarity: 'peu_commun' },
  potion_invis: { name: "Potion d'invisibilité", cat: 'potion', color: '#a9c8ec', icon: 'flask', desc: 'Semi-transparent pendant 30 s. Les PNJ ne vous voient plus.', use: { buff: ['invis', 'Invisible', 30] }, rarity: 'rare' },
  potion_speed: { name: 'Potion de vitesse', cat: 'potion', color: '#48d070', icon: 'flask', desc: 'Course plus rapide pendant 45 s, avec une traînée.', use: { buff: ['speed', 'Vitesse', 45] }, rarity: 'peu_commun' },
  potion_night: { name: 'Potion de vision nocturne', cat: 'potion', color: '#9a5ae0', icon: 'flask', desc: 'Voir dans le noir pendant 2 min.', use: { buff: ['night', 'Vision nocturne', 120] }, rarity: 'peu_commun' },
  potion_stone: { name: 'Potion de peau de pierre', cat: 'potion', color: '#8c8f94', icon: 'flask', desc: 'Dégâts reçus −40 % pendant 45 s. La peau prend une teinte de pierre.', use: { buff: ['stone', 'Peau de pierre', 45] }, rarity: 'epique' },
  potion_chance: { name: 'Potion de chance', cat: 'potion', color: '#e8c040', icon: 'flask', desc: 'Pendant 5 min, les coffres donnent 50 % d’or en plus.', use: { buff: ['chance', 'Chance', 300] }, rarity: 'epique' },
  potion_weak: { name: 'Potion de faiblesse', cat: 'potion', color: '#2c4a22', icon: 'flask', desc: 'À lancer sur un ennemi : ses dégâts sont réduits de moitié pendant 30 s.', throw: true },
  potion_fire: { name: 'Potion de feu', cat: 'potion', color: '#ff3a1a', icon: 'flask', desc: 'À lancer : elle explose en flammes au contact.', throw: true },
  potion_mystery: { name: 'Fiole mystère', cat: 'potion', color: '#1a1a1e', icon: 'flask', desc: 'Effet au hasard, bon ou mauvais. Personne ne sait lequel avant de boire.', use: { mystery: true } },

  // Cuisine de Mère Odda
  food_pain: { name: 'Pain noir et fromage', cat: 'food', color: '#b07a3e', icon: 'bread', desc: 'Petit soin : +10 de vie.', use: { heal: 10 } },
  food_ragout: { name: 'Ragoût de sanglier', cat: 'food', color: '#8a3a2a', icon: 'bowl', desc: 'Rend 25 de vie. Vie max +10 pendant 5 min.', use: { heal: 25, buff: ['ragout', 'Ragoût', 300] }, rarity: 'peu_commun' },
  food_champi: { name: 'Brochette de champignons', cat: 'food', color: '#3af0c8', icon: 'skewer', desc: 'Vision nocturne légère pendant 60 s.', use: { buff: ['night', 'Vision légère', 60] } },

  // Boucherie de Gorga
  meat_brochette: { name: 'Petite brochette', cat: 'food', color: '#8a3a2a', icon: 'skewer', desc: 'Petit soin : +15 de vie.', use: { heal: 15 } },
  meat_saucisse: { name: 'Saucisses grillées', cat: 'food', color: '#9a4a30', icon: 'sausage', desc: 'Soin moyen : +30 de vie.', use: { heal: 30 } },
  meat_cote: { name: 'Côtes de sanglier', cat: 'food', color: '#8a3a2a', icon: 'rib', desc: 'Rend 30 de vie. Endurance +20 % pendant 3 min.', use: { heal: 30, buff: ['endu', 'Endurance', 180] }, rarity: 'peu_commun' },
  meat_jambon: { name: 'Gros jambon rôti', cat: 'food', color: '#b8643a', icon: 'ham', desc: 'Rend 20 de vie. Vie max +20 pendant 5 min.', use: { heal: 20, buff: ['jambon', 'Gros jambon', 300] }, rarity: 'peu_commun' },
  meat_cuisse: { name: 'Cuisse de bête géante', cat: 'food', color: '#a04a2a', icon: 'leg', desc: 'Gros soin : +60 de vie. Force +20 % pendant 5 min.', use: { heal: 60, buff: ['force20', 'Force +20 %', 300] } },
  meat_crue: { name: 'Viande crue', cat: 'food', color: '#6a1e1e', icon: 'meat', desc: 'Mangée crue, loin du feu, elle rend malade. Cuite au feu de camp : +20 de vie.', use: { raw: true } },

  // Taverne du Gobelin Ivre (Hobb)
  food_hydromel: { name: 'Hydromel', cat: 'food', color: '#e0b84a', icon: 'mug', desc: 'Endurance +20 % pendant 2 min, vision un peu floue.', use: { buffs: [['endu', 'Endurance', 120], ['flou', 'Vision floue', 120]] } },
  drink_biere: { name: 'Bière brune', cat: 'food', color: '#6a3a14', icon: 'mug', desc: 'Petit soin : +12 de vie.', use: { heal: 12 } },
  drink_vin: { name: 'Vin noir', cat: 'food', color: '#3a0a16', icon: 'bottle', desc: 'Chaleur dans les veines pendant 3 min (résistance au froid, à venir).', use: { heal: 5, buff: ['chaud', 'Chaleur', 180] } },
  drink_soupe: { name: 'Soupe chaude', cat: 'food', color: '#c8a050', icon: 'bowl', desc: 'Rend 35 de vie.', use: { heal: 35 } },

  // Sanglier Noir (Borin) : boissons de la taverne d'entrée de Corbeval
  drink_blonde: { name: 'Bière blonde', cat: 'food', color: '#e0b840', icon: 'mug', desc: 'Petit soin : +8 de vie. Un peu d’ivresse.', use: { heal: 8, ivresse: 1 } },
  drink_brune_sanglier: { name: 'Bière brune du Sanglier', cat: 'food', color: '#5a2e12', icon: 'mug', desc: 'Soin moyen : +18 de vie. Un peu d’ivresse.', use: { heal: 18, ivresse: 1 }, rarity: 'peu_commun' },
  drink_hydromel_dore: { name: 'Hydromel doré', cat: 'food', color: '#f0c040', icon: 'bottle', desc: 'Endurance +20 % pendant 2 min. Ivresse modérée.', use: { buff: ['endu', 'Endurance', 120], ivresse: 2 }, rarity: 'peu_commun' },
  drink_vin_marais: { name: 'Vin noir des Marais', cat: 'food', color: '#2a0812', icon: 'bottle', desc: 'Résistance au froid pendant 3 min. Ivresse modérée.', use: { buff: ['froid', 'Résistance au froid', 180], ivresse: 2 }, rarity: 'peu_commun' },
  drink_whisky_nain: { name: 'Whisky de nain', cat: 'food', color: '#a8601e', icon: 'bottle', desc: 'Force +15 % pendant 2 min. Ça réveille, et ça soûle.', use: { buff: ['force15', 'Force +15 %', 120], ivresse: 3 }, rarity: 'peu_commun' },
  drink_liqueur_dragon: { name: 'Liqueur de dragon', cat: 'food', color: '#c01a10', icon: 'bottle', desc: 'Souffle de feu pendant 10 s. Brûle la gorge.', use: { buff: ['souffle', 'Souffle de feu', 10], ivresse: 4 }, rarity: 'rare' },
  drink_tueuse: { name: 'La Tueuse', cat: 'food', color: '#5a0a0a', icon: 'bottle', desc: 'Ivresse +6 d’un coup. Personne ne sait ce qu’il y a dedans.', use: { ivresse: 6 }, rarity: 'legendaire' },
  drink_eau: { name: 'Eau fraîche', cat: 'food', color: '#9ad0e0', icon: 'flask', desc: 'Dégrise un peu : ivresse −1.', use: { ivresse: -1 } },
  food_soupe_pain: { name: 'Soupe chaude et pain', cat: 'food', color: '#c8a050', icon: 'bowl', desc: 'Rend 20 de vie. Dégrise : ivresse −2.', use: { heal: 20, ivresse: -2 } },
  drink_cafe_sorcier: { name: 'Café noir de sorcier', cat: 'food', color: '#2a1a10', icon: 'mug', desc: 'Remet l’ivresse à zéro. Amer comme un remords.', use: { ivresseSet: 0 } },

  // Forge de Brakkar : armes et boucliers
  weapon_rusty: { name: 'Épée rouillée', cat: 'weapon', slot: 'melee', color: '#8a8478', icon: 'sword', stats: { dmg: 9, spd: 1.0 , wt: 4.0 }, desc: 'Lourde, mais elle tient.' },
  weapon_long: { name: 'Épée longue', cat: 'weapon', slot: 'melee', color: '#b9c2cc', icon: 'sword', stats: { dmg: 14, spd: 1.0 , wt: 3.2 }, desc: 'Lame équilibrée.', rarity: 'peu_commun' },
  weapon_bastard: { name: 'Épée bâtarde', cat: 'weapon', slot: 'melee', color: '#aab6c4', icon: 'sword', stats: { dmg: 18, spd: 0.85 , wt: 3.8 }, desc: 'Se tient à une main ou à deux. Longue de bras.', rarity: 'rare' },
  weapon_axe: { name: 'Hache de guerre', cat: 'weapon', slot: 'melee', color: '#7a6a58', icon: 'axe', stats: { dmg: 20, spd: 0.65 , wt: 5.5 }, desc: 'Frappe lente, dégâts élevés.', rarity: 'rare' },
  weapon_mace: { name: 'Masse d’armes', cat: 'weapon', slot: 'melee', color: '#6a6e76', icon: 'mace', stats: { dmg: 16, spd: 0.7 , wt: 4.6 }, desc: 'Écrase les armures.', rarity: 'peu_commun' },
  weapon_dagger: { name: 'Dague', cat: 'weapon', slot: 'melee', color: '#a5adb6', icon: 'dagger', stats: { dmg: 6, spd: 1.6 , wt: 1.1 }, desc: 'Rapide, pour les coups discrets.' },
  weapon_spear: { name: 'Lance', cat: 'weapon', slot: 'melee', color: '#9a8a6a', icon: 'spear', stats: { dmg: 12, spd: 0.9 , wt: 2.8 }, desc: 'Garde l’ennemi à distance.', rarity: 'peu_commun' },
  shield_wood: { name: 'Bouclier en bois', cat: 'weapon', slot: 'off', color: '#7a5030', icon: 'shield', stats: { def: 8 , wt: 3.0 }, desc: 'Léger, cerclé de fer.' },
  shield_iron: { name: 'Bouclier en fer', cat: 'weapon', slot: 'off', color: '#6c7682', icon: 'shield', stats: { def: 14 , wt: 6.0 }, desc: 'Lourd, bloque bien les coups.', rarity: 'peu_commun' },
  shield_crest: { name: 'Bouclier à blason', cat: 'weapon', slot: 'off', color: '#8a2a22', icon: 'shield', stats: { def: 18 , wt: 5.2 }, desc: 'Peint aux couleurs d’une maison oubliée.', rarity: 'epique' },
  mat_ingot: { name: 'Lingot de fer', cat: 'material', color: '#6a7078', icon: 'ingot', desc: 'Ingrédient pour améliorer une arme.' },
  mat_stone: { name: 'Pierre de forge', cat: 'material', color: '#8a6a3a', icon: 'stone', desc: 'Indispensable au-delà du niveau +3.' },

  // Étoffe de Vashka : armures
  armor_leather: { name: 'Armure de cuir', cat: 'armor', slot: 'body', color: '#5a3a22', icon: 'armor', stats: { def: 10 }, desc: 'Protection simple et souple.' },
  armor_mail: { name: 'Cotte de mailles', cat: 'armor', slot: 'body', color: '#8e98a2', icon: 'mail', stats: { def: 20 }, desc: 'Solide, mais bruyante.', rarity: 'peu_commun' },
  armor_plate: { name: 'Armure de plaques', cat: 'armor', slot: 'body', color: '#9aa4b0', icon: 'plate', stats: { def: 30 }, desc: 'Lourde : ralentit un peu la course.', rarity: 'rare' },
  armor_cape: { name: 'Cape à capuche', cat: 'armor', slot: 'cape', color: '#3a2c3e', icon: 'cape', desc: 'Pour passer inaperçu sous la pluie.' },
  armor_boots: { name: 'Bottes', cat: 'armor', slot: 'boots', color: '#4a3424', icon: 'boots', stats: { spd: 5 }, desc: 'Pour marcher longtemps sur les pavés mouillés.' },

  // L'Arc de Sylva
  bow_short: { name: 'Arc court', cat: 'bow', slot: 'ranged', color: '#7a5a2a', icon: 'bow', stats: { dmg: 8, spd: 1.4 , wt: 1.2 }, desc: 'Léger, rapide à tendre.', rarity: 'peu_commun' },
  bow_long: { name: 'Arc long', cat: 'bow', slot: 'ranged', color: '#6a4a22', icon: 'bow', stats: { dmg: 15, spd: 0.9 , wt: 1.8 }, desc: 'Puissant, mais il faut de la force pour le tendre.', rarity: 'rare' },
  quiver: { name: 'Carquois', cat: 'bow', slot: 'quiver', color: '#5a3a22', icon: 'quiver', desc: 'Il en faut un pour porter les flèches.' },
  arrow: { name: 'Flèche', cat: 'ammo', color: '#b8a888', icon: 'arrow', desc: 'Flèche simple, en lot.' },
  arrow_fire: { name: 'Flèche de feu', cat: 'ammo', color: '#ff7a2a', icon: 'arrow', desc: 'Pointe enduite de résine. Enflamme la cible.' },
  arrow_poison: { name: 'Flèche empoisonnée', cat: 'ammo', color: '#5a9a2a', icon: 'arrow', desc: 'Empoisonne la cible : perte de vie pendant 10 s.' },

  // La Rune d'Orvel
  rune_fire: { name: 'Rune de feu', cat: 'rune', color: '#ff6a20', icon: 'rune', rune: 'feu', desc: 'Gravée sur une lame, elle la fait brûler.', rarity: 'rare' },
  rune_ice: { name: 'Rune de glace', cat: 'rune', color: '#8fd8ff', icon: 'rune', rune: 'glace', desc: 'Gravée sur une lame : l’ennemi ralentit à chaque coup.', rarity: 'rare' },
  rune_thunder: { name: 'Rune de foudre', cat: 'rune', color: '#ffe066', icon: 'rune', rune: 'foudre', desc: 'Gravée sur une lame : un éclair frappe à chaque cinquième coup.', rarity: 'epique' },

  // Le Repaire de Snik : objets rares
  rare_map: { name: 'Carte au trésor', cat: 'rare', color: '#cdb98e', icon: 'map', desc: 'Une croix marquée dans la forêt. L’utiliser révèle un coffre caché.', use: { reveal: true } },
  rare_key: { name: 'Clé de coffre', cat: 'rare', color: '#8a7a50', icon: 'key', desc: 'Ouvre un coffre fermé à clé. Se consume.' },
  rare_lockpick: { name: 'Crochet de serrure', cat: 'rare', color: '#9aa4ae', icon: 'pick', desc: 'Ouvre un coffre fermé, une fois sur deux. Se consume.' },
  rare_bomb: { name: 'Bombe fumigène', cat: 'rare', color: '#3a3a40', icon: 'bomb', desc: 'À lancer : un nuage épais. Réservée au combat.', throw: true },
  rare_amulet_wolf: { name: 'Amulette du loup', cat: 'rare', slot: 'amulet', color: '#8a8a9a', icon: 'amulet', desc: 'Portée : vitesse +12 %.', rarity: 'peu_commun' },
  rare_amulet_blood: { name: 'Amulette de sang', cat: 'rare', slot: 'amulet', color: '#a02030', icon: 'amulet', desc: 'Portée : récupère 1 point de vie par seconde.', rarity: 'epique' },

  // Trésors à revendre chez Grubnik
  gem_ruby: { name: 'Rubis', cat: 'loot', sell: 60, color: '#c0184a', icon: 'gem', desc: 'Pierre rouge, bien taillée.', rarity: 'epique' },
  gem_sapphire: { name: 'Saphir', cat: 'loot', sell: 80, color: '#2a5ad0', icon: 'gem', desc: 'Bleu profond, presque noir.', rarity: 'rare' },
  gem_emerald: { name: 'Émeraude', cat: 'loot', sell: 100, color: '#20a050', icon: 'gem', desc: 'Verte comme une feuille de lierre.', rarity: 'rare' },
  gem_moon: { name: 'Pierre de lune', cat: 'loot', sell: 45, color: '#7fb8ff', icon: 'gem', desc: 'Une pierre qui luit faiblement.' },
  jewel_silver: { name: 'Bijou d’argent', cat: 'loot', sell: 40, color: '#c8ccd4', icon: 'ring', desc: 'Une bague à moitié fondue.' },
  crown_chip: { name: 'Couronne ébréchée', cat: 'loot', sell: 150, color: '#c9a24a', icon: 'crown', desc: 'Il manque un fleuron. Personne ne demande lequel.', rarity: 'epique' },
  fang_wolf: { name: 'Croc de loup', cat: 'loot', sell: 12, color: '#e8e0c8', icon: 'fang', desc: 'Long et propre.' },
  skin_wolf: { name: 'Peau de loup', cat: 'loot', sell: 18, color: '#6a5a48', icon: 'skin', desc: 'Encore un peu humide.' },
  skin_bear: { name: 'Peau d’ours', cat: 'loot', sell: 35, color: '#4a3a2a', icon: 'skin', desc: 'Lourde, sent la forêt.' },
  bone_rare: { name: 'Os rare', cat: 'loot', sell: 30, color: '#d6ccb4', icon: 'bone', desc: 'Un os trop lisse pour être animal.' },
  seal: { name: 'Sceau brisé', cat: 'loot', sell: 70, color: '#7a5a2e', icon: 'seal', desc: 'Objet ancien, gravé d’une rune effacée.', rarity: 'epique' },
  trophy_ogre: { name: 'Trophée d’ogre', cat: 'loot', sell: 120, color: '#8a7a5a', icon: 'horn', desc: 'Une corne énorme, polie par les mains.', rarity: 'legendaire' },
};

// Tarif d'échange de Grubnik : on lui donne A, il donne B
const label = (o) => Object.entries(o).map(([id, n]) => `${n > 1 ? n + ' × ' : ''}${ITEMS[id].name.toLowerCase()}`).join(' + ');
const deal = (give, get) => ({ give, get, label: `${label(give)} → ${label(get)}` });
export const GRUB_DEALS = [
  deal({ fang_wolf: 3 }, { potion_heal: 1 }),
  deal({ gem_moon: 1 }, { rare_lockpick: 1 }),
  deal({ trophy_ogre: 1 }, { mat_ingot: 3, mat_stone: 1 }),
];

// Boutiques : articles et prix sont dans data/shops.json (un bloc par marchand)
import SHOP_JSON from '../data/shops.json';
export const SHOP_TEXT = SHOP_JSON;
export const RESALE = SHOP_JSON._commun.taux_revente;          // revente à 40 % du prix d'achat
export const SHOPS = Object.fromEntries(Object.entries(SHOP_JSON).filter(([k]) => !k.startsWith('_'))
  .map(([k, v]) => [k, v.articles.map((a) => a.id)]));
// Prix d'achat chez un marchand donné (null si elle n'est pas en vente là-bas)
export function priceOf(shopId, id) {
  const a = SHOP_JSON[shopId]?.articles.find((x) => x.id === id);
  return a ? a.prix : null;
}
// Prix de référence : le plus bas trouvé dans les boutiques (sert à la revente)
export function basePrice(id) {
  for (const [k, v] of Object.entries(SHOP_JSON)) {
    if (k.startsWith('_')) continue;
    const a = v.articles.find((x) => x.id === id);
    if (a) return a.prix;
  }
  return 0;
}
// Rareté d'un objet : couleur de l'auréole dans la boutique
export function rarityOf(id) { return ITEMS[id]?.rarity ?? 'commun'; }

// Marchands nommés. side/k : emplacement sur l'allée ; pos : emplacement libre (la taverne).
// services : shop (achat), sell (revente), upgrade (amélioration), runes (application), talk (parler).
export const MERCHANTS = [
  {
    id: 'morvax', name: 'Morvax', title: 'Alchimiste', race: 'human', side: 'W', k: 1, stall: 'potion', idle: 'brew',
    sign: ['L’Alambic de Morvax', 'Potions & élixirs'], services: ['shop', 'talk'], shop: 'morvax',
    hail: 'Entrez, entrez ! Mon alambic ne mord que les imprudents.',
    talk: [
      'La rouge calme la douleur. La violette fait voir dans le noir. Ne bois jamais la verte après minuit.',
      'Le chaudron bout toujours, même quand je dors. Surtout quand je dors, d’ailleurs.',
      'Mes grimoires tournent leurs pages tout seuls depuis l’hiver. Je ne sais pas qui les lit. Ça ne me regarde pas.',
    ],
    look: { tunic: '#3a2448', robe: true, hat: '#4a2a6a', glasses: true, prop: 'staff', hair: '#e8e8e0', beard: 'long' },
  },
  {
    id: 'brakkar', name: 'Brakkar', title: 'Forgeron', race: 'human', side: 'E', k: 2, stall: 'weapon', idle: 'hammer',
    sign: ['La Forge de Brakkar', 'Armes & améliorations'], services: ['shop', 'upgrade', 'talk'], shop: 'brakkar',
    hail: 'Une lame ? Une hache ? Tout est solide chez moi, même le prix !',
    talk: [
      'J’ai forgé cette enclume avec le fer d’une cloche. Elle chante encore la nuit quand on la frappe.',
      'Ma barbe a pris feu l’hiver dernier. Elle repousse, mais de travers, comme le reste.',
      'Une lame bien trempée se fait dans l’eau froide et dans la colère. Il me faut les deux.',
    ],
    look: { tunic: '#2e2a26', apron: true, beard: 'short', hair: '#2a1a12', scale: 1.08, prop: 'hammer' },
  },
  {
    id: 'odda', name: 'Mère Odda', title: 'Cuisinière', race: 'human', side: 'W', k: 4, stall: 'food', idle: 'stir', classic: true,
    sign: ['Cuisine de Mère Odda', 'Plats & pains'], services: ['shop', 'talk'], shop: 'odda',
    hail: 'Mon petit, tu as une mine de déterré. Viens manger quelque chose de chaud !',
    talk: [
      'Le ragoût mijote depuis l’aube. Le sanglier vient de la lisière, il n’a pas peur des chuchotements, lui.',
      'Mange d’abord, pose tes questions après. Ça ne change rien à la faim.',
      'La viande crue, c’est chez Gorga. Mais va la faire cuire au feu de camp avant de mordre dedans.',
    ],
    look: { tunic: '#6a4a2a', headscarf: '#8a2a2a', apron: true, age: true },
  },
  {
    id: 'snik', name: 'Snik', title: 'Gobelin voleur', race: 'goblin', side: 'E', k: 5, stall: 'weird', idle: 'scratch',
    sign: ['Le Repaire de Snik', 'Objets rares & cartes'], services: ['shop', 'talk'], shop: 'snik',
    hail: 'Psst... tu cherches quelque chose de pas très légal ? Non ? Tant mieux.',
    talk: [
      'Ces cartes ? Je ne les ai pas volées. Je les ai... empruntées.',
      'Les bandits de la Plaine m’ont pris ma meilleure marchandise. Alors je regarde où ils vont.',
      'Une clé, c’est une porte qui attend. Je ne vends pas les portes, je vends les clés.',
    ],
    look: { tunic: '#2a2a30', hood: true, hoodColor: '#18181c' },
  },
  {
    id: 'vashka', name: 'Vashka', title: 'Marchande d’armures', race: 'human', side: 'W', k: 7, stall: 'armor', idle: 'wipe',
    sign: ['L’Étoffe de Vashka', 'Armures & capes'], services: ['shop', 'talk'], shop: 'vashka',
    hail: 'Vous avez les épaules d’un guerrier. Des armures pour ça !',
    talk: [
      'Le cuir se répare, la maille se répare, mais un homme mal protégé ne se répare pas. Choisissez bien.',
      'La plaque ? Lourde, oui. Mais la lame du bandit n’est pas plus légère.',
      'Les capes, c’est pour la pluie et pour les mensonges. Les deux me vont très bien.',
    ],
    look: { tunic: '#2e3a48', headscarf: '#243044' },
  },
  {
    id: 'grubnik', name: 'Grubnik', title: 'Changeur d’or', race: 'goblin', side: 'E', k: 8, stall: 'gold', idle: 'count',
    sign: ['Le Coffre de Grubnik', 'Échange & or'], services: ['sell', 'talk'], shop: null,
    hail: 'Vous avez des pierres ? Des trophées ? Je change tout en or, bien sûr. Enfin... presque.',
    talk: [
      'Pour une gemme, je vous donne sa valeur en or. Pour un mensonge, je vous donne une leçon.',
      'Je mords les pièces. Ce n’est pas une manie, c’est une méthode.',
      'Le rubis, c’est joli. Le saphir, c’est honnête. L’émeraude, je ne la paie jamais assez cher : on me la vole.',
    ],
    look: { tunic: '#5a4a28', tophat: true, teeth: true, glasses: true, vest: true },
  },
  {
    id: 'gorga', name: 'Gorga', title: 'Boucher', race: 'goblin', side: 'E', k: 7, stall: 'meat', idle: 'chop',
    sign: ['La Boucherie de Gorga', 'Viandes & grillades'], services: ['shop', 'talk'], shop: 'gorga',
    hail: 'Hé ! De la viande fraîche, goûte-moi ça ! Pas la tienne, rassure-toi.',
    talk: [
      'La cuisse de bête géante ? Elle vient d’un ours qui n’a pas voulu partager.',
      'Pas de viande crue en sortant d’ici : va au feu de camp, ou ça te retournera le ventre.',
      'Le sanglier vient de la lisière, le cerf de la Forêt Sombre. Je ne demande jamais le nom des bêtes que je découpe.',
    ],
    look: { tunic: '#4a2a22', apron: true, scale: 1.15, prop: 'cleaver', beard: 'short', hair: '#3a2a1a' },
  },
  {
    id: 'sylva', name: 'Sylva', title: 'Rôdeuse elfe', race: 'elf', side: 'E', k: 0, stall: 'bow', idle: 'string',
    sign: ['L’Arc de Sylva', 'Arcs & flèches'], services: ['shop', 'talk'], shop: 'sylva',
    hail: 'Pas un pas de plus. Non… attendez. Vous avez l’air de savoir tenir un arc.',
    talk: [
      'Une flèche bien tirée ne tremble pas. Le reste, c’est du bavardage.',
      'Le Rôdeur a perdu son arc chez l’Ogre des Marais. S’il revient, dites-lui que je ne l’attends plus.',
      'Les flèches de feu sont belles. Elles font fuir les bêtes. Et les voleurs.',
    ],
    look: { tunic: '#2a3a2a', cape: '#2a3a24', hood: true, hoodColor: '#2a3a24', hair: '#7a8a4a', prop: 'bow', quiver: true, elf: true },
  },
  {
    id: 'orvel', name: 'Orvel', title: 'Vieux mage aveugle', race: 'human', side: 'W', k: 9, stall: 'rune', idle: 'rune',
    sign: ['La Rune d’Orvel', 'Runes & enchantements'], services: ['shop', 'runes', 'talk'], shop: 'orvel',
    hail: 'Je ne vous vois pas, mais je vous entends marcher de travers. Approchez.',
    talk: [
      'Je ne vois plus depuis longtemps. Mais les runes, elles, me voient.',
      'Une rune ne se donne pas. Elle se réveille. Et elle se réveille toujours dans le sang, un peu.',
      'Le Cœur d’Éternombre a des runes qui brillent encore, là-bas, au nord. Vous les verrez, si vous marchez assez.',
    ],
    look: { tunic: '#3a3046', robe: true, age: true, hat: '#2a2238', blind: true, prop: 'staff', hair: '#c8c8c0' },
  },
  {
    id: 'hobb', name: 'Hobb', title: 'Tavernier', race: 'goblin', pos: { x: 18.4, z: -25, ry: -Math.PI / 2 }, idle: 'pour',
    sign: ['Le Gobelin Ivre', 'Bière, hydromel & soupe'], services: ['shop', 'talk'], shop: 'hobb',
    hail: 'Entre, entre ! Premier verre offert. Enfin, premier verre... pas offert.',
    talk: [
      'Le tonneau d’hydromel rare, je l’ai perdu dans la Cité en Ruines. Si vous le retrouvez, je le paie double.',
      'La soupe est chaude, la bière est brune, et le vin est noir. Ne mélangez pas.',
      'Ici on ne se bat pas. Dehors, c’est une autre affaire.',
    ],
    look: { tunic: '#5a3a22', apron: true, belly: true, beard: 'short', hair: '#5a4a3a' },
  },
  {
    id: 'borin', name: 'Borin', title: 'Tenancier du Sanglier Noir', race: 'human', pos: { x: 9.6, z: 54.45, ry: 0 }, idle: 'pour',
    sign: ['Le Sanglier Noir', 'Bière, hydromel & soupe'], services: ['shop', 'talk'], shop: 'borin',
    hail: 'Entrez, entrez ! Le feu est chaud, la bière aussi.',
    talk: [
      'La Tueuse ? Un verre et vous oubliez votre nom. Deux, et vous oubliez celui de votre mère.',
      'Le sorcier de la Forêt Sombre a payé sa tournée en pièces de cuivre. On ne sait pas d’où elles sortent.',
      'Le dragon de la Crête a vidé ma réserve de liqueur. Il a promis de payer. Il n’a jamais payé.',
      'Le vampire du lac ne boit que le rouge. Il est venu une fois, il a demandé du vin noir. Je ne l’ai pas revu.',
      'Au bras de fer, personne n’a encore gagné contre le forgeron. Moi non plus, je ne parie plus.',
    ],
    look: { tunic: '#3a2a1a', apron: true, belly: true, beard: 'short', moustache: true, hair: '#4a3a2a', scale: 1.1 },
  },
];

// Vendeurs anonymes : leurs étals sont décoratifs (pas de boutique), mais tout est posé dessus.
export const FILLER_STALLS = [
  { side: 'W', k: 0, stall: 'food', race: 'human' }, { side: 'W', k: 2, stall: 'potion', race: 'goblin' },
  { side: 'W', k: 3, stall: 'cloth', race: 'human' }, { side: 'W', k: 5, stall: 'potion', race: 'human' },
  { side: 'W', k: 6, stall: 'food', race: 'goblin' }, { side: 'W', k: 8, stall: 'cloth', race: 'goblin' },
  { side: 'E', k: 1, stall: 'food', race: 'goblin' }, { side: 'E', k: 3, stall: 'weapon', race: 'human' },
  { side: 'E', k: 4, stall: 'potion', race: 'goblin' }, { side: 'E', k: 6, stall: 'cloth', race: 'goblin' },
  { side: 'E', k: 9, stall: 'weapon', race: 'goblin' },
];

// Enseigne par défaut des étals anonymes
export const STALL_SIGNS = {
  potion: ['Herbes & fioles', 'Remèdes de rebouteux'],
  food: ['Cuisine du coin', 'Pain et soupe'],
  weapon: ['Ferraille', 'Outils et clous'],
  cloth: ['Tissus & toiles', 'Cordes et étoffes'],
};

// Coffres du marché (ouverts à la touche E). locked : clé ou crochet nécessaires.
// Positions : dans les intervalles entre étals (hors allée), là où sont les tonneaux
export const CHESTS = [
  { id: 'c_entree', x: 8.4, z: 35.6, ry: -Math.PI / 2, locked: false, gold: 25, items: { gem_ruby: 1, skin_wolf: 1 } },
  { id: 'c_centre', x: -8.4, z: -5.0, ry: Math.PI / 2, locked: false, gold: 0, items: { mat_ingot: 3, mat_stone: 1, potion_heal: 1 } },
  { id: 'c_nord', x: 8.4, z: 6.6, ry: -Math.PI / 2, locked: true, gold: 15, items: { fang_wolf: 2, gem_sapphire: 1 } },
  { id: 'c_fond', x: -8.4, z: -10.8, ry: Math.PI / 2, locked: false, gold: 0, items: { bone_rare: 1, seal: 1, mat_ingot: 2 } },
];
// Coffre caché dans la forêt : il apparaît sur la carte au trésor
export const HIDDEN_CHEST = { id: 'c_foret', x: -20, z: -36, ry: 0.8, hidden: true, locked: true, gold: 150, items: { gem_emerald: 1, rune_thunder: 1, potion_chance: 1 } };

// Groupes et habitués des recoins, avec leurs rumeurs.
export const RUMOURS = [
  'On dit qu’un sorcier vit dans la Forêt Sombre, au milieu des arbres, et qu’il attend quelqu’un.',
  'Le vampire du Lac Maudit a une tour sur l’île. On ne la voit jamais la nuit, mais elle est toujours allumée.',
  'Un dragon dort dans la Crête Infernale. Il paraît qu’il garde une clé, pas un trésor.',
  'Les bandits de la Plaine des Déchus ont pris la route de l’est. Ils reviendront avec des armes neuves.',
  'Entendez-vous ce murmure dans les arbres ? Ce n’est pas le vent. Ce sont les voix des anciens.',
];

export const GROUP_DIALOGUE = {
  dice: 'Ils jouent aux dés sans rien miser de visible. Un joueur vous fait signe de poser vos questions.',
  whisper: 'Les deux silhouettes se taisent quand vous approchez, puis chuchotent une phrase à voix basse.',
  stump: 'Un vieil homme sur sa souche vous regarde longuement. « Le Cœur d’Éternombre n’est pas perdu. Il est en morceaux. »',
};

// La taverne : bavardages des tables, blagues et rumeurs (bulles qui s'ouvrent au passage)
export const TAVERN_TALK = [
  'Le sorcier a envoyé un corbeau à la Forêt Sombre. Le corbeau est revenu avec une lettre. La lettre était vide.',
  'Tu as vu le dragon ? Non ? Moi non plus. Mais mon oncle, lui, il sent encore la fumée.',
  'Le vampire du lac a une tour sur une île. Il paraît qu’il invite les voyageurs. Pour le dîner.',
  'Pourquoi le gobelin ne boit jamais ? Parce qu’il sait compter les pièces. Ah ah !',
  'Trois tours de cartes, deux verres, un coup de poing. Voilà une bonne soirée.',
  'Le forgeron dit qu’il a vu une lame qui chantait dans la nuit. Moi je dis qu’il était ivre.',
  'Hé, toi ! Tu veux un conseil ? Ne parie jamais contre le bras de fer.',
  'Les bandits de la Plaine ont volé le convoi de Snik. Snik le sait, il l’a vendu deux fois.',
  'Le barde joue le même air depuis trois ans. Et la même fausse note, au même endroit.',
  'Dans le Marché, on dit qu’un coffre est caché dans la forêt. Une carte, et on le trouve.',
];
// Quête secrète de la silhouette encapuchonnée : trois crocs de loup contre une amulette de sang
export const QUEST_FANGS = { id: 'fangs', need: { fang_wolf: 3 }, reward: { rare_amulet_blood: 1 } };


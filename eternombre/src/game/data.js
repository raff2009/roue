// Données du jeu : objets, boutiques, marchands, coffres et rumeurs (texte en français).
// Champs d'un objet :
//   price  : prix d'achat chez le marchand        sell : prix de revente chez Grubnik
//   slot   : emplacement d'équipement              stats : dégâts (dmg), vitesse (spd), défense (def)
//   use    : effet à l'usage (pct, heal, buff/buffs, reveal, raw, mystery)
//   throw  : à lancer, réservé au combat           rune : type de rune appliquée à une lame

export const ITEMS = {
  // Potions (Morvax)
  potion_heal: { name: 'Potion de soin', cat: 'potion', price: 20, color: '#c8282f', icon: 'flask', desc: 'Rend 50 % de vie.', use: { pct: 50 } },
  potion_heal_big: { name: 'Grande potion de soin', cat: 'potion', price: 55, color: '#6e0c14', icon: 'flask', desc: 'Rend 100 % de vie.', use: { pct: 100 } },
  potion_force: { name: 'Potion de force', cat: 'potion', price: 40, color: '#e0802a', icon: 'flask', desc: 'Dégâts ×1,5 pendant 60 s. Aura orange.', use: { buff: ['force', 'Force', 60] } },
  potion_invis: { name: "Potion d'invisibilité", cat: 'potion', price: 60, color: '#a9c8ec', icon: 'flask', desc: 'Semi-transparent pendant 30 s. Les PNJ ne vous voient plus.', use: { buff: ['invis', 'Invisible', 30] } },
  potion_speed: { name: 'Potion de vitesse', cat: 'potion', price: 35, color: '#48d070', icon: 'flask', desc: 'Course plus rapide pendant 45 s, avec une traînée.', use: { buff: ['speed', 'Vitesse', 45] } },
  potion_night: { name: 'Potion de vision nocturne', cat: 'potion', price: 30, color: '#9a5ae0', icon: 'flask', desc: 'Voir dans le noir pendant 2 min.', use: { buff: ['night', 'Vision nocturne', 120] } },
  potion_stone: { name: 'Potion de peau de pierre', cat: 'potion', price: 55, color: '#8c8f94', icon: 'flask', desc: 'Dégâts reçus −40 % pendant 45 s. La peau prend une teinte de pierre.', use: { buff: ['stone', 'Peau de pierre', 45] } },
  potion_chance: { name: 'Potion de chance', cat: 'potion', price: 70, color: '#e8c040', icon: 'flask', desc: 'Pendant 5 min, les coffres donnent 50 % d’or en plus.', use: { buff: ['chance', 'Chance', 300] } },
  potion_weak: { name: 'Potion de faiblesse', cat: 'potion', price: 45, color: '#2c4a22', icon: 'flask', desc: 'À lancer sur un ennemi : ses dégâts sont réduits de moitié pendant 30 s.', throw: true },
  potion_fire: { name: 'Potion de feu', cat: 'potion', price: 50, color: '#ff3a1a', icon: 'flask', desc: 'À lancer : elle explose en flammes au contact.', throw: true },
  potion_mystery: { name: 'Fiole mystère', cat: 'potion', price: 12, color: '#1a1a1e', icon: 'flask', desc: 'Effet au hasard, bon ou mauvais. Personne ne sait lequel avant de boire.', use: { mystery: true } },

  // Cuisine de Mère Odda
  food_pain: { name: 'Pain noir et fromage', cat: 'food', price: 5, color: '#b07a3e', icon: 'bread', desc: 'Petit soin : +10 de vie.', use: { heal: 10 } },
  food_ragout: { name: 'Ragoût de sanglier', cat: 'food', price: 15, color: '#8a3a2a', icon: 'bowl', desc: 'Rend 25 de vie. Vie max +10 pendant 5 min.', use: { heal: 25, buff: ['ragout', 'Ragoût', 300] } },
  food_champi: { name: 'Brochette de champignons', cat: 'food', price: 10, color: '#3af0c8', icon: 'skewer', desc: 'Vision nocturne légère pendant 60 s.', use: { buff: ['night', 'Vision légère', 60] } },

  // Boucherie de Gorga
  meat_brochette: { name: 'Petite brochette', cat: 'food', price: 6, color: '#8a3a2a', icon: 'skewer', desc: 'Petit soin : +15 de vie.', use: { heal: 15 } },
  meat_saucisse: { name: 'Saucisses grillées', cat: 'food', price: 12, color: '#9a4a30', icon: 'sausage', desc: 'Soin moyen : +30 de vie.', use: { heal: 30 } },
  meat_cote: { name: 'Côtes de sanglier', cat: 'food', price: 22, color: '#8a3a2a', icon: 'rib', desc: 'Rend 30 de vie. Endurance +20 % pendant 3 min.', use: { heal: 30, buff: ['endu', 'Endurance', 180] } },
  meat_jambon: { name: 'Gros jambon rôti', cat: 'food', price: 35, color: '#b8643a', icon: 'ham', desc: 'Rend 20 de vie. Vie max +20 pendant 5 min.', use: { heal: 20, buff: ['jambon', 'Gros jambon', 300] } },
  meat_cuisse: { name: 'Cuisse de bête géante', cat: 'food', price: 60, color: '#a04a2a', icon: 'leg', desc: 'Gros soin : +60 de vie. Force +20 % pendant 5 min.', use: { heal: 60, buff: ['force20', 'Force +20 %', 300] } },
  meat_crue: { name: 'Viande crue', cat: 'food', price: 3, color: '#6a1e1e', icon: 'meat', desc: 'Mangée crue, loin du feu, elle rend malade. Cuite au feu de camp : +20 de vie.', use: { raw: true } },

  // Taverne du Gobelin Ivre (Hobb)
  food_hydromel: { name: 'Hydromel', cat: 'food', price: 8, color: '#e0b84a', icon: 'mug', desc: 'Endurance +20 % pendant 2 min, vision un peu floue.', use: { buffs: [['endu', 'Endurance', 120], ['flou', 'Vision floue', 120]] } },
  drink_biere: { name: 'Bière brune', cat: 'food', price: 4, color: '#6a3a14', icon: 'mug', desc: 'Petit soin : +12 de vie.', use: { heal: 12 } },
  drink_vin: { name: 'Vin noir', cat: 'food', price: 14, color: '#3a0a16', icon: 'bottle', desc: 'Chaleur dans les veines pendant 3 min (résistance au froid, à venir).', use: { heal: 5, buff: ['chaud', 'Chaleur', 180] } },
  drink_soupe: { name: 'Soupe chaude', cat: 'food', price: 10, color: '#c8a050', icon: 'bowl', desc: 'Rend 35 de vie.', use: { heal: 35 } },

  // Forge de Brakkar : armes et boucliers
  weapon_rusty: { name: 'Épée rouillée', cat: 'weapon', price: 30, slot: 'melee', color: '#8a8478', icon: 'sword', stats: { dmg: 9, spd: 1.0 }, desc: 'Lourde, mais elle tient.' },
  weapon_long: { name: 'Épée longue', cat: 'weapon', price: 80, slot: 'melee', color: '#b9c2cc', icon: 'sword', stats: { dmg: 14, spd: 1.0 }, desc: 'Lame équilibrée.' },
  weapon_bastard: { name: 'Épée bâtarde', cat: 'weapon', price: 120, slot: 'melee', color: '#aab6c4', icon: 'sword', stats: { dmg: 18, spd: 0.85 }, desc: 'Se tient à une main ou à deux. Longue de bras.' },
  weapon_axe: { name: 'Hache de guerre', cat: 'weapon', price: 90, slot: 'melee', color: '#7a6a58', icon: 'axe', stats: { dmg: 20, spd: 0.65 }, desc: 'Frappe lente, dégâts élevés.' },
  weapon_mace: { name: 'Masse d’armes', cat: 'weapon', price: 70, slot: 'melee', color: '#6a6e76', icon: 'mace', stats: { dmg: 16, spd: 0.7 }, desc: 'Écrase les armures.' },
  weapon_dagger: { name: 'Dague', cat: 'weapon', price: 40, slot: 'melee', color: '#a5adb6', icon: 'dagger', stats: { dmg: 6, spd: 1.6 }, desc: 'Rapide, pour les coups discrets.' },
  weapon_spear: { name: 'Lance', cat: 'weapon', price: 60, slot: 'melee', color: '#9a8a6a', icon: 'spear', stats: { dmg: 12, spd: 0.9 }, desc: 'Garde l’ennemi à distance.' },
  shield_wood: { name: 'Bouclier en bois', cat: 'weapon', price: 25, slot: 'off', color: '#7a5030', icon: 'shield', stats: { def: 8 }, desc: 'Léger, cerclé de fer.' },
  shield_iron: { name: 'Bouclier en fer', cat: 'weapon', price: 60, slot: 'off', color: '#6c7682', icon: 'shield', stats: { def: 14 }, desc: 'Lourd, bloque bien les coups.' },
  shield_crest: { name: 'Bouclier à blason', cat: 'weapon', price: 110, slot: 'off', color: '#8a2a22', icon: 'shield', stats: { def: 18 }, desc: 'Peint aux couleurs d’une maison oubliée.' },
  mat_ingot: { name: 'Lingot de fer', cat: 'material', price: 15, color: '#6a7078', icon: 'ingot', desc: 'Ingrédient pour améliorer une arme.' },
  mat_stone: { name: 'Pierre de forge', cat: 'material', price: 30, color: '#8a6a3a', icon: 'stone', desc: 'Indispensable au-delà du niveau +3.' },

  // Étoffe de Vashka : armures
  armor_leather: { name: 'Armure de cuir', cat: 'armor', price: 50, slot: 'body', color: '#5a3a22', icon: 'armor', stats: { def: 10 }, desc: 'Protection simple et souple.' },
  armor_mail: { name: 'Cotte de mailles', cat: 'armor', price: 120, slot: 'body', color: '#8e98a2', icon: 'mail', stats: { def: 20 }, desc: 'Solide, mais bruyante.' },
  armor_plate: { name: 'Armure de plaques', cat: 'armor', price: 240, slot: 'body', color: '#9aa4b0', icon: 'plate', stats: { def: 30 }, desc: 'Lourde : ralentit un peu la course.' },
  armor_cape: { name: 'Cape à capuche', cat: 'armor', price: 30, slot: 'cape', color: '#3a2c3e', icon: 'cape', desc: 'Pour passer inaperçu sous la pluie.' },
  armor_boots: { name: 'Bottes', cat: 'armor', price: 20, slot: 'boots', color: '#4a3424', icon: 'boots', stats: { spd: 5 }, desc: 'Pour marcher longtemps sur les pavés mouillés.' },

  // L'Arc de Sylva
  bow_short: { name: 'Arc court', cat: 'bow', price: 45, slot: 'ranged', color: '#7a5a2a', icon: 'bow', stats: { dmg: 8, spd: 1.4 }, desc: 'Léger, rapide à tendre.' },
  bow_long: { name: 'Arc long', cat: 'bow', price: 110, slot: 'ranged', color: '#6a4a22', icon: 'bow', stats: { dmg: 15, spd: 0.9 }, desc: 'Puissant, mais il faut de la force pour le tendre.' },
  quiver: { name: 'Carquois', cat: 'bow', price: 15, slot: 'quiver', color: '#5a3a22', icon: 'quiver', desc: 'Il en faut un pour porter les flèches.' },
  arrow: { name: 'Flèche', cat: 'ammo', price: 2, color: '#b8a888', icon: 'arrow', desc: 'Flèche simple, en lot.' },
  arrow_fire: { name: 'Flèche de feu', cat: 'ammo', price: 6, color: '#ff7a2a', icon: 'arrow', desc: 'Pointe enduite de résine. Enflamme la cible.' },
  arrow_poison: { name: 'Flèche empoisonnée', cat: 'ammo', price: 8, color: '#5a9a2a', icon: 'arrow', desc: 'Empoisonne la cible : perte de vie pendant 10 s.' },

  // La Rune d'Orvel
  rune_fire: { name: 'Rune de feu', cat: 'rune', price: 80, color: '#ff6a20', icon: 'rune', rune: 'feu', desc: 'Gravée sur une lame, elle la fait brûler.' },
  rune_ice: { name: 'Rune de glace', cat: 'rune', price: 80, color: '#8fd8ff', icon: 'rune', rune: 'glace', desc: 'Gravée sur une lame : l’ennemi ralentit à chaque coup.' },
  rune_thunder: { name: 'Rune de foudre', cat: 'rune', price: 100, color: '#ffe066', icon: 'rune', rune: 'foudre', desc: 'Gravée sur une lame : un éclair frappe à chaque cinquième coup.' },

  // Le Repaire de Snik : objets rares
  rare_map: { name: 'Carte au trésor', cat: 'rare', price: 35, color: '#cdb98e', icon: 'map', desc: 'Une croix marquée dans la forêt. L’utiliser révèle un coffre caché.', use: { reveal: true } },
  rare_key: { name: 'Clé de coffre', cat: 'rare', price: 15, color: '#8a7a50', icon: 'key', desc: 'Ouvre un coffre fermé à clé. Se consume.' },
  rare_lockpick: { name: 'Crochet de serrure', cat: 'rare', price: 20, color: '#9aa4ae', icon: 'pick', desc: 'Ouvre un coffre fermé, une fois sur deux. Se consume.' },
  rare_bomb: { name: 'Bombe fumigène', cat: 'rare', price: 25, color: '#3a3a40', icon: 'bomb', desc: 'À lancer : un nuage épais. Réservée au combat.', throw: true },
  rare_amulet_wolf: { name: 'Amulette du loup', cat: 'rare', price: 45, slot: 'amulet', color: '#8a8a9a', icon: 'amulet', desc: 'Portée : vitesse +12 %.' },
  rare_amulet_blood: { name: 'Amulette de sang', cat: 'rare', price: 60, slot: 'amulet', color: '#a02030', icon: 'amulet', desc: 'Portée : récupère 1 point de vie par seconde.' },

  // Trésors à revendre chez Grubnik
  gem_ruby: { name: 'Rubis', cat: 'loot', sell: 60, color: '#c0184a', icon: 'gem', desc: 'Pierre rouge, bien taillée.' },
  gem_sapphire: { name: 'Saphir', cat: 'loot', sell: 80, color: '#2a5ad0', icon: 'gem', desc: 'Bleu profond, presque noir.' },
  gem_emerald: { name: 'Émeraude', cat: 'loot', sell: 100, color: '#20a050', icon: 'gem', desc: 'Verte comme une feuille de lierre.' },
  gem_moon: { name: 'Pierre de lune', cat: 'loot', sell: 45, color: '#7fb8ff', icon: 'gem', desc: 'Une pierre qui luit faiblement.' },
  jewel_silver: { name: 'Bijou d’argent', cat: 'loot', sell: 40, color: '#c8ccd4', icon: 'ring', desc: 'Une bague à moitié fondue.' },
  crown_chip: { name: 'Couronne ébréchée', cat: 'loot', sell: 150, color: '#c9a24a', icon: 'crown', desc: 'Il manque un fleuron. Personne ne demande lequel.' },
  fang_wolf: { name: 'Croc de loup', cat: 'loot', sell: 12, color: '#e8e0c8', icon: 'fang', desc: 'Long et propre.' },
  skin_wolf: { name: 'Peau de loup', cat: 'loot', sell: 18, color: '#6a5a48', icon: 'skin', desc: 'Encore un peu humide.' },
  skin_bear: { name: 'Peau d’ours', cat: 'loot', sell: 35, color: '#4a3a2a', icon: 'skin', desc: 'Lourde, sent la forêt.' },
  bone_rare: { name: 'Os rare', cat: 'loot', sell: 30, color: '#d6ccb4', icon: 'bone', desc: 'Un os trop lisse pour être animal.' },
  seal: { name: 'Sceau brisé', cat: 'loot', sell: 70, color: '#7a5a2e', icon: 'seal', desc: 'Objet ancien, gravé d’une rune effacée.' },
  trophy_ogre: { name: 'Trophée d’ogre', cat: 'loot', sell: 120, color: '#8a7a5a', icon: 'horn', desc: 'Une corne énorme, polie par les mains.' },
};

// Tarif d'échange de Grubnik : on lui donne A, il donne B
const label = (o) => Object.entries(o).map(([id, n]) => `${n > 1 ? n + ' × ' : ''}${ITEMS[id].name.toLowerCase()}`).join(' + ');
const deal = (give, get) => ({ give, get, label: `${label(give)} → ${label(get)}` });
export const GRUB_DEALS = [
  deal({ fang_wolf: 3 }, { potion_heal: 1 }),
  deal({ gem_moon: 1 }, { rare_lockpick: 1 }),
  deal({ trophy_ogre: 1 }, { mat_ingot: 3, mat_stone: 1 }),
];

// Boutiques : liste des objets proposés à l'achat
export const SHOPS = {
  morvax: ['potion_heal', 'potion_heal_big', 'potion_force', 'potion_invis', 'potion_speed', 'potion_night', 'potion_stone', 'potion_chance', 'potion_weak', 'potion_fire', 'potion_mystery'],
  odda: ['food_pain', 'food_ragout', 'food_champi'],
  gorga: ['meat_brochette', 'meat_saucisse', 'meat_cote', 'meat_jambon', 'meat_cuisse', 'meat_crue'],
  hobb: ['food_hydromel', 'drink_biere', 'drink_vin', 'drink_soupe'],
  brakkar: ['weapon_rusty', 'weapon_long', 'weapon_bastard', 'weapon_axe', 'weapon_mace', 'weapon_dagger', 'weapon_spear', 'shield_wood', 'shield_iron', 'shield_crest', 'mat_ingot', 'mat_stone'],
  vashka: ['armor_leather', 'armor_mail', 'armor_plate', 'armor_cape', 'armor_boots'],
  snik: ['rare_map', 'rare_key', 'rare_lockpick', 'rare_bomb', 'rare_amulet_wolf', 'rare_amulet_blood'],
  sylva: ['bow_short', 'bow_long', 'quiver', 'arrow', 'arrow_fire', 'arrow_poison'],
  orvel: ['rune_fire', 'rune_ice', 'rune_thunder'],
};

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
    id: 'odda', name: 'Mère Odda', title: 'Cuisinière', race: 'human', side: 'W', k: 4, stall: 'food', idle: 'stir',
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

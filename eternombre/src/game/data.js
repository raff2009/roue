// Données du jeu : objets, boutiques, marchands et dialogues (texte en français).

export const ITEMS = {
  potion_heal: { name: 'Potion de soin', price: 20, cat: 'potion', color: '#c8282f', desc: 'Rend 50 % de vie.' },
  potion_force: { name: 'Potion de force', price: 40, cat: 'potion', color: '#e0802a', desc: 'Dégâts ×1,5 pendant 60 s. Aura orange.' },
  potion_invis: { name: "Potion d'invisibilité", price: 60, cat: 'potion', color: '#a9c8ec', desc: 'Semi-transparent pendant 30 s. Les PNJ ne vous voient plus.' },
  potion_speed: { name: 'Potion de vitesse', price: 35, cat: 'potion', color: '#48d070', desc: 'Course plus rapide pendant 45 s, avec une traînée.' },
  potion_night: { name: 'Potion de vision nocturne', price: 30, cat: 'potion', color: '#9a5ae0', desc: 'Voir dans le noir pendant 2 min.' },

  food_ragout: { name: 'Ragoût de sanglier', price: 15, cat: 'food', color: '#8a3a2a', desc: 'Vie max +10 pendant 5 min.' },
  food_pain: { name: 'Pain noir et fromage', price: 5, cat: 'food', color: '#b07a3e', desc: 'Petit soin : +10 de vie.' },
  food_champi: { name: 'Brochette de champignons', price: 10, cat: 'food', color: '#3af0c8', desc: 'Vision nocturne légère pendant 60 s.' },
  food_hydromel: { name: 'Hydromel', price: 8, cat: 'food', color: '#e0b84a', desc: 'Endurance +20 % pendant 2 min, vision un peu floue.' },

  weapon_rusty: { name: 'Épée rouillée', price: 30, cat: 'weapon', color: '#8a8478', desc: 'Lourde, mais elle tient.' },
  weapon_long: { name: 'Épée longue', price: 80, cat: 'weapon', color: '#b9c2cc', desc: 'Lame équilibrée. Utilisable au combat (étape 5).' },
  weapon_axe: { name: 'Hache', price: 90, cat: 'weapon', color: '#7a6a58', desc: 'Frappe lente, dégâts élevés.' },
  weapon_dagger: { name: 'Dague', price: 40, cat: 'weapon', color: '#a5adb6', desc: 'Rapide, pour les coups discrets.' },
  shield_wood: { name: 'Bouclier en bois', price: 25, cat: 'weapon', color: '#7a5030', desc: 'Léger, cerclé de fer.' },
  shield_iron: { name: 'Bouclier en fer', price: 60, cat: 'weapon', color: '#6c7682', desc: 'Lourd, bloque bien les coups.' },

  armor_leather: { name: 'Armure de cuir', price: 50, cat: 'armor', color: '#5a3a22', desc: 'Protection simple et souple.' },
  armor_mail: { name: 'Cotte de mailles', price: 120, cat: 'armor', color: '#8e98a2', desc: 'Solide, mais bruyante.' },
  armor_cape: { name: 'Cape à capuche', price: 30, cat: 'armor', color: '#3a2c3e', desc: 'Pour passer inaperçu sous la pluie.' },
  armor_boots: { name: 'Bottes', price: 20, cat: 'armor', color: '#4a3424', desc: 'Pour marcher longtemps sur les pavés mouillés.' },

  misc_key: { name: 'Clé rouillée', price: 10, cat: 'misc', color: '#8a7a50', desc: 'Elle ouvre peut-être une porte quelque part.' },
  misc_map: { name: 'Carte froissée', price: 15, cat: 'misc', color: '#cdb98e', desc: 'Un chemin marqué d\'une croix. Le reste est effacé.' },
  misc_gem: { name: 'Pierre de lune', price: 60, cat: 'misc', color: '#7fb8ff', desc: 'Une pierre qui luit faiblement.' },
};

export const SHOPS = {
  grizzle: ['potion_heal', 'potion_force', 'potion_invis', 'potion_speed', 'potion_night'],
  krok: ['weapon_rusty', 'weapon_long', 'weapon_axe', 'weapon_dagger', 'shield_wood', 'shield_iron'],
  odda: ['food_ragout', 'food_pain', 'food_champi', 'food_hydromel'],
  snik: ['misc_key', 'misc_map', 'misc_gem'],
  vashka: ['armor_leather', 'armor_mail', 'armor_cape', 'armor_boots'],
  bolg: ['misc_gem'],
};

// Marchands nommés : place (côté, rang d'étal), apparence et textes.
export const MERCHANTS = [
  {
    id: 'grizzle', name: 'Grizzle', title: 'Alchimiste gobelin', race: 'goblin', side: 'W', k: 1, stall: 'potion',
    hail: "Hé toi, l'étranger ! Approche !",
    talk: 'Mes fioles ne sont pas toutes sages. La rouge calme la douleur, la violette fait voir dans le noir. Ne bois pas la verte après minuit.',
    shop: 'grizzle', look: { tunic: '#4a2e5a', hood: true, hoodColor: '#2a1c33' },
  },
  {
    id: 'krok', name: 'Krok', title: 'Forgeron gobelin', race: 'goblin', side: 'E', k: 2, stall: 'weapon',
    hail: 'Une lame, une hache ? Tout est solide chez moi, même le prix !',
    talk: "J'ai forgé cette enclume avec le fer d'une cloche. Elle chante encore quand on la frappe la nuit.",
    shop: 'krok', look: { tunic: '#3a3a36', apron: true },
  },
  {
    id: 'odda', name: 'Mère Odda', title: 'Cuisinière', race: 'human', side: 'W', k: 4, stall: 'food',
    hail: 'Mon petit, tu as une mine de déterré. Viens manger quelque chose de chaud !',
    talk: "Le ragoût mijote depuis l'aube. Le sanglier vient de la lisière, il n'a pas peur des chuchotements, lui.",
    shop: 'odda', look: { tunic: '#6a4a2a', headscarf: '#8a2a2a', apron: true, age: true },
  },
  {
    id: 'snik', name: 'Snik', title: 'Gobelin voleur', race: 'goblin', side: 'E', k: 5, stall: 'weird',
    hail: 'Psst... tu cherches quelque chose de pas très légal ? Non ? Tant mieux.',
    talk: "Ces cartes ? Je ne les ai pas volées. Je les ai... empruntées. Les bandits de la Plaine m'ont pris ma meilleure marchandise, alors je regarde où ils vont.",
    shop: 'snik', look: { tunic: '#2a2a30', hood: true, hoodColor: '#18181c' },
  },
  {
    id: 'vashka', name: 'Vashka', title: 'Marchande d’armures', race: 'human', side: 'W', k: 7, stall: 'armor',
    hail: 'Vous avez les épaules d’un guerrier. Des armures pour ça !',
    talk: 'Le cuir se répare, la maille se répare, mais un homme mal protégé ne se répare pas. Choisissez bien.',
    shop: 'vashka', look: { tunic: '#2e3a48', headscarf: '#243044' },
  },
  {
    id: 'bolg', name: 'Bolg', title: 'Changeur d’or', race: 'goblin', side: 'E', k: 8, stall: 'gold',
    hail: "Vous avez des pierres ? Des trophées ? Je change tout en or, bien sûr. Enfin... presque.",
    talk: "Pour une gemme, je vous donne sa valeur en or. Pour un mensonge, je vous donne une leçon.",
    shop: 'bolg', look: { tunic: '#5a4a28', hood: false },
  },
];

// Vendeurs anonymes : ils travaillent derrière les autres étals, sans dialogue.
export const FILLER_STALLS = [
  { side: 'W', k: 0, stall: 'food', race: 'human' }, { side: 'W', k: 2, stall: 'potion', race: 'goblin' },
  { side: 'W', k: 3, stall: 'cloth', race: 'human' }, { side: 'W', k: 5, stall: 'potion', race: 'human' },
  { side: 'W', k: 6, stall: 'food', race: 'goblin' }, { side: 'W', k: 8, stall: 'cloth', race: 'goblin' },
  { side: 'W', k: 9, stall: 'weird', race: 'human' },
  { side: 'E', k: 0, stall: 'cloth', race: 'human' }, { side: 'E', k: 1, stall: 'food', race: 'goblin' },
  { side: 'E', k: 3, stall: 'weapon', race: 'human' }, { side: 'E', k: 4, stall: 'potion', race: 'goblin' },
  { side: 'E', k: 6, stall: 'cloth', race: 'goblin' }, { side: 'E', k: 7, stall: 'food', race: 'human' },
  { side: 'E', k: 9, stall: 'weapon', race: 'goblin' },
];

// Groupes et habitués des recoins, avec leurs rumeurs.
export const RUMOURS = [
  'On dit qu\'un sorcier vit dans la Forêt Sombre, au milieu des arbres, et qu\'il attend quelqu\'un.',
  'Le vampire du Lac Maudit a une tour sur l\'île. On ne la voit jamais la nuit, mais elle est toujours allumée.',
  'Un dragon dort dans la Crête Infernale. Il paraît qu\'il garde une clé, pas un trésor.',
  'Les bandits de la Plaine des Déchus ont pris la route de l\'est. Ils reviendront avec des armes neuves.',
  'Entendez-vous ce murmure dans les arbres ? Ce n\'est pas le vent. Ce sont les voix des anciens.',
];

export const GROUP_DIALOGUE = {
  dice: 'Ils jouent aux dés sans rien miser de visible. Un joueur vous fait signe de poser vos questions.',
  whisper: 'Les deux silhouettes se taisent quand vous approchez, puis chuchotent une phrase à voix basse.',
  stump: 'Un vieil homme sur sa souche vous regarde longuement. « Le Cœur d\'Éternombre n\'est pas perdu. Il est en morceaux. »',
};

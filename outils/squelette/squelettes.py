# positions des articulations, en part de la taille ; +X = droite du titan, -Z = devant
def sym(c,d):
    o={k:v for k,v in c.items()}
    for k,(x,y,z) in d.items(): o[k+'D']=(x,y,z); o[k+'G']=(-x,y,z)
    return o
OS=[('bassin',None),('colonne','bassin'),('buste','colonne'),('cou','buste'),('tete','cou')]
for c in 'GD':
    OS+=[('epaule'+c,'buste'),('coude'+c,'epaule'+c),('poignet'+c,'coude'+c),('doigts'+c,'poignet'+c),('phalange'+c,'doigts'+c),('pouce'+c,'poignet'+c)]
for c in 'GD':
    OS+=[('hanche'+c,'bassin'),('genou'+c,'hanche'+c),('cheville'+c,'genou'+c),('orteil'+c,'cheville'+c)]
S={
'colosal':sym(dict(bassin=(0,.52,.004),colonne=(0,.61,.006),buste=(0,.727,.012),cou=(0,.895,.008),tete=(0,.93,.004),bout_tete=(0,1,0)),
  dict(epaule=(.165,.842,.014),coude=(.303,.667,0),poignet=(.4016,.53,-.055),doigts=(.447,.483,-.075),phalange=(.465,.457,-.077),bout_doigts=(.475,.428,-.079),pouce=(.409,.503,-.1),bout_pouce=(.421,.444,-.113),
       hanche=(.09,.515,.004),genou=(.098,.294,-.004),cheville=(.097,.085,.036),orteil=(.143,.03,-.045),bout_orteil=(.17,.015,-.095))),
'cuirasser':sym(dict(bassin=(0,.515,0),colonne=(0,.607,-.01),buste=(0,.727,.002),cou=(0,.85,.014),tete=(0,.895,.004),bout_tete=(0,1,0)),
  dict(epaule=(.135,.797,.028),coude=(.213,.675,.036),poignet=(.3056,.5676,-.025),doigts=(.343,.519,-.041),phalange=(.347,.487,-.044),bout_doigts=(.331,.46,-.047),pouce=(.3007,.551,-.06),bout_pouce=(.3015,.503,-.083),
       hanche=(.068,.51,.002),genou=(.079,.294,-.002),cheville=(.099,.075,.034),orteil=(.122,.024,-.045),bout_orteil=(.13,.012,-.095))),
'femal':sym(dict(bassin=(0,.52,.006),colonne=(0,.624,-.005),buste=(0,.727,.004),cou=(0,.838,.02),tete=(0,.873,.012),bout_tete=(0,1,.01)),
  dict(epaule=(.088,.808,.024),coude=(.149,.685,.022),poignet=(.207,.5556,-.001),doigts=(.235,.511,-.007),phalange=(.243,.483,-.011),bout_doigts=(.245,.459,-.013),pouce=(.207,.527,-.03),bout_pouce=(.214,.499,-.045),
       hanche=(.061,.512,.004),genou=(.081,.321,-.008),cheville=(.108,.07,.032),orteil=(.133,.022,-.035),bout_orteil=(.145,.012,-.075))),
'assaillant':dict(bassin=(-.054,.43,.15),colonne=(-.03,.52,.14),buste=(.035,.635,.105),cou=(.12,.75,.03),tete=(.17,.79,-.01),bout_tete=(.24,.95,-.06),
  epauleD=(.245,.645,.076),coudeD=(.285,.405,.075),poignetD=(.195,.165,-.04),doigtsD=(.153,.045,-.088),phalangeD=(.103,.06,-.08),bout_doigtsD=(.128,.062,-.045),pouceD=(.15,.105,-.11),bout_pouceD=(.085,.075,-.1),
  epauleG=(-.076,.79,.06),coudeG=(-.31,.735,-.115),poignetG=(-.27,.505,-.255),doigtsG=(-.262,.465,-.32),phalangeG=(-.268,.425,-.35),bout_doigtsG=(-.27,.385,-.37),pouceG=(-.235,.47,-.275),bout_pouceG=(-.175,.42,-.28),
  hancheD=(.012,.39,.143),genouD=(.27,.08,.11),chevilleD=(-.12,.2,.322),orteilD=(-.145,.062,.335),bout_orteilD=(-.06,.027,.325),
  hancheG=(-.14,.365,.11),genouG=(.07,.545,-.28),chevilleG=(-.095,.155,-.15),orteilG=(-.076,.04,-.29),bout_orteilG=(-.07,.015,-.36))}
BOUT={'tete':'bout_tete','phalangeG':'bout_doigtsG','phalangeD':'bout_doigtsD','pouceG':'bout_pouceG','pouceD':'bout_pouceD','orteilG':'bout_orteilG','orteilD':'bout_orteilD'}
ENF={'bassin':'colonne','colonne':'buste','buste':'cou','cou':'tete'}
for c in 'GD':
    ENF.update({'epaule'+c:'coude'+c,'coude'+c:'poignet'+c,'poignet'+c:'doigts'+c,'doigts'+c:'phalange'+c,'hanche'+c:'genou'+c,'genou'+c:'cheville'+c,'cheville'+c:'orteil'+c})
ENF.update(BOUT)
if __name__=='__main__':
    import json
    for k,j in S.items():
        L=[[n,j[n],j[ENF[n]]] for n,_ in OS]+[[b,j[b],None] for b in BOUT.values()]
        json.dump(L,open(f'os_{k}.json','w'))

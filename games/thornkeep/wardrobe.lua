-- The clothes, the hair and the face of each person in the towns.
-- They follow from the name, the role and the town of the person, so the same person always looks the same.
-- No two people of one town look alike. The guards and the officers wear the two colours and the sign of their town.
-- W.dress(person) returns the options for the plan human of models.lua, or nil for a person who has a look of another pack.
-- A pack can add a town to W.towns, a land to W.lands and a role to W.roles. clothes.lua holds the shapes.
local W={}
local C,X,P,Clothes=require 'cast',require 'data',require 'places',require 'clothes'
local floor,min,max,abs=math.floor,math.min,math.max,math.abs

-- The luck of one person. It starts from a text, so it does not change the luck of the rules.
local luck=1
local function sow(text)
  luck=7
  for i=1,#text do luck=(luck*31+text:byte(i))%2147483646+1 end
  for _=1,4 do luck=luck*16807%2147483647 end
end
local function roll() luck=luck*16807%2147483647 return luck/2147483647 end
local function pick(l) return l[floor(roll()*#l)+1] end
-- A list of names. A name that comes twice comes more often, and a line means nothing at all.
local function words(s) local t={} for w in s:gmatch'%S+' do t[#t+1]=w~='-' and w end return t end
local function dye(id) return X.dyes[id].c end
local function some(l) return pick(l) or nil end

-- Towns and lands ----------------------------------------------------------------------
-- main and second are the colours of the town, and tones are the colours of its folk. All of them are dyes.
-- sign is the sign on its tabards, and land names the habits of its people.
W.towns={
  {main='lagoon2',second='saffron3',sign='sun',land='vale',tones=words'lagoon2 lagoon3 saffron3 madder2 walnut3 ash5 woad3 moss3 heather3'},
  {main='walnut3',second='ash1',sign='hammer',land='mine',tones=words'walnut3 walnut2 ash2 ash3 saffron2 madder2 walnut4 lagoon1'},
  {main='moss2',second='heather4',sign='star',land='fen',tones=words'moss2 moss4 heather2 heather3 heather4 ash3 walnut2 lagoon1'},
  {main='woad4',second='ash5',sign='peak',land='snow',tones=words'woad2 woad3 woad4 woad5 ash4 madder2 lagoon4 heather2'},
  {main='madder1',second='ash4',sign='flame',land='ash',tones=words'madder1 madder2 madder3 ash2 ash3 ash4 walnut1 saffron1'},
  {main='moss3',second='walnut5',sign='tree',land='wood',tones=words'moss2 moss3 moss4 moss5 walnut2 walnut4 saffron4 lagoon2'},
  {main='saffron3',second='lagoon2',sign='coin',land='sand',tones=words'saffron2 saffron3 saffron5 lagoon3 lagoon4 ash5 madder3 madder4 walnut5'},
  {main='woad1',second='ash5',sign='anchor',land='sea',tones=words'woad1 woad2 woad3 ash5 madder2 madder3 lagoon3 saffron4'}}
local wild={main='walnut2',second='ash5',sign='star',land='vale',tones=words'walnut2 walnut3 moss2 moss3 ash3 walnut4 madder2 woad2'}
-- What the people of a land like to wear: the men and the women, hats, cloaks and shoes. shirt is a plain shirt, and bodice is
-- a shirt with a skirt below it. sash and gloves are the shares of the people who wear them.
W.lands={
  vale={men='tunic tunic doublet vest shirt',women='longdress longdress bodice bodice tunic',hat='- - - cap featherhat strawhat',crown='- - - flowercrown coif strawhat',
    cloak='- - - - shortcape scarf',feet='- - highboots',legs='walnut1 walnut2 ash2 moss1'},
  mine={men='vest vest shirt tunic',women='bodice bodice tunic longdress',hat='cap cap bandana - -',crown='bandana coif - -',
    cloak='- - - - scarf',feet='highboots highboots -',legs='ash1 ash2 walnut1',gloves=.6},
  fen={men='tunic tunic vest shirt',women='tunic longdress bodice',hat='- hood strawhat cap -',crown='- - hood strawhat coif',
    cloak='hoodcloak shortcape scarf - - -',feet='highboots highboots -',legs='moss1 ash2 walnut1'},
  snow={men='tunic doublet tunic',women='longdress bodice longdress tunic',hat='cap hood - - -',crown='hood coif - - -',
    cloak='furcloak furcloak scarf hoodcloak - -',feet='highboots',legs='ash2 woad1 walnut1 ash3',gloves=.7},
  ash={men='tunic dustcoat vest shirt',women='longdress bodice tunic dustcoat',hat='cap bandana - - hood',crown='hood coif - - bandana',
    cloak='scarf scarf shortcape - -',feet='highboots highboots -',legs='ash1 ash2 walnut1',gloves=.3},
  wood={men='tunic tunic vest shirt',women='longdress tunic bodice',hat='- - featherhat hood cap',crown='- - flowercrown flowercrown coif',
    cloak='leafcloak shortcape - - - hoodcloak',feet='highboots -',legs='walnut2 walnut1 moss1'},
  sand={men='vest vest tunic robe shirt',women='longdress bodice robe tunic',hat='headwrap headwrap strawhat - -',crown='headwrap strawhat circlet - -',
    cloak='- - - poncho scarf',feet='sandals sandals sandals -',legs='walnut4 ash4 walnut2 saffron1',sash=.5},
  sea={men='striped striped vest shirt longcoat',women='bodice striped longdress bodice',hat='bandana tricorn cap - -',crown='bandana strawhat - - coif',
    cloak='- - - scarf shortcape',feet='highboots - -',legs='woad1 ash2 walnut2 woad2',sash=.6}}

-- Faces --------------------------------------------------------------------------------
-- The names of the women. A name that is absent here belongs to a man.
W.women={}
for w in ('Alda Asta Bea Dagny Dova Edda Frida Greta Hedda Isa Isolde Jorun Linnea Lova Nessa Petra Pia Runa Sigga Tove Una Willa Wren Ylva Yrsa'):gmatch'%S+' do W.women[w]=true end
local skins={0xf0c8a4,0xe6b088,0xc98a5e,0xa06a44,0x8f5a3c,0x5f3a28}
local hairs={0x2a1a1a,0x2a1a1a,0x5a3a22,0x5a3a22,0x7a4a28,0xa8562c,0xd9a34a,0xc8a060,0x7a2430,0x3a2a22}
local grey={0xe8e8f0,0xb8b4bc,0x8a8a92}
local ribbons={'madder3','saffron3','lagoon3','woad3','heather4','ash5'}
local styles={words'long long tied braids curls topknot short flowing waves buns wreath tails bowl swept',words'short short short curls tied long bald topknot bowl thin thin mane warrior crest halo spikes'}
local chins={words'none none none none stubble stubble full moustache braided goatee pointed whiskers forked',words'full full long long braided moustache whiskers none'}
-- The numbers of the faces in faces.lua for women, men and old people.
local faces={{2,2,1,4,5,6,11},{1,1,3,4,5,6,7},{8,8,4,5,1}}
local eyes={0x5a3218,0x5a3218,0x7a5a1c,0x2f7a3a,0x2a5aa8,0x5a6472}
local function face(q,woman)
  local old=roll()<.16
  q.woman,q.skin,q.hair=woman,pick(skins),pick(old and grey or hairs)
  q.style=pick(styles[woman and 1 or 2])
  q.ribbon=dye(pick(ribbons))
  if not woman then
    q.whiskers=pick(chins[old and 2 or 1])
    if q.whiskers~='none' then q.beard=q.hair end
  end
  q.wide=woman and .92 or pick{1,1,1.06,1.12}
  q.k=(woman and .98 or 1)*(.98+.04*roll())
  -- The size gives the face and the eyes, so the clothes of a person stay the same.
  local n,l=floor(q.k*1e6),faces[old and 3 or woman and 1 or 2]
  q.face,q.eye=l[n%#l+1],eyes[floor(n/7)%#eyes+1]
end

-- Clothes -----------------------------------------------------------------------------
local leathers={0x4a2a1a,0x5a3a28,0x3a2a22,0x6a4a30}
-- Give a part its form and its two colours. The second colour stands out from the first one.
local function wear(q,part,form,c,f)
  if not form then return end
  q[Clothes.option[part]]=form
  local name=part=='body' and 'armor' or part=='head' and 'helm' or part
  local row=Clothes.forms[part][form]
  q[name..'c'],q[name..'f']=c or row.c,Clothes.trim(c or row.c,f or row.f)
end
-- Return another tone than the ones that the person wears already.
local function other(t,a,b)
  for _=1,12 do local id=pick(t.tones) if id~=a and id~=b then return id end end
  return t.main
end
-- The top and the legs. Return the tone of the top.
local function dressed(q,t,land,form,a)
  a=a or pick(t.tones)
  local b=other(t,a)
  local c,f=dye(a),dye(b)
  q.boots,q.belt,q.legs=pick(leathers),0x4a2a1a,dye(pick(land.legs))
  if form=='bodice' then
    -- A light shirt with a skirt, and an apron or a vest over it.
    q.shirt=roll()<.7 and pick{0xe8dfc8,0xe8e4dc,0xf0e6cc} or f
    wear(q,'shins','skirt',c,f)
    local u=roll()
    if u<.4 then wear(q,'body','vest',Clothes.mix(f,0x1a1026,.25),c) elseif u<.75 then wear(q,'over','apron',pick{0xe8dcc0,0xe8e4dc,f},c) end
  elseif form=='robe' then q.shirt,q.robe,q.trim=c,c,Clothes.trim(c,f)
  elseif form=='shirt' or form=='vest' then
    q.shirt=form=='shirt' and c or pick{0xe8dfc8,0xe8e4dc,0xd8c8a0,f}
    if form=='vest' then wear(q,'body','vest',c,f) end
    if roll()<.8 then wear(q,'shins','trousers',q.legs,c) end
  else
    q.shirt=c
    if form=='striped' then wear(q,'body',form,pick{0xe8e4d8,0xe8e4d8,c},c) else wear(q,'body',form,c,f) end
    if not Clothes.forms.body[form].long then
      if q.woman and roll()<.4 then wear(q,'shins','skirt',f,c) else wear(q,'shins','trousers',q.legs,c) end
    end
  end
  return a
end
-- A cloak, a hat, shoes, gloves and a sash as the land likes them.
local function finish(q,t,land,a,bare)
  local f=other(t,a)
  if not bare then
    local hat=some(q.woman and land.crown or land.hat)
    if hat then wear(q,'head',hat,hat~='strawhat' and hat~='coif' and hat~='flowercrown' and hat~='circlet' and dye(pick{f,f,a}) or nil,hat=='strawhat' and dye(f) or nil) end
  end
  local cloak=some(land.cloak)
  -- A blanket fits over a shirt, but not over a coat or a dress.
  local row=Clothes.forms.body[q.armor or '']
  if cloak=='poncho' and row and (row.coat or row.long) then cloak=nil end
  if cloak then
    wear(q,'mantle',cloak,cloak~='leafcloak' and dye(f) or nil,cloak~='furcloak' and cloak~='leafcloak' and dye(a) or nil)
    -- The hood of a cloak needs no hat below it.
    if cloak=='hoodcloak' and q.helm then q.hoodless=true end
  end
  local feet=some(land.feet)
  if feet then wear(q,'feet',feet) q.feetc=feet=='highboots' and q.boots or nil end
  if roll()<(land.gloves or 0) then wear(q,'hands','softgloves',pick(leathers)) end
  if roll()<(land.sash or 0) and not (q.over or cloak) then wear(q,'over','waistsash',dye(other(t,a,f)),dye(a)) end
end

-- Roles -------------------------------------------------------------------------------
-- Each function gets the options, the town, its land and the row of the old look. Clear clothes tell the role from far away.
local R={}
W.roles=R
local function rolled(q) q.fore=q.skin end
local mail,steel=0x7a8498,0xa9b6cc
function R.noble(q,t)
  local c=dye(pick(words'madder1 heather1 woad1 lagoon1'))
  wear(q,'body','finerobe',c,0xf0c850) wear(q,'mantle','furcloak',dye(t.main),0xe8dcc8) wear(q,'head',pick(words'circlet featherhat circlet'),nil)
end
function R.guard(q,t,land)
  -- The tabard has the colours and the sign of the town. Hair, helmet and weapon are the choice of the guard.
  q.shirt,q.sleeve,q.legs,q.boots,q.glove=mail,mail,dye(pick(land.legs)),0x3a3440,0x5a4638
  wear(q,'over','tabard',dye(t.main),dye(t.second)) q.sign=t.sign
  wear(q,'feet','highboots',0x4a4048)
  local head=pick{'helm','helm','cap','hood',false}
  if head=='helm' then q.helm,q.helmc=head,steel elseif head then wear(q,'head',head,head=='cap' and 0x5a4a44 or dye(t.main),dye(t.second)) end
  local u=roll()
  if q.helm~='helm' and u<.45 then wear(q,'mantle','shortcape',dye(t.main),dye(t.second)) elseif u>.65 then wear(q,'mantle','scarf',dye(t.second),dye(t.main)) end
  local arm=pick{{'spear','halberd'},{'spear','spear'},{'spear','winged_spear'},{'sword','longsword'},{'axe','bearded_axe'}}
  q.weapon,q.shape,q.metal=arm[1],arm[2],0xdfe8fa
  q.shield,q.board,q.rim=dye(t.main),pick{'round_shield','kite','buckler'},steel
end
function R.smith(q,t,land)
  -- A leather apron and bare arms. The fire is hot.
  q.shirt=pick{0x6a5a52,0x5a4a44,0x7a6a5a} q.sleeve=q.skin q.legs=0x3f3a44
  wear(q,'over','apron',pick{0x7a4a2c,0x6a3f28,0x8a5a34},0x3a2418) wear(q,'shins','trousers',dye(pick(words'ash1 ash2 walnut1')),0x7a4a2c)
  wear(q,'head',pick{'bandana',false,'cap'},dye(pick(t.tones))) wear(q,'hands','softgloves',0x5a3a28)
end
function R.heal(q,t)
  local c=pick{0xe8e4dc,0xd9e4d0,0xe0dcec}
  wear(q,'body','longdress',c,dye(t.main)) if not q.woman then q.armor,q.robe,q.trim,q.shirt=nil,c,dye(t.main),c end
  wear(q,'over','sash',dye(pick(words'moss3 lagoon3 madder3')),0xf0e6cc) wear(q,'head',pick{'coif',false,'flowercrown','coif'})
end
function R.mage(q,t)
  local c=dye(pick(words'woad2 heather2 lagoon1 madder1 woad1'))
  local glow=pick{0x8ae8ff,0xc8a0ff,0xffc060,0x9affc8}
  wear(q,'body','magecoat',c,glow) wear(q,'head','widehat',c,0xe8c050) q.metal=glow
  if not q.woman and roll()<.6 then q.whiskers=pick{'full','braided'} q.beard=pick(grey) q.hair=q.beard end
end
function R.inn(q,t,land)
  -- The keeper of an inn has rolled sleeves and a clean apron.
  local a=pick(t.tones)
  if q.woman then dressed(q,t,land,'bodice',a) q.armor=nil else q.shirt=dye(a) wear(q,'shins','trousers',dye(pick(land.legs)),dye(a)) end
  wear(q,'over','apron',0xf0e8d8,dye(a)) rolled(q) wear(q,'head',pick{'coif',false,false,q.woman and 'coif' or 'cap'})
end
function R.bank(q,t)
  -- Dark cloth with gold.
  local c=dye(pick(words'ash1 lagoon1 heather1 walnut1 moss1'))
  if q.woman or roll()<.5 then wear(q,'body','finerobe',c,0xe0b040) else wear(q,'body','doublet',c,0xe0b040) wear(q,'shins','trousers',0x3a3640,0xe0b040) end
  wear(q,'over','sash',dye(t.main),0xe0b040) wear(q,'head',pick{'cap','circlet',false},0xe0b040,0xf0e0a0) if q.helm=='cap' then q.helmc=c end
end
function R.stable(q,t,land)
  dressed(q,t,land,pick(words'tunic vest shirt')) rolled(q)
  wear(q,'feet','highboots') wear(q,'head','strawhat',nil,dye(pick(t.tones))) wear(q,'hands','softgloves',pick(leathers))
end
function R.goods(q,t,land,p)
  if p.title=='the stallholder' then
    local a=dressed(q,t,land,q.woman and 'bodice' or pick(words'vest shirt')) q.armor=nil
    wear(q,'over','apron',dye(other(t,a)),dye(a)) rolled(q) wear(q,'head',pick(q.woman and words'strawhat coif bandana' or words'strawhat cap bandana'),nil)
  else
    -- A trader shows that the business is good.
    local a=dressed(q,t,land,q.woman and 'longdress' or pick(words'doublet longcoat doublet')) finish(q,t,land,a,true)
    wear(q,'head',pick{'featherhat','cap','featherhat',false},dye(other(t,a)),0xf0c850) q.plume=dye(pick(t.tones))
    if not (q.over or q.mantle) then wear(q,'over','waistsash',dye(t.main),0xf0c850) end
  end
end
function R.weaver(q,t,land)
  -- The weaver wears her own work: three dyes, a cloth around the hair, and an apron with old paint.
  dressed(q,t,land,q.woman and 'longdress' or 'doublet')
  wear(q,'over','apron',dye'ash4',dye'woad3') wear(q,'head',q.woman and 'bandana' or 'cap',dye'madder3',dye'saffron3') wear(q,'hands','softgloves',dye(pick(words'woad2 heather2 lagoon2')))
end
function R.bow(q,t,land)
  dressed(q,t,land,'tunic',pick(words'moss2 moss3 walnut3')) q.shins=nil wear(q,'shins','trousers',dye'walnut2',0xc8b48a)
  wear(q,'head',pick{'featherhat','hood',false},dye(pick(words'moss1 moss2 walnut2')),0xe6cf8a) wear(q,'hands','softgloves',0x6a4a30) wear(q,'feet','highboots',0x5a3a28)
end
function R.crier(q,t,land)
  -- The voice of the town wears its sign and a hat with a feather.
  q.shirt=dye(t.second) q.legs=dye(pick(land.legs))
  wear(q,'over','tabard',dye(t.main),dye(t.second)) q.sign=t.sign wear(q,'shins','trousers',q.legs,dye(t.second)) wear(q,'feet','highboots')
  wear(q,'head','featherhat',dye(t.main),dye(t.second)) q.plume=dye(t.second)
end
function R.boat(q,t,land)
  -- The shipwright has a hammer, a leather apron and a cloth around the head.
  wear(q,'body','striped',0xe8e4d8,dye'woad2') wear(q,'shins','trousers',dye'woad1') wear(q,'over','apron',0x8a5a34,0x4a2c20) wear(q,'head','bandana',dye'madder3')
  q.weapon,q.shape,q.metal='mace','forge_hammer',0x9aa4b4
end
function R.adventurer(q,t,land,p)
  local a=pick(t.tones)
  local c,f=dye(a),dye(other(t,a))
  if p.look=='knight' then
    q.shirt,q.chest,q.pauldron,q.legs,q.greave,q.sleeve=0x8a94a8,0xb4c0d6,0xb4c0d6,0x5a6478,0x9aa6bc,mail
    q.helm=pick{'great','helm',false} q.helmc=q.helm and 0xb4c0d6 or nil
    -- The fur lies over the plates of the shoulders. A knight with a helm has only a scarf in the colour of the shield.
    if not q.helm then wear(q,'mantle','furcloak',c) q.pauldron=nil elseif roll()<.5 then wear(q,'mantle','scarf',c) end
    q.weapon,q.shape=unpack(pick{{'sword','longsword'},{'sword','broadsword'},{'axe','bearded_axe'},{'mace','morning_star'}})
    q.shield,q.board,q.rim=c,pick{'kite','round_shield'},0xdfe8fa
  elseif p.look=='adept' then wear(q,'body','magecoat',dye(pick(words'heather1 madder1 lagoon1 heather2')),0xffa040) wear(q,'head',pick{'hood',false,false},q.armorc)
  else
    -- Hunters and scouts.
    q.shirt,q.legs=c,dye(pick(land.legs))
    wear(q,'body',pick(words'tunic dustcoat tunic'),c,f) wear(q,'shins','trousers',q.legs) wear(q,'feet','highboots',pick(leathers))
    wear(q,'mantle',pick(words'hoodcloak leafcloak shortcape scarf'),nil) if q.mantle~='leafcloak' then q.mantlec=dye(pick(words'moss1 walnut2 ash2 moss2')) end
    if q.mantle~='hoodcloak' then wear(q,'head',pick{false,'cap','bandana','featherhat'},f) end
  end
end
-- The folk of the town have trades of their own.
function R.folk(q,t,land,p)
  if p.look=='keeper' then
    -- A baker.
    q.shirt=pick{0xe8e4dc,0xf0e6cc,0xd8e0e8} q.legs=dye(pick(land.legs)) rolled(q)
    if q.woman then wear(q,'shins','skirt',dye(pick(t.tones)),0xf0e6cc) else wear(q,'shins','trousers',q.legs) end
    wear(q,'over','apron',0xf4f0e6,dye(t.main)) wear(q,'head','bakerhat')
  elseif p.look=='weaver' then
    -- A weaver wears the best cloth of the town.
    local a=dressed(q,t,land,q.woman and 'longdress' or 'tunic')
    if roll()<.5 then wear(q,'over','sash',dye(other(t,a)),dye(a)) else wear(q,'mantle','scarf',dye(other(t,a)),0xf0e6cc) end
    wear(q,'head',pick(q.woman and words'- flowercrown circlet -' or words'- cap featherhat'))
  elseif p.look=='farmer' then
    local a=dressed(q,t,land,pick(q.woman and words'bodice tunic' or words'tunic vest shirt'))
    wear(q,'head',pick{'strawhat','strawhat','coif',false},nil,dye(a)) wear(q,'feet',pick(words'sandals highboots -'))
  else
    local a=dressed(q,t,land,pick(q.woman and land.women or land.men))
    finish(q,t,land,a)
  end
end

-- The towns ---------------------------------------------------------------------------
local function dress(p,try)
  local t=W.towns[p.town or 0] or wild
  local land=W.lands[t.land]
  sow(p.name..(p.town or 0)..':'..try)
  local q={}
  face(q,W.women[p.name:match'%S+'] or false)
  q.shirt,q.legs,q.boots,q.belt=0x9a6a3c,0x4a4238,0x4a3222,0x4a2a1a
  -- The weapon and the way to use it come from the look in cast.lua, so the rules fit to the picture.
  local o=C[p.look].o
  for _,k in ipairs{'weapon','shape','metal','fit','quiver','cast'} do q[k]=o[k] end
  R[p.role](q,t,land,p)
  if q.quiver then q.quiver=true end
  return q
end
local function apart(a,b)
  if not a or not b then return a~=b and 200 or 0 end
  local d=0
  for _,k in ipairs{65536,256,1} do d=d+abs(floor(a/k)%256-floor(b/k)%256) end
  return d
end
-- The colour that covers most of the body, and the one of the legs.
local function top(q) return q.over and q.overc or q.armor and q.armorc or q.robe or q.shirt end
local function low(q) return q.shins and q.shinsc or q.armor and Clothes.forms.body[q.armor].long and q.armorc or q.robe or q.legs end
-- Count what is different between two people, as seen from a few steps away.
function W.far(a,b)
  local n=0
  if apart(top(a),top(b))>110 then n=n+1 end
  if apart(low(a),low(b))>110 then n=n+1 end
  if (a.armor or a.robe and 'robe')~=(b.armor or b.robe and 'robe') then n=n+1 end
  if a.over~=b.over then n=n+1 end
  if a.helm~=b.helm then n=n+1 elseif a.helm and apart(a.helmc,b.helmc)>150 then n=n+1 end
  if a.mantle~=b.mantle then n=n+1 end
  if (a.hair and a.style)~=(b.hair and b.style) then n=n+1 end
  if apart(a.hair,b.hair)>110 then n=n+1 end
  if (a.beard and a.whiskers)~=(b.beard and b.whiskers) then n=n+1 end
  if apart(a.skin,b.skin)>70 then n=n+1 end
  if a.woman~=b.woman then n=n+1 end
  return n
end
local dressedPeople={}
-- Only the people with a look of the first lands change their clothes. The looks of other packs stay as they are. The Warden
-- keeps the look of cast.lua, because there is only one of her.
local known={}
for w in ('farmer weaver merchant smith healer mage banker keeper ranger sailor noble guard knight huntress adept'):gmatch'%S+' do known[w]=true end
W.wanted=4
-- Dress a whole town in the order of its people. A person who looks like an earlier one chooses again.
local function crowd(town)
  local list={}
  for _,p in ipairs(P.people) do
    if (p.town or 0)==town and R[p.role] and known[p.look] then
      local best,most
      for try=1,40 do
        local q=dress(p,try)
        local near=99
        for _,o in ipairs(list) do near=min(near,W.far(q,o)) end
        if not best or near>most then best,most=q,near end
        if near>=W.wanted then break end
      end
      list[#list+1]=best
      dressedPeople[p]=best
    end
  end
  return list
end
local ready={}
function W.dress(p)
  local town=p.town or 0
  if not ready[town] then ready[town]=true crowd(town) end
  return dressedPeople[p]
end
-- The looks of all people of a town, in the order of places.lua.
function W.street(town)
  local list={}
  for _,p in ipairs(P.people) do if (p.town or 0)==town then list[#list+1]=W.dress(p) end end
  return list
end
-- Random outfits from all pieces and all dyes, for a sheet and for the tests.
function W.chance(n,text)
  sow(text or 'chance')
  local dyes={}
  for _,f in ipairs(X.dyeing) do for _,id in ipairs(f.shades) do dyes[#dyes+1]=id end end
  local list={}
  for i=1,n do
    local q={}
    face(q,roll()<.5)
    q.shirt,q.legs,q.boots,q.belt=dye(pick(dyes)),0x4a4238,pick(leathers),0x4a2a1a
    for _,part in ipairs{'body','shins','over','hands','feet','mantle','head'} do
      local order=Clothes.order[part]
      if roll()<(part=='body' and .9 or part=='shins' and .7 or .5) then wear(q,part,pick(order),dye(pick(dyes)),dye(pick(dyes))) end
    end
    list[i]=q
  end
  return list
end
for _,land in pairs(W.lands) do for k,v in pairs(land) do if type(v)=='string' then land[k]=words(v) end end end
return W

-- The words of the pack: the named things of the lairs, the page Dragons in the Book of Deeds, what the people say, and the teacher
-- in Copperholt, who knows the four places around a dragon and pays for each kind that the hero brings down.
local W={}
local floor,min,max,abs,atan2,pi=math.floor,math.min,math.max,math.abs,math.atan2,math.pi
local GOLD='ffda48'
W.teacher='Brenna Ashcloak'
-- What the teacher pays for the first dragon of each kind.
W.pay={marsh_wyvern=110,drake=150,frost_drake=170,bog_drake=170,squall_drake=220,dragon=900,ember_fang=600,white_elder=700,eldorm=1500}
local function speak(l,...) for _,q in ipairs{...} do l[#l+1]=q end end

function W.data(X,kit,R)
  local add,supply,icon=kit.add,kit.supply,R.icon
  local function jewel(id,name,slot,other,value,fixed,text,o) o=o or {} o.slot,o.named,o.fixed,o.text=slot,true,fixed,text add(id,name,icon(id,other),'jewel',value,.1,o) end
  -- The things on the gold. A thief who does not fight gets the same thing as a hero who does.
  jewel('ring_morning','Ring of the First Morning','ring','ring',1500,{might=9,hp=26,regen=3},'Old Hraun kept it below his left claw. The metal is as warm as a window in the sun.')
  jewel('coal_heart','Coal Heart','charm','charm',1100,{might=6,hp=18,luck=15},'A coal that never goes out. Ember Fang slept around it like a cat.')
  jewel('winter_star','Winter Star','charm','charm',1400,{wit=9,mana=34,regen=3},'Vetra looks at it for whole winters. It has six points, and no two eyes count the same number.')
  jewel('ash_seal','Seal of the Ash King','ring','ring',2200,{might=8,power=14,ward=6,hp=20},'The seal of a town that is not on a map. Eldorm is the reason.')
  -- The egg that Eldorm leaves. It does nothing yet, and it says that it could.
  supply('dragon_egg','Dragon Egg',icon('dragon_egg','ember'),3000,6,{kind='good',key=true,text='A black egg with red lines. It is warm. When you hold it still, you feel that something inside does the same.'})

  local function slew(id) return function(h) return h.flags['drakes_slew_'..id] and true or false end end
  local function flag(name) return function(h) return h.flags[name] and true or false end end
  local function steed(id) return function(h) return h.steeds and h.steeds[id] and true or false end end
  local function kind(id,look,text) return {id='drakes_'..id,name=X.creatures[id].name,look=look,text=text,have=slew(id)} end
  X.book=X.book or {}
  X.book[#X.book+1]={id='drakes',name='Dragons',rows={
    {id='drakes_four',name='The Four Places',icon='i_scale',text='Each side of a dragon has its own danger. A woman in Copperholt teaches them.',gift='Breath in front, wings at both sides, tail behind, claws at the head.',have=flag'drakes_met'},
    kind('marsh_wyvern','wyvern','It falls from the air over Night Fen. Its tail has poison.'),
    kind('drake','drake','It breathes fire. You find it in Ash Wall.'),
    kind('frost_drake','frost_drake','It breathes frost. You find it in Frostmark.'),
    kind('bog_drake','bog_drake','Its breath stays over the ground of Night Fen.'),
    kind('squall_drake','squall_drake','It comes with a storm to a high rock in Copper Pass.'),
    kind('ember_fang','ember_fang','It holds a seal deep in the Ember Stair.'),
    kind('white_elder','white_wyrm','She sleeps in the white east of Frostmark.'),
    kind('dragon','dragon','Old Hraun sleeps at the end of The Dragon\'s Cradle.'),
    kind('eldorm','great_dragon','He sleeps in the east of Ash Wall. He is as large as the stories.'),
    {id='drakes_thief',name='A Quiet Hand',icon='i_dragon_cup',text='Take the thing from the gold of a dragon that sleeps.',have=flag'drakes_thief'},
    {id='drakes_wire',name='The Wire That Sings',icon='i_squall_scale',text='A copper wire hangs from a rock in Copper Pass. Pull it.',have=flag'drakes_perch'},
    {id='drakes_town',name='The Shadow over the Roofs',icon='i_horn',text='Help a town against a dragon.',have=flag'drakes_saved'},
    {id='drakes_ride_fire',name='Rider of Fire',look='drake',text='Win a Drake as your steed.',gift='Its breath burns, and it lights the night.',have=steed'drake'},
    {id='drakes_ride_frost',name='Rider of Frost',look='frost_drake',text='Win a Frost Drake as your steed.',gift='It walks over water on its own ice.',have=steed'frost_drake'},
    {id='drakes_ride_storm',name='Rider of the Storm',look='squall_drake',text='Win a Squall Drake as your steed.',gift='A storm makes it faster.',have=steed'squall_drake'}}}

  -- What the people say. Each line about a dragon teaches its rule.
  X.talk.dragon_teacher={'Breath in front. Wings at the sides. Tail behind. Claws at the head.','Its head hangs low after a landing. That is your moment.','I had three brothers. Now I have a good trade.'}
  speak(X.rumours,'A dragon has four places around it. Breath in front, wings at the sides, tail behind, claws at the head. Brenna in Copperholt teaches them.',
    'When a dragon goes up, look at the ground. Its shadow tells you where it comes down.',
    'After a landing, a dragon breathes hard and its head hangs low. Strike then.',
    'The breath of a Bog Drake hangs in the air for 4 seconds. The breath of a Squall Drake is a straight line. Step to the side.',
    'A copper wire hangs from a high rock in Copper Pass. The miners do not touch it before a storm.',
    'Vetra, the White Elder, lies in the east of Frostmark. Her ice is smooth. Fire takes it away.',
    'Eldorm sleeps in the east of Ash Wall. His scales are hard until he lands.',
    'A dragon sleeps on its gold with one ear open. Gold rings under a boot.')
  speak(X.talk.folk,'A shadow went over my roof, and it was not a cloud. Clouds do not turn around.','My uncle took a cup from a dragon. He kept the cup, and the dragon kept my uncle.')
  speak(X.talk.guard,'If a dragon lands here, stay beside its legs and strike. Do not stand behind it.','We have bows on the wall and a bucket below each bow.')
  speak(X.talk.adventurer,'A wyvern has two legs, and a drake has four. Count them while you run.','Do not wake a dragon and then look for your potion.','Scales of four colours, four coats, four kinds of bad weather outside.')
  speak(X.talk.noble,'My tailor asks me for 14 scales of a drake. I asked him to fetch them.')
end

-- The body of the teacher. Without the pack cloth, she wears plain clothes.
function W.cast(add)
  local cloth for _,name in ipairs(require('more').names) do if name=='cloth' then cloth=true end end
  if cloth then add('dragon_teacher','human',{skin=0xc8906a,woman=true,legs=0x3a3038,hair=0xb8b0b4,style='braids',armor='tunic',armorc=0x7a3a2c,shins='trousers',shinsc=0x3a3038,feet='highboots',feetc=0x3a2a26,mantle='shortcape',mantlec=0x4a4650,
    glove=0x3a2a26,weapon='spear',shape='spear',metal=0xf0e6cc})
  else add('dragon_teacher','human',{skin=0xc8906a,shirt=0x7a3a2c,sleeve=0x7a3a2c,long=true,cloak=0x4a4650,belt=0xf0e6cc,weapon='spear',shape='spear',metal=0xf0e6cc}) end
end

-- The four places, as she says them.
W.lesson={'A dragon is not one foe. It is four, and you choose where you stand.','In front, it breathes. The mark is wide at its end and thin at its mouth, so go to the side and not back.',
  'At both sides, the wings push you away. They hurt little. Then you stand in front again, and that hurts more.','Behind, the tail sweeps. It is the worst blow for a hero who thinks that he is clever.',
  'Beside the head, the claws come down on one small mark. Take two steps. That is the best place, if you can keep it.',
  'When it is hurt, it goes up and circles two times. Bows and spells reach it there. Look for the mark, and leave it.','It lands, and its head hangs low. Now you strike with all that you have.'}
local teach={
  marsh_wyvern='A Marsh Wyvern has two legs and the weight of a cow. Night Fen has two nests. It falls on you, so look at the ground and not at the sky.',
  drake='The red ones live in Ash Wall. A coat of their own scales holds back their fire.',
  bog_drake='The Bog Drake breathes a cloud, and the cloud stays for 4 seconds. Turn its head away from the ground that you need.',
  squall_drake='A wire of copper hangs from the high rock in Copper Pass, north of here. Pull it, and a storm comes with a Squall Drake in it. Its breath is a straight line.',
  white_elder='Vetra sleeps in the east of Frostmark. I put a sign on your map. Her breath leaves ice, and a torch thrown well is worth ten arrows.',
  eldorm='Eldorm. My brothers went there with 40 men. I put a sign on your map, and I do not say that you must go. His scales turn blades until he lands.'}
local order={'marsh_wyvern','drake','bog_drake','squall_drake','white_elder','eldorm'}

function W.deeds(M,kit,P)
  local World,G,X=require 'world',require 'game',require 'data'
  local do_=M.do_
  local L,T=P.lairs,P.towns
  M.first.drakes_take=-9
  function do_.drakes_take(f) L.take(f.lair) end
  function do_.drakes_wire() T.call() end
  function W.visit(m)
    local h=G.hero
    local f=h.flags
    local t={}
    if not f.drakes_met then
      f.drakes_met=true
      t[1]='You walk like somebody who wants to meet a dragon. Listen first.'
      for _,s in ipairs(W.lesson) do t[#t+1]=s end
      t[#t+1]='Bring one down, of each kind, and I pay you. Come back when you want to know where they are.'
      G.open('say',{who=m.name,text=t}) return true
    end
    local gold,names=0,{}
    for _,id in ipairs(P.rows.kinds) do
      if f['drakes_slew_'..id] and not f['drakes_paid_'..id] then f['drakes_paid_'..id]=true gold=gold+W.pay[id] names[#names+1]=X.creatures[id].name end
    end
    if gold>0 then
      h.gold=h.gold+gold
      G.sound('coin') G.say('Brenna pays you '..gold..' gold.',GOLD)
      t[1]=#names==1 and names[1]..'. I see it on your boots. Here is your gold.' or 'You were busy. '..table.concat(names,', ')..'. Here is your gold.'
      if f.drakes_slew_eldorm and not f.drakes_end then f.drakes_end=true t[#t+1]='Eldorm.' t[#t+1]='Give me a moment.' t[#t+1]='My brothers are paid now. Thank you.' end
    end
    -- The next kind that the hero has not met.
    local n
    for _,id in ipairs(order) do if not f['drakes_slew_'..id] and not f['drakes_told_'..id] then n=id break end end
    if not n and gold==0 then
      local open={}
      for _,id in ipairs(order) do if not f['drakes_slew_'..id] then open[#open+1]=id end end
      if #open==0 then G.open('say',{who=m.name,text={'All kinds. I have nothing more to teach, so tell me something. Which one was the most beautiful?'}}) return true end
      n=open[floor(G.clock/60)%#open+1]
    end
    if n then
      f['drakes_told_'..n]=true
      t[#t+1]=teach[n]
      if n=='eldorm' then t[#t+1]='A dragon sleeps with one ear open. Sneak, take one step on the gold and wait. A thief lives longer than a fighter there.' end
    end
    if #t==0 then return false end
    G.open('say',{who=m.name,text=t})
    return true
  end
  local talk=do_.talk
  do_.talk=function(f)
    local m,h=f.mob,G.hero
    if m.npc and m.npc.role=='dragon_teacher' and not m.pet and not h.shade then
      local letter=false
      for _,q in ipairs(h.quests) do if q.kind=='deliver' and q.to==m.npc.name and G.count('letter')>0 then letter=true end end
      if not letter then
        G.face(m,h.x,h.y) m.ai=5 m.wx=nil
        if W.visit(m) then return end
      end
    end
    return talk(f)
  end
end

-- What a victory leaves, and the names of the slain for the book.
function W.game(G)
  local X=require 'data'
  G.on('kill',function(m,_,mine)
    if not m.def.dragon or not mine then return end
    local h=G.hero
    h.flags['drakes_slew_'..m.mob]=true
    if m.mob=='eldorm' then G.say('The Ash Wall is quiet. For the first time in 300 years, it is only a wall.',GOLD) end
  end)
  local loot=G.lootOf
  if loot then
    G.lootOf=function(m,...)
      local l=loot(m,...)
      if m.mob=='eldorm' and not G.hero.flags.drakes_egg then
        G.hero.flags.drakes_egg=true
        table.insert(l,1,G.item('dragon_egg'))
      end
      return l
    end
  end
end

-- The signs on the map for the places that the teacher named.
function W.ui(U,kit,P)
  local World,G=require 'world',require 'game'
  -- The scale of the steed beside the other signs. It is dim while the drake draws a new breath, and its bar shows how much is left.
  if U.signs then
    local X=require 'data'
    local scales={fire=X.items.scale.icon,frost=X.items.frost_scale.icon,storm=X.items.squall_scale.icon,venom=X.items.bog_scale.icon}
    local colors={fire='ff9a4a',frost='a8e4ff',storm='ffe27a',venom='b8e060'}
    local sign={c='ff9a4a'}
    function sign.of(h)
      local row=h.wings and h.mount and X.mounts[h.mount]
      local kind=row and row.fly and row.fly.kind
      if not kind then return end
      sign.icon,sign.c=scales[kind],colors[kind]
      local left=(h.fireT or 0)-G.time
      if left<=0 then return 1 end
      return 1-left/P.riders.WAIT,true
    end
    U.signs[#U.signs+1]=sign
  end
  local goals=U.goals
  if not goals then return end
  local names={white_elder='The bed of Vetra',eldorm='The bed of Eldorm'}
  function U.goals(...)
    local l=goals(...)
    local h=G.hero
    local f=h.flags or {}
    local function add(x,y,name) if World.together(x,y,h.x,h.y) then l[#l+1]={x=x,y=y,name=name,c='ffa45c'} end end
    for i=1,#P.lairs.rows do
      local q=P.lairs.rows[i]
      if names[q.k] and f['drakes_told_'..q.k] and not f['drakes_slew_'..q.k] then add(q.x,q.y,names[q.k]) end
    end
    local w=P.towns.wire()
    if w and f.drakes_told_squall_drake and not (h.steeds or {}).squall_drake and not f.drakes_slew_squall_drake then add(w.x,w.y,'The copper wire') end
    return l
  end
end
return W

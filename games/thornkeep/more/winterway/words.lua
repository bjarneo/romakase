-- What the people say about The Winterway, what the two peoples say, the shops, the board jobs, the journal and the page in the Book of Deeds.
local C=require 'more.winterway.core'
local N={}
local people={silk_drone='silk',silk_blade='silk',coil_spear='coil',coil_seer='coil'}
local min,max,floor=math.min,math.max,math.floor
local GOLD,GOOD,BAD=C.GOLD,C.GOOD,C.BAD
local talk={
  winter_silk={'Silk, thread, rope. Two legs or eight, the price is the same.','We made a tent from one thread once. It took a year, and a snake sat on it.','Do not touch the red cloth. The red cloth is for her.','A fly told me that joke. Then I ate the fly.'},
  winter_silk_heal={'Hold still. Six needles work faster than one.','I sewed a drone together last week. He walks in circles now, but he walks.'},
  winter_coil={'Skins, bottles, stones. All warm.','We sell the skin and the old teeth when we are done with them. Why do you not do that?','Stand on the warm stones. Your feet look cold. All two of them.','The Coil Mother hears each step on the bridge. Yours too.'},
  winter_coil_heal={'Poison and medicine come from the same tooth. Trust me with the number.','Drink this. It tastes like the bath of my uncle.'},
  winter_market={'Two days ago they fought here. Today they fight about the price of thread.','I sold a hat to a snake. It slides off each time, and he buys a new one.','The bridge holds. The peace holds too, on most days.'},
  winter_guest={'My people say that yours are not so bad. I say wait.','He has no legs, and he dances better than I do.','She has eight legs and steps on my tail with each one.'}}
N.talk=talk
local rumours={'A road goes below the mountains, from a copper door in Copper Pass to an ice door in Frostmark. Two peoples fight for it.',
  'Ten victories against one side of The Winterway, and the other side lets you walk. Until the second sunrise, no longer.',
  'The spider people say that the snakes stole an egg. The snake people say that the spiders stole it.',
  'Behind the waterfall below The Long Bridge something looks at you. It drinks your spells. Stand behind a pillar.',
  'An old queen below the mountains has a warm stone that always wants to go down.'}
N.rumours=rumours
local town={
  miner={'We dug into the old mine at the copper door. The stones there get up when you run past them. So walk slowly.','I saw a snake with a spear and a spider with a sword. I went home and slept for two days.'},
  guard={'The ice door in Frostmark opens to a road. It is faster than the pass, and it kills more people.','A thing of ice melts beside a fire. Remember where the braziers stand.'},
  adventurer={'A thing of fire bursts when it falls. My eyebrows were there.','Stand beside the copper rod, wait for the bolt, and step away. The storm hits its own foot.','I hid behind a pillar for an hour, and the Eye still looked at the pillar.'},
  smith={'Copper draws the storm. Below the mountains, somebody put up rods for that.'}}

function N.data(X)
  local T=X.talk
  local function more(role,l) T[role]=T[role] or {} for _,s in ipairs(l) do T[role][#T[role]+1]=s end end
  for role,l in pairs(talk) do more(role,l) end
  for role,l in pairs(town) do if T[role] then more(role,l) end end
  for _,s in ipairs(rumours) do X.rumours[#X.rumours+1]=s end
  local function shop(role,q) for i=#q.sell,1,-1 do if not X.items[q.sell[i]] then table.remove(q.sell,i) end end q.buy,q.teach=q.buy or {},q.teach or {} X.shops[role]=q end
  shop('winter_silk',{sell={'silk','fabric','cloak','arrow','longbow','bandage','lockpick'},buy={'good','jewel','ammo','armor'},teach={'archery','carpentry'}})
  shop('winter_silk_heal',{sell={'bandage','heal_potion','cure_potion','vigor_potion'},buy={'use','good'},teach={'healing'},heals=true})
  shop('winter_coil',{sell={'coil_fang','venom_flask','heal_potion','mana_potion','cure_potion','spear','moonbell','redcap','scale'},buy={'good','jewel','use','weapon'},teach={'alchemy','spears'}})
  shop('winter_coil_heal',{sell={'bandage','heal_potion','cure_potion','vigor_potion'},buy={'use','good'},teach={'healing'},heals=true})
  shop('winter_market',{sell={'bread','roast','berry_pie','ale','arrow','bandage','frost_ore','copper_ore'},buy={'good','jewel','weapon','armor','tool'}})
  -- A shade gets his life back from a healer of the road too.
  X.roles=X.roles or {}
  X.roles.winter_silk_heal,X.roles.winter_coil_heal='heal','heal'
  X.book=X.book or {}
  local function flag(k) return function(h) local f=h.flags return f and f['winterway_'..k] and true or false end end
  local function ended(k) return function(h) local f=h.flags return f and f.winterway_end==k or false end end
  X.book[#X.book+1]={id='winterway',name='The Winterway',rows={
    {id='winter_road',name='Through the mountains',icon='i_map',text='Walk from the copper door to the ice door.',have=flag 'through'},
    {id='winter_silk',name='The story of the spiders',look='silk_matron',text='The Silk Matron tells why her people fight.',have=flag 'trust_silk'},
    {id='winter_coil',name='The story of the snakes',look='coil_mother',text='The Coil Mother tells why her people fight.',have=flag 'trust_coil'},
    {id='winter_egg',name='The First Egg',icon='i_first_egg',text='Something behind the waterfall guards a nest.',have=flag 'egg'},
    {id='winter_ember',name='The Second Ember',icon='i_ember_2',text='A queen of The Winterway keeps it.',have=flag 'ember'},
    {id='winter_peace',name='A market on the bridge',look='deep_eye',text='One war below the mountains has a third way out.',have=ended 'peace'}}}
end

-- The board jobs -----------------------------------------------------------------------------
-- Copperholt and Whitepike offer one job after the other, besides their five jobs of the day. The last one also gives a weapon.
local chains={
  [2]={key='jobs_copper',gift='silk_bow',{kind='hunt',mob='silk_drone',n=5,gold=150,level=1,title='Hooks in the old mine',text='Spider people with nets walk through the old mine behind the copper door. Kill 5 Silk Drones.'},
    {kind='bring',item='coil_fang',n=3,gold=240,title='Teeth for the apothecary',text='A tooth of the snake people holds more medicine than a garden. Bring 3 Coil Fangs from The Winterway.'},
    {kind='hunt',mob='silk_blade',n=4,gold=420,level=2,title='Four swords fewer',text='The Silk Blades cut our rope at the copper door each night. Kill 4 of them. A hunter left us a bow of the spider people, and it is yours then.'}},
  [4]={key='jobs_ice',gift='fang_spear',{kind='hunt',mob='coil_spear',n=4,gold=190,level=5,title='Tracks without feet',text='Something with a spear and no feet comes out of the ice door. Kill 4 Coil Spears.'},
    {kind='bring',item='spirit_core',n=2,gold=260,title='Two cores for the well',text='Our well freezes. A Spirit Core keeps it open for a winter. Bring 2 from the spirits of The Winterway.'},
    {kind='hunt',mob='deep_eye',n=3,gold=460,level=3,title='The eyes behind the water',text='Three Deep Eyes live behind the waterfall of The Long Bridge. Our scouts come back without a thought. Kill 3 Deep Eyes. A spear of the snake people is the reward.'}}}
N.chains=chains
function N.deeds(M)
  local G,X=C.G,C.X
  local offers={}
  local old=M.jobs
  -- A town does not pay for the death of friends. After a victory or the peace, the jobs against such a people are gone.
  local function void(job) local k=job.kind=='hunt' and people[job.mob] local e=C.flag 'end' return k and (e==k or e=='peace') end
  function M.jobs(t)
    local list=old(t)
    local chain=chains[t]
    if not chain then return list end
    local h=G.hero
    local n=(C.flag(chain.key) or 0)+1
    while chain[n] and void(chain[n]) do n=n+1 end
    local job=chain[n]
    if not job then return list end
    for _,q in ipairs(h.quests) do if q.winter==chain.key then return list end end
    local offer=offers[t]
    if not offer or offer.winterN~=n or offer.taken then
      offer={town=t,winter=chain.key,winterN=n,have=0}
      for k,v in pairs(job) do offer[k]=v end
      offer.level=nil
      if job.level then
        local o=C.P.levels[job.level]
        local p=job.mob=='deep_eye' and C.P.nest or {o[1]+32,o[2]+32}
        offer.x,offer.y,offer.place=p[1],p[2],C.row.levels[job.level].title
      end
      offers[t]=offer
    end
    local all={offer}
    for _,q in ipairs(list) do all[#all+1]=q end
    return all
  end
  G.on('new',function() for t in pairs(offers) do offers[t]=nil end end)
  G.on('load',function() for t in pairs(offers) do offers[t]=nil end end)
  -- The hunt that the hero carries counts as done when the war ends, because nobody has to fear this people any more.
  G.on('winterway',function()
    for _,q in ipairs(G.hero.quests) do if q.winter and void(q) and q.have<q.n then q.have=q.n G.say(q.title..': the war is over, and the job is done.',GOLD) end end
  end)
  G.on('job',function(q)
    if not q.winter then return end
    for _,chain in pairs(chains) do if chain.key==q.winter then
      C.set(chain.key,max(C.flag(chain.key) or 0,q.winterN or 1))
      if (q.winterN or 1)>=#chain then
        C.hand(G.item(chain.gift)) G.sound('triumph')
      end
    end end
  end)
  -- The first way through from door to door, and one line for each level at the first visit.
  local lines={'Copper runs in green lines through the rock. Somebody kept this gate for a long time.','Silk hangs from wall to wall. Eight legs tap on stone.',
    'The Long Bridge. Water falls into the dark, and iron rings on it.','Warm air. The walls are full of snakes, and one of them moves.','Your breath turns white. The gate behind the ice leads to Frostmark.'}
  G.on('visit',function()
    local h=G.hero
    local l=C.level(h)
    local f=h.flags or {}
    if l then
      local k='winterway_seen'
      local seen=type(f[k])=='string' and f[k] or ''
      if not seen:find(tostring(l),1,true) then f[k]=seen..l h.flags=f G.say(lines[l],'d8d0e8') end
      N.last=l
    elseif h.y<C.D.LAND and N.last then
      -- He walked from one door to the other.
      local b=N.last==1 and 1 or N.last==5 and 2 or 0
      local from=C.flag 'from' or 0
      if b>0 and from>0 and from~=b and not f.winterway_through then f.winterway_through=true G.say('You walked through the mountains, from door to door.',GOLD) G.sound('rank') h.fame=h.fame+15 end
      N.last=nil C.set('from',nil)
    end
    -- The save keeps the door, so a player can stop in the middle of the road.
    if l and not C.flag 'from' then C.set('from',l==1 and 1 or l==5 and 2 or 0) end
  end)
end
function N.fresh() N.last=nil end

-- The journal ------------------------------------------------------------------------------------
function N.tasks()
  local l={}
  local P=C.P
  local function add(done,text,p,name) l[#l+1]={done=done,text=text,x=p and p[1],y=p and p[2],name=name} end
  local e=C.flag 'end'
  local s,c=C.flag 'trust_silk',C.flag 'trust_coil'
  if e=='peace' then return l end
  if e then
    if not C.flag('gift_'..e) and C.calm(e) then add(true,'The queen of the '..C.names[e]..' waits for you.',P[e].queen,C.camps[e]) end
    return l
  end
  if C.G.count 'first_egg'>0 then
    if s and c then add(true,'Bring the first egg to one of the two queens.',P.silk.queen,'The Silk Matron') add(true,C.calm 'silk' and C.calm 'coil' and 'Nobody attacks you while you carry it.' or 'The egg does not protect a murderer.',P.coil.queen,'The Coil Mother')
    else add(false,'You carry the first egg. '..(not s and not c and 'Two queens want it.' or 'Hear the story of the '..C.names[s and 'coil' or 'silk']..' too.')) end
  elseif s and c then add(false,'Both queens lost the same egg. Look behind the waterfall of The Long Bridge.',P.nest,'Behind the waterfall') end
  for _,k in ipairs{'silk','coil'} do
    if C.mood(k)=='truce' and not C.flag('trust_'..k) then add(true,'Speak with the queen of the '..C.names[k]..' before the second sunrise.',P[k].queen,C.camps[k]) end
  end
  return l
end
function N.page()
  local white,dim='f0e8f8','a89cc0'
  local G=C.G
  local l={{'The Winterway',GOLD}}
  for _,t in ipairs(N.tasks()) do l[#l+1]={t.text,t.done and GOOD or white} end
  local e=C.flag 'end'
  if e=='peace' then l[#l+1]={'Both peoples share the road, and a market stands on the bridge.',GOOD}
  elseif e then l[#l+1]={'The '..C.names[e]..' won the war and hold the road.',C.tone[e]}
  else
    for _,k in ipairs{'silk','coil'} do
      local t=C.flag('truce_'..k) or 0
      if t>G.clock then l[#l+1]={('The %s let you walk for %d more hours.'):format(C.names[k],math.ceil((t-G.clock)/60)),C.tone[k]}
      else l[#l+1]={('%d of %d victories for the %s.'):format(C.rep()[k] or 0,C.WINS,C.names[k]),dim} end
    end
  end
  for _,k in ipairs{'silk','coil'} do
    local t=C.flag('grudge_'..k) or 0
    if t>G.clock then l[#l+1]={('The %s hunt you for %d more hours.'):format(C.names[k],math.ceil((t-G.clock)/60)),BAD} end
  end
  if C.flag 'gaze' then l[#l+1]={'Deep Eye: a pillar stops its gaze.','c8a0ff'} end
  if C.flag 'rod' then l[#l+1]={'Storm Spirit: a copper rod takes its bolt.','c8a0ff'} end
  if C.flag 'burst' then l[#l+1]={'Ember Spirit: it bursts after its fall.','c8a0ff'} end
  return l
end
function N.ui(U)
  local menu,goals=U.make.menu,U.goals
  if menu then U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and C.flag 'seen' then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The Winterway',winterway=N.page,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.winterway then return r.winterway() end return detail(r) end
    return w
  end end
  if goals then function U.goals()
    local l,h=goals(),C.G.hero
    for _,t in ipairs(N.tasks()) do
      local x,y=t.x,t.y
      if x and not C.World.together(x,y,h.x,h.y) then if h.y>=C.D.LAND then x=nil else x,y=C.World.door(x,y) end end
      if x then l[#l+1]={x=x,y=y,name=t.name,c=t.done and GOOD or 'ffb060'} end
    end
    return l
  end end
end
return N

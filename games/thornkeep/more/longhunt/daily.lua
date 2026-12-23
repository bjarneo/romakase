-- The daily hunt: each notice board offers one job for a rare creature or a great foe on each day of the realm. Two towns on the same day
-- ask for different foes, as long as there are enough. The job has the kind hunt, so older versions of a save can read it.
-- The job keeps a mark on the map. The mark follows when a rare creature takes another place.
local V={}
local floor,max,min=math.floor,math.max,math.min
local C=require 'more.longhunt.core'
V.pay={}                 -- The gold for each foe.
-- The danger of a region against the danger of the town. A great foe counts one more. A small town does not send a new hero to a dragon.
local reach={['Briar Vale']=1,['Gull Shore']=1,Alvey=1,['Copper Pass']=2,['Elder Weald']=2,['Lantern Isles']=2,['Pearl Cay']=2,Frostmark=3,['Night Fen']=3,['Amber Reach']=3,['Ash Wall']=4,['The Blight']=5,['Sunder Isle']=5}
-- An isle needs a boat, so only the towns of these lands ask for a hunt there.
local isles={['Lantern Isles']=true,['Pearl Cay']=true,['Sunder Isle']=true}
local coast={['Gull Shore']=true,['Amber Reach']=true,['Night Fen']=true,['Lantern Mire']=true,['Ash Wall']=true}
local G,X,World
local order
function V.place(id)
  local rare=C.pack.part 'rares'.of[id]
  if rare then
    if id=='pale_knight' then local s=V.knight() if s then return s.x,s.y end return end
    local q=C.spot(id)
    if q then return q[1]+.5,q[2]+.5 end
    return
  end
  local great=C.pack.part 'great'.of[id]
  local a=great and C.places.arenas[great.arena]
  if a then return a.x,a.y end
end
-- The foes that a board can offer today. A foe that rests is not on the list, so each job can be done on its day.
function V.foes(t)
  local town=World.places.towns[t]
  local own=C.land(town.x,town.y)
  -- A hero who comes to the isle of Alvey is no new hero.
  local d=own=='Alvey' and 3 or reach[own] or 3
  local l={}
  for _,q in ipairs(order) do
    local r=(reach[q.region] or 3)+(q.great and 1 or 0)
    local far=q.region=='Alvey' and own~='Alvey' or own=='Alvey' and q.region~='Alvey' and q.region~='Frostmark' or isles[q.region] and not coast[own]
    if r<=max(2,d+1) and not far and C.back(q.id)<=0 and V.place(q.id) then l[#l+1]=q end
  end
  return l
end
function V.offer(t)
  local l=V.foes(t)
  if #l==0 then return end
  local q=l[(C.day()*5+t*3)%#l+1]
  local c=X.creatures[q.id]
  local x,y=V.place(q.id)
  local gold=V.pay[q.id] or 200
  return {kind='hunt',town=t,have=0,mob=q.id,n=1,gold=gold,daily=C.day(),longhunt=true,title='Hunt of the day: '..c.name,x=x,y=y,place=q.region,
    text=(q.great and 'People of the region help you. ' or '')..(C.pack.words and C.pack.words.clue(q.id) or q.region..'.')..' Your map shows the place.'}
end
function V.game(g,kit,P)
  G,X,World=g,require 'data',require 'world'
  order={}
  for _,q in ipairs(P.part 'rares'.list) do order[#order+1]=q end
  for _,q in ipairs(P.part 'great'.list) do q.great=true order[#order+1]=q end
  for _,q in ipairs(order) do local c=X.creatures[q.id] V.pay[q.id]=floor(((c.xp or 100)*1.35+70)/10+.5)*10 end
  -- The Pale Knight rides in each third night. The board offers him on the day before this night. more/steeds.lua has the rule.
  local rides={}
  for _,s in ipairs(World.places.spawns) do if s.k=='pale_knight' then rides[#rides+1]=s end end
  function V.knight() local n=C.day()+1 return n%3==0 and rides[1] and rides[floor(n/3)%#rides+1] or nil end
  local t=0
  G.on('update',function(dt)
    t=t-dt
    if t>0 then return end
    t=3
    for _,q in ipairs(G.hero.quests) do if q.longhunt and q.have<q.n then local x,y=V.place(q.mob) if x then q.x,q.y=x,y end end end
  end)
end
function V.deeds(M,kit)
  local jobs,offers=M.jobs,{}
  for _,name in ipairs{'reset','new','load'} do G.on(name,function() offers={} end) end
  function M.jobs(t,...)
    local l=jobs(t,...)
    if not l then return l end
    -- The board keeps its offer for the whole day, also after the hero took it.
    -- When the hero defeats the foe without the job, another foe takes its place.
    for i=#l,1,-1 do local q=l[i] if q.longhunt then if q.taken or C.back(q.mob)<=0 then return l end table.remove(l,i) offers[t]=nil end end
    local day=C.day()
    for _,q in ipairs(G.hero.quests) do if q.longhunt and q.town==t and q.daily==day then return l end end
    if C.state().hunts[t..'']==day then return l end
    -- Another pack can return a new list each time, so the offer of the day has a place of its own.
    local q=offers[t]
    if not q or q.daily~=day or q.taken or C.back(q.mob)>0 then q=V.offer(t) offers[t]=q end
    -- The five plain jobs of a board stand at the end. The jobs of a story stand before the hunt.
    if q then table.insert(l,max(1,#l-4),q) end
    return l
  end
  local accept=M.accept
  function M.accept(q,...)
    local had=q.taken
    local r=accept(q,...)
    if q.longhunt and q.taken and not had then C.state().hunts[q.town..'']=q.daily end
    return r
  end
end
return V

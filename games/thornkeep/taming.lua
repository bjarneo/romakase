-- Taming: the beast that kneels, the chance of a try, and the places that the pets take. This module draws nothing.
--
-- A beast that the hero can tame kneels when its health falls below 40 percent. Nobody fights it then.
--   m.yield    The seconds until it stands up. m.bowed is this number at the start, and m.bowedAt is the time of the start.
--   m.meek     The seconds in which a beast that the hero let go stays calm.
--   m.defied   The hero struck it while it knelt. It fights to the end now.
--   m.free     It accepts each hero without a skill, such as the mount of a rider that fell. Its row can have texts for this:
--              accept for button A, greets for the words of the hero, and accepts for the journal.
--   m.leaves   It goes away for good. The value is true, or the time at which it is gone. With m.fades it turns into light.
--   Moment: kneel(m).
-- hero.tries[mob] counts the tries without success for a kind. The 12th try is certain.
local World,X=require 'world',require 'data'
local floor,min,max=math.floor,math.min,math.max
return function(G,kit)
local dist,clamp,face,walk=kit.dist,kit.clamp,kit.face,kit.walk
local KNEEL,LEAST,CERTAIN=12,.1,12
local GATE=14              -- The hero can try to tame a beast when his skill is at most this far below its value.
local LEARNED=10           -- No beast of a fight kneels before a hero with less Taming, so a warrior hunts as before.
G.PLACES=3                 -- The places for pets beside the hero.

-- Places ---------------------------------------------------------------------------
-- A small beast takes one place. The field places of its row gives another number.
function G.placesOf(mob) return X.creatures[mob].places or 1 end
function G.placesUsed()
  local n=0
  for _,p in ipairs(G.hero.pets) do n=n+(X.creatures[p.mob] and G.placesOf(p.mob) or 1) end
  return n
end
function G.hasPlace(mob) return G.placesUsed()+G.placesOf(mob)<=G.PLACES end
-- A beast that can carry a rider needs no place, when the hero has no steed of its kind.
function G.canKeep(mob) return X.creatures[mob].ride and not G.hero.steeds[mob] or G.hasPlace(mob) end
-- What the player reads when there is no room.
function G.noPlace(mob)
  local n,free=G.placesOf(mob),max(0,G.PLACES-G.placesUsed())
  return ('A %s needs %d %s beside you, and %s.'):format(X.creatures[mob].name,n,n==1 and 'place' or 'places',free==0 and 'all 3 are taken' or free==1 and 'only 1 is free' or 'only '..free..' are free')
end

-- The chance ----------------------------------------------------------------------------
function G.canTame(mob) return G.hero.skills.taming>=X.creatures[mob].tame-GATE end
function G.tameChance(mob)
  local h=G.hero
  if (h.tries[mob] or 0)>=CERTAIN-1 then return 1 end
  return clamp(.16+(h.skills.taming+(h.worn and h.worn.calm or 0)-X.creatures[mob].tame)*.016,LEAST,1)
end
local texts={}
-- The word on button A. It shows the chance, so the player can choose the moment.
function G.tameLabel(m)
  if m.free then return m.def.accept or 'Take the reins' end
  if not G.canTame(m.mob) then return 'Tame' end
  local n=floor(G.tameChance(m.mob)*100+.5)
  if not texts[n] then texts[n]=n>=100 and 'Tame, certain' or 'Tame, '..n..' percent' end
  return texts[n]
end

-- The kneel -----------------------------------------------------------------------------------
-- Tell if the hero can have the beast m now. The player can switch the kneel off in the window of the pets.
local function wants(m)
  local h,c=G.hero,m.def
  return c.tame and (c.ride or c.side=='foe' or c.side=='hunter') and h.skills.taming>=LEARNED and not h.flags.steeds_hunter and not (m.pet or m.npc or m.champion or m.boss or c.lord or m.summon or m.defied) and h.hp>0 and not h.shade and not h.boat
    and dist(m,h)<14 and World.together(m.x,m.y,h.x,h.y) and G.canTame(m.mob) and G.canKeep(m.mob)
end
local calm={up=24,life=.9,fall=-6,size=2}
-- Make a beast kneel for a time. The land and the hero forget the fight with it.
function G.bow(m,time)
  local h=G.hero
  m.yield,m.bowed,m.bowedAt,m.waited=time or KNEEL,time or KNEEL,G.time,0
  m.target,m.angry,m.angryT,m.wind,m.volley,m.hunt,m.alert,m.hail,m.homeT,m.fear=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil
  m.poison,m.poisonT,m.bleed,m.bleedT,m.sunder,m.sunderT,m.stun,m.slow,m.root=nil,0,nil,nil,nil,nil,0,0,0
  m.back,m.meek=nil,nil
  if m.deed then for _,q in ipairs(m.deed.marks) do G.unmark(q) end end
  -- A spell that is on its way to the lips does not go out. An arrow in the air flies past.
  if h.casting and h.casting.spell.aim=='foe' and G.target==m then h.casting=nil end
  if G.target==m then G.target=nil end
  for _,s in ipairs(G.shots) do if s.target==m then s.target=nil end end
  for _,q in ipairs(G.mobs) do if q.target==m then q.target=nil q.wind=nil end if q.angry==m then q.angry=nil end end
  G.tell('kneel',m)
end
-- G.hurt asks this when the health of a beast is below 40 percent. Return true when the beast kneels.
-- A blow that would kill it from full strength leaves it alive one time, so a strong hero can tame a weak beast.
function G.yields(m,source)
  if m.yield then return true end
  local ours=source==G.hero or source and (source.pet or source.follow) or m.tagged and G.time-m.tagged<12
  if not ours or not wants(m) or m.hp<=0 and m.spared then return false end
  m.hp=max(m.hp,m.max*.05,1)
  m.spared=true
  G.bow(m)
  G.voice(m,'hurt',.8,true)
  G.burst(m.x,m.y,m.z+14,10,190,240,150,.9,calm)
  G.word(m,'It kneels','b6f08a')
  local h=G.hero
  if (h.kneelT or 0)<=G.time then
    h.kneelT=G.time+45
    G.say('The '..m.def.name..' kneels. Press '..G.key('a')..' beside it to tame it, or hold '..G.key('a')..' to strike.','ffda48')
  end
  return true
end
-- The end of a kneel without a friend. The beast has rested, and it wants no more of this fight.
local function rise(m)
  m.yield,m.hold,m.spared=nil,nil,nil
  m.hp=max(m.hp,m.max*.55)
  m.meek,m.fear=60,1.4
  if m.free then m.leaves=true end
end
G.rise=rise
local spark={up=30,life=1,fall=-10,size=2}
-- One step of a creature that leaves. It runs from the hero, and nobody sees it again.
function G.depart(m,dt)
  local h=G.hero
  if m.leaves==true then m.leaves,m.side,m.meek=G.time+(m.fades and 1.6 or 5),'calm',nil m.target,m.wind,m.wx,m.angry=nil,nil,nil,nil end
  local left,d=m.leaves-G.time,dist(m,h)
  walk(m,m.x-h.x,m.y-h.y,m.def.speed*1.1,dt)
  if left<.7 then m.alpha=max(0,floor(255*left/.7)) end
  if left<=0 or d>18 then
    if m.fades then G.burst(m.x,m.y,m.z+16,18,226,226,255,1.3,spark) end
    G.drop(m)
    if m.spawner then m.spawner.ready=G.time+m.spawner.t end
    m.dead=true
  end
end
-- A blow of the hero ends the calm.
function G.defy(m)
  if m.yield then
    m.yield,m.hold,m.defied=nil,nil,true
    G.word(m,'Defied','ff8a6a')
  end
  m.meek=nil
end
-- Tell if another foe fights near the hero. The beast waits longer then.
local function busy(m)
  local h=G.hero
  for _,q in ipairs(G.mobs) do
    if q~=m and q.target and not q.pet and not q.npc and (q.target==h or q.target.pet) and dist(q,h)<8 then return true end
  end
  return false
end
-- One step of a beast that kneels. G.updateMob calls it. Return false while the beast is still in the air.
function G.kneel(m,dt)
  if m.deed and m.deed.from and not m.deed.done then return false end
  if m.deed then G.stopDeed(m) end
  local h=G.hero
  if not m.hold then m.hold,m.pose,m.poseId='kneel',0,nil end
  local d=dist(m,h)
  -- A hero in the air needs a wide turn before he lands beside it.
  if h.shade or h.boat or h.hp<=0 or d>(h.wings and 34 or 16) or not World.together(m.x,m.y,h.x,h.y) then rise(m) return true end
  if d>.4 and not m.free then face(m,h.x,h.y) end
  if m.waited<28 and busy(m) then m.waited=m.waited+dt return true end
  m.yield=m.yield-dt
  -- A try that has begun ends first.
  if m.yield<=0 then
    if h.gather and h.gather.beast==m then m.yield=.01 else
      rise(m)
      if d<10 then G.say('The '..m.def.name..' stands up and goes its way.') end
    end
  end
  return true
end
-- A press of button A beside a beast that kneels tames it. The hero strikes on only when the button stays down for a moment.
-- h.insist runs from 0 to 1 for the picture. Return true when the button needs nothing more.
local HOLD=1.1
-- True while the button stays down beside a beast that kneels, and the hero can still choose to strike.
function G.insists() local h=G.hero return h.insist and G.time-(h.insistT or 0)<.2 or false end
function G.insist(held)
  local h=G.hero
  if not held then h.pressT=G.time end
  h.insist=nil
  if h.shade or h.boat then return false end
  local f=G.focus
  local m=f and f.kind=='tame' and f.mob.yield and f.mob or nil
  if not f then
    -- A bow reaches a beast that kneels far away.
    local reach,best=X.items[G.weapon().id].reach+.6,1e9
    for _,q in ipairs(G.mobs) do
      if q.yield and not q.dead then
        local d=dist(q,h)-(q.wide or 0)
        if d<max(3,reach) and d<best and World.sight(h.x,h.y,q.x,q.y) then best,m=d,q end
      end
    end
  end
  if not m then return false end
  if not held then
    if f then return false end
    G.say('Go to the '..m.def.name..' and press '..G.key('a')..' to tame it. Hold '..G.key('a')..' to strike.') G.sound('move')
    return true
  end
  -- The button of the last blow is still down.
  if (h.pressT or 0)<m.bowedAt+.3 or (h.pressT or 0)>G.time then return true end
  h.insist,h.insistT=min(1,(G.time-h.pressT)/HOLD),G.time
  if h.insist>=1 and h.cool<=0 and not h.rollX and (h.stun or 0)<=0 then
    h.pressT,h.insist=1e9,nil
    h.gather,h.mean,G.target=nil,true,nil
    G.attack()
    h.mean=nil
  end
  return true
end

-- Friends ----------------------------------------------------------------------------------------
-- The name of a beast that follows the hero. A Wild Horse is only a Horse then.
function G.tameName(mob) local c=X.creatures[mob] return c.ride and X.mounts[c.ride].name or c.name end
-- Give the hero a steed. It goes to hero.steeds, and it is the steed of his choice from now on.
function G.win(mob,name,hp)
  local h=G.hero
  local p=h.steeds[mob]
  if not p then p={mob=mob,name=name or G.tameName(mob),hp=hp} h.steeds[mob]=p end
  h.steed=mob
  G.tell('steed',h,p)
  return p
end
-- The creature m trusts the hero: it becomes a steed or a pet. Return its record.
function G.adopt(m)
  local h,c=G.hero,m.def
  G.drop(m) m.gone,m.spawner=nil,nil
  G.stopDeed(m)
  m.yield,m.hold,m.spared,m.meek,m.fear,m.defied,m.free,m.leaves=nil,nil,nil,nil,nil,nil,nil,nil
  m.hp=max(m.hp,m.max*.5)
  m.side,m.target,m.angry,m.angryT,m.hx,m.hy='ally',nil,nil,nil,m.x,m.y
  local p
  if c.ride and not h.steeds[m.mob] then
    p=G.win(m.mob,nil,m.hp)
    m.steed,m.calm,m.fighter=true,true,nil
  else
    p={mob=m.mob,name=G.tameName(m.mob),hp=m.hp}
    h.pets[#h.pets+1]=p
    m.fighter=true
  end
  m.pet,m.name=p,p.name
  G.saddle(m)
  h.tries[m.mob]=nil
  G.hunted(m)
  return p
end
end

-- Play the fights of Norn without pictures, and count who wins. No player and no rules test loads this file.
-- Run from the repository root:
--   luajit scripts/thornkeep/balance.lua list                   The foes with their places and the kits that fit.
--   luajit scripts/thornkeep/balance.lua fight fafnir 200       200 fights with one foe. The second number is optional.
--   luajit scripts/thornkeep/balance.lua fight fafnir 50 5      The same with the kit 5.
--   luajit scripts/thornkeep/balance.lua tune fafnir 40         Find the factors for health and blows that give the wanted wins.
--   TK_HP=1.3 TK_BLOW=1.5 luajit scripts/thornkeep/balance.lua fight fafnir 50    The same fight with other numbers.
--   luajit scripts/thornkeep/balance.lua blows                  The part of the health that each blow takes from a fitting hero.
--   luajit scripts/thornkeep/balance.lua hour 3 1               The first hour of a new hero: the gate, the first cave, a town outside and a horse.
--                                                              The first number is the seed, the second one the calling.
--   luajit scripts/thornkeep/balance.lua watch fafnir 3         Each second of the fight with the seed 3.
-- One line of fight has the wins, the time of a victory, the health lost, the potions and bandages, and the causes of the defeats.
-- balance/money.lua lists the trades and the gains. Start one process for each foe, at most 4 at the same time.
--
-- The hero is a fair player, and not a perfect one:
--   He sees a new mark after 0.25 to 0.4 seconds. Then he walks out of it, and he rolls when a walk takes too long.
--   He cannot see the normal blow of a foe before it lands. His shield and his armour take it.
--   He binds a wound when he has lost a quarter of his health, and he drinks when he has less than a half.
--   When both are used up, he steps back from the foe until he has health again.
--   He knows the rule of the foe, when the table tricks has a row for it.
--   He makes faults. He does not see one mark in four, because he looks at something else. He looks at his health every 0.7 seconds,
--   and he waits 0.1 to 0.35 seconds between two blows. TK_MISS=0 gives a hero who sees each mark.
package.path='games/thornkeep/?.lua;scripts/?.lua;'..package.path
-- 200 fights need more room for compiled code than LuaJIT gives, and without it they take 3 times as long.
require('jit.opt').start('maxtrace=8000','maxmcode=65536','maxrecord=8000')
local World,D,X=require 'world',require 'defs',require 'data'
local f=assert(io.open('games/thornkeep/world.bin','rb'))
local map=f:read('*a') f:close()
World.load(map)
local G,M=require 'game',require 'deeds'
local Marks=require 'marks'
local P=World.places
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local STEP=1/30
local PLAIN=os.getenv 'TK_TRICKS'=='0'  -- TK_TRICKS=0 gives a hero who does not know the rule of the foe.
local LIMIT=420               -- The seconds after which a fight counts as open.
local MISS=tonumber(os.getenv 'TK_MISS') or .25 -- The part of the marks that the hero does not see.
G.open=function() end
require('more.sails').empty=true

-- The kits ---------------------------------------------------------------------------------
-- What a player has when he reaches a cave of this tier. He bought it, found it or earned it on the way, and it is not the best.
-- skill is the weapon skill, and the others follow it. gear names an item, its metal, its quality and its marks.
local function piece(id,mat,q,marks) return {id=id,mat=mat,q=q,marks=marks} end
local kits={
  {name='new hero',skill=38,shield=32,heal=24,stats={36,21,10},bandage=12,potion=2,
    gear={piece('broadsword','iron'),piece('buckler'),piece('leather'),piece('cap')}},
  {name='second cave',skill=50,shield=44,heal=36,stats={44,27,14},bandage=16,potion=4,
    gear={piece('longsword','iron'),piece('buckler'),piece('ringmail','iron'),piece('helm','iron'),piece('cloak'),piece('gauntlets','iron')}},
  {name='third cave',skill=62,shield=56,heal=46,stats={56,36,20},bandage=18,potion=5,
    gear={piece('longsword','silver',1),piece('kite','iron'),piece('chainmail','iron',1),piece('helm','iron',1),piece('cloak'),piece('gauntlets','iron'),piece('greaves','iron'),piece('warboots','iron'),piece('ring',nil,nil,{hp=10})}},
  {name='fourth cave',skill=74,shield=68,heal=56,stats={70,46,26},bandage=20,potion=6,
    gear={piece('longsword','ember',1),piece('kite','silver',1),piece('plate','iron',1),piece('greathelm','iron',1),piece('cloak',nil,1),piece('gauntlets','silver'),piece('greaves','silver'),piece('warboots','silver'),piece('ring',nil,nil,{hp=15}),piece('charm',nil,nil,{might=4})}},
  {name='last caves',skill=86,shield=80,heal=66,stats={84,60,34},bandage=24,potion=8,
    gear={piece('longsword','ember',2,{dmg=14}),piece('kite','ember',1),piece('plate','ember',1,{hp=12}),piece('greathelm','silver',1),piece('cloak',nil,1,{ward=2}),piece('gauntlets','ember'),piece('greaves','ember'),piece('warboots','ember'),piece('ring',nil,nil,{hp=20}),piece('charm',nil,nil,{might=6})}}
}
local function dress(n)
  local q=kits[n]
  G.new(1,{name='Test'})
  local h=G.hero
  for _,s in ipairs(X.skills) do h.mode[s.id]='hold' end
  h.skills.blades,h.skills.shields,h.skills.healing=q.skill,q.shield,q.heal
  h.base.might,h.base.grace,h.base.wit=q.stats[1],q.stats[2],q.stats[3]
  h.gear={}
  for _,p in ipairs(q.gear) do local marks for k,v in pairs(p.marks or {}) do marks=marks or {} marks[k]=v end h.gear[X.items[p.id].slot]=G.item(p.id,1,{mat=p.mat,q=p.q,marks=marks}) end
  h.pack={} G.give('bandage',q.bandage) G.give('heal_potion',q.potion) G.give('cure_potion',2) G.give('night_potion',1)
  G.recalc()
  h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
  return h
end

-- The foes ----------------------------------------------------------------------------------
-- The kit, and the kind of the foe: early is a boss of an early cave, great a great foe, last one of the last fights, and strong a creature.
-- wins is the part of the fights in percent that a fitting hero should win.
local aim={early={75,95},great={50,80},last={35,65},strong={75,100}}
local foes={
  {'draugr_chief',1,'early'},{'the_stag',2,'early'},{'cinder_maul',2,'early'},{'widow_wind',3,'early'},{'white_pike',3,'early'},
  {'dark_stag',3,'great'},{'minotaur',3,'great'},{'cyclops',3,'great'},{'rime_giant',3,'great'},{'three_troll',3,'great'},{'old_spindle',3,'great'},{'silk_matron',3,'great'},{'coil_mother',3,'great'},
  {'blind_wyrm',3,'great'},{'rime_wyrm',3,'great'},{'centaur_chief',3,'great'},{'scorpion_queen',3,'great'},{'red_tolly',3,'great'},{'widow_captain',3,'great'},{'crocodile_old',3,'great'},{'oni_chief',4,'great'},
  {'ember_fang',4,'great'},{'bell_warden',4,'great'},{'white_elder',4,'great'},{'gloam_wyrm',4,'great'},{'orm',4,'great'},{'fafnir',4,'great'},{'omukade',4,'great'},{'nidhogg',4,'great'},{'hydra',4,'great'},{'eight_serpent',4,'great'},
  {'medusa',4,'great'},{'headless_giant',4,'great'},{'pale_knight',4,'great'},{'tooth_captain',4,'great'},{'pale_captain',4,'great'},{'orla_marr',4,'great'},{'drowned_purser',4,'great'},
  {'balewing',5,'great'},{'grimbrand',5,'great'},{'dragon',5,'great'},{'gloam_lord',5,'great'},{'ash_priest',5,'strong'},{'balewing_old',5,'strong'},
  {'eldorm',5,'last'},{'hollow_king',5,'last'},{'surtar',5,'last'},
  -- Strong creatures. Each one stands alone, or in the number of the third field.
  {'ogre',2,'strong'},{'ettin',2,'strong'},{'troll',2,'strong'},{'golem',2,'strong'},{'treant',2,'strong'},{'widow',3,'strong'},{'lich',4,'strong'},{'drake',4,'strong'},{'frost_drake',4,'strong'},{'daemon',5,'strong'},
  {'gargoyle',3,'strong'},{'draugr',1,'strong'},{'orc_rider',2,'strong'},{'stone_dwarf_guard',4,'strong'},{'stone_dwarf',4,'strong'},{'kappa',3,'strong'},{'ushi_oni',3,'strong'},{'jiangshi',3,'strong'},{'jiangshi_old',4,'strong'},{'karakasa',3,'strong'},
  {'oni_red',4,'strong'},{'oni_blue',4,'strong'},{'penghou',3,'strong'},{'crocodile',4,'strong'},{'giant_frog',4,'strong'},{'winged_tiger',4,'strong'},{'marsh_wyvern',4,'strong'},{'bog_drake',4,'strong'},{'squall_drake',4,'strong'},
  {'gloam_daemon',5,'strong'},{'gloam_seer',5,'strong'},{'rime_fiend',4,'strong'},{'bale_guard',5,'strong'},{'balewing_young',5,'strong'},{'pirate_bosun',3,'strong'},{'sea_captain',4,'strong'},{'dead_mate',4,'strong'},{'wreck_sailor',4,'strong'},
  {'coil_spear',3,'strong'},{'silk_blade',3,'strong'},{'deep_eye',3,'strong'},{'earth_spirit',3,'strong'},{'storm_spirit',3,'strong'},{'ice_spirit',3,'strong'},{'ember_spirit',3,'strong'},{'centaur_spear',3,'strong'},{'hyena_matron',3,'strong'},
  {'sown_captain',3,'strong'},{'rotten_treant',3,'strong'},{'blight_beetle',3,'strong'},{'nightmare',4,'strong'},{'great_wolf',3,'strong'},{'moon_bear',3,'strong'},{'white_bear',3,'strong'},{'rustler',3,'strong'},
  -- Groups that the design names.
  {'wreck_group',4,'strong',list={'wreck_sailor','wreck_sailor','wreck_sailor'}},{'wreck_crowd',4,'strong',list={'wreck_sailor','wreck_sailor','wreck_sailor','wreck_sailor','wreck_sailor'}},
  -- The raid lands without its chief, and here no guard of the town helps. The chief sits on Drum Rock with three of his band.
  {'oni_raid',4,'great',list={'oni_red','oni_blue','oni_red','oni_blue','oni_red'},late=1.9},{'oni_rock',4,'great',list={'oni_chief','oni_red','oni_red','oni_blue'}},
  -- The first cave ends with a lich and the Barrow Chief four tiles beside him.
  -- The first cave ends with a lich. Red Tolly has four rustlers beside him.
  {'barrow',1,'early',list={'lich'}},{'tolly_camp',3,'great',list={'red_tolly','rustler','rustler','rustler','rustler'}},
  {'bridge',3,'great',list={'silk_blade','silk_drone','silk_blade'},late=2.5}
}
local byId={}
for _,q in ipairs(foes) do byId[q[1]]=q end

-- The place of a fight: the lair on the map, or an open field for a foe that comes by itself.
local FIELD={300,300}
-- A place 3 to 7 tiles from a lair with an open way to it.
local function wayTo(s)
  local x,y=s.x+.5,s.y+.5
  for r=7,3,-1 do for a=0,11 do
    local u,v=x+cos(a*pi/6)*r,y+sin(a*pi/6)*r
    if World.clear(u,v,.3) and World.way(u,v,x,y,.3) then return u,v end
  end end
end
local function lairOf(id)
  local best
  for _,s in ipairs(P.spawns) do if s.k==id and (not best or s.lord and not best.lord) then best=s end end
  -- A creature in a dense wood can stand where nobody gets to it. Then another lair of its kind is the place.
  if best and not best.lord and not wayTo(best) then for _,s in ipairs(P.spawns) do if s.k==id and wayTo(s) then return s end end end
  return best
end

-- The bot --------------------------------------------------------------------------------------
local tricks={}
local bot={}
-- The screen direction of a direction on the map.
local function screen(dx,dy) return (dx-dy)*16,(dx+dy)*8 end
local function sight(q,h)
  local at=bot.seen[q]
  if not at then at=G.time+.25+rnd()*.15+(rnd()<MISS and 99 or 0) bot.seen[q]=at end
  return G.time>=at
end
-- The seconds until a mark strikes the place of the hero.
local function left(q,h)
  if q.held and q.t<=0 then
    local far=((h.x-q.x)*q.dx+(h.y-q.y)*q.dy)-(q.run or 0)*q.r
    return far<-.6 and 99 or max(.03,far/12)
  end
  return q.t
end
local danger={}
local function look()
  local h=G.hero
  for i=#danger,1,-1 do danger[i]=nil end
  for _,q in ipairs(G.zones) do
    if not q.mine and not q.out and not q.sky and not q.spent and (q.dmg>0 or q.hit.root or q.hit.stun) and sight(q,h) then danger[#danger+1]=q end
  end
  return danger
end
local PAD=.18
local function free(x,y,pad,soon)
  for i=1,#danger do local q=danger[i] if (not soon or left(q,G.hero)<soon) and Marks.inside(q,x,y,pad or PAD) then return false,q end end
  return true
end
-- Find the shortest way out of the marks. Return a direction and its length, or nil.
local function out(h)
  local best,bx,by=1e9
  for a=0,23 do
    local dx,dy=cos(a*pi/12),sin(a*pi/12)
    for k=1,14 do
      local l=k*.35
      local x,y=h.x+dx*l,h.y+dy*l
      if not World.clear(x,y,.26) then break end
      if free(x,y) then if l<best then best,bx,by=l,dx,dy end break end
    end
  end
  if bx then return bx,by,best end
end
-- A field of steps around the walls to a place. It holds 41 by 41 tiles around the hero.
local R=26
local steps,line={},{}
local function route(h,tx,ty)
  local x0,y0=floor(h.x)-R,floor(h.y)-R
  if bot.routeT and G.time<bot.routeT and bot.gx==floor(tx) and bot.gy==floor(ty) and bot.x0==x0 and bot.y0==y0 then return end
  bot.routeT,bot.gx,bot.gy,bot.x0,bot.y0=G.time+.6,floor(tx),floor(ty),x0,y0
  local n=R*2+1
  for i=0,n*n do steps[i]=nil end
  local a,b=floor(tx)-x0,floor(ty)-y0
  if a<0 or b<0 or a>=n or b>=n then return end
  line[1]=b*n+a steps[line[1]]=0
  local at,count=1,1
  while at<=count do
    local i=line[at] at=at+1
    local x,y=i%n,floor(i/n)
    for k=1,4 do
      local u,v=x+(k==1 and 1 or k==2 and -1 or 0),y+(k==3 and 1 or k==4 and -1 or 0)
      if u>=0 and v>=0 and u<n and v<n then
        local j=v*n+u
        if not steps[j] and World.clear(x0+u+.5,y0+v+.5,.26) then steps[j]=steps[i]+1 count=count+1 line[count]=j end
      end
    end
  end
end
-- The direction to a place, around walls.
local function toward(h,x,y)
  local dx,dy=x-h.x,y-h.y
  local l=sqrt(dx*dx+dy*dy)
  if l<.05 then return 0,0 end
  if l<1.2 or World.way(h.x,h.y,x,y,.26) then return dx/l,dy/l end
  route(h,x,y)
  local n=R*2+1
  local i=(floor(h.y)-bot.y0)*n+floor(h.x)-bot.x0
  -- The hero can stand at the edge of a wall, in a square that is not free.
  local here=steps[i] or 1e9
  local best,bx,by=here
  for v=-1,1 do for u=-1,1 do
    local s=steps[i+v*n+u]
    if s and s<best and (here==1e9 or u==0 or v==0 or steps[i+u] and steps[i+v*n]) then best,bx,by=s,u,v end
  end end
  if not bx then return dx/l,dy/l end
  dx,dy=floor(h.x)+bx+.5-h.x,floor(h.y)+by+.5-h.y
  l=max(.01,sqrt(dx*dx+dy*dy))
  return dx/l,dy/l
end
bot.toward=toward
local function use(id) for _,it in ipairs(G.hero.pack) do if it.id==id then return M.use(it) end end return false end
-- The foe that the hero strikes: the boss, or a smaller one that stands closer.
local function prey(h)
  local best,t=1e9
  for _,m in ipairs(G.mobs) do
    if m==bot.foe and not m.dead and not m.under or not m.dead and not m.pet and not m.npc and not m.under and m.side~='ally' and (m.side=='foe' or m.side=='hunter' or m.angry==h or m.target==h) and (m.def.speed>0 or m.boss) then
      local d=max(0,G.gap(h,m))+(m==bot.foe and -.4 or 0)-(m.max<120 and .8 or 0)+(G.aloft(m) and 6 or 0)
      if d<best then best,t=d,m end
    end
  end
  return t
end
local STAY={0,0}
-- One moment of the player. Return the direction on the map, and act.
local function play(h)
  look()
  local d=X.items[G.weapon().id]
  local m=prey(h)
  bot.at=m
  -- Leave the marks first.
  local safe,first=free(h.x,h.y)
  if not safe then
    for i=1,#danger do local q=danger[i] if Marks.inside(q,h.x,h.y,PAD) and left(q,h)<left(first,h) then first=q end end
    local t=left(first,h)
    local dx,dy,way=out(h)
    if not dx then dx,dy=Marks.out(first,h.x,h.y) way=9 end
    local slow=(h.slow or 0)>0 and .55 or 1
    local cost=14-(h.nimble or 0)
    local walk=4.7*slow*(1-h.slowBy)
    local held=h.root>0
    -- He waits with the roll until the blow is close, because the roll protects him only for a moment.
    if (held or way/walk>t-.03) and h.stam>=cost and not h.rollX and h.stun<=0 then
      if t<.2 or held and t<.5 or way/walk>t and way<2.9 and t<.42 then h.fx,h.fy=dx,dy G.dodge() end
    end
    -- A blow that lands before the mark strikes is worth its time.
    return dx,dy
  end
  local own=not PLAIN and tricks[bot.id]
  -- Wounds.
  if G.time>=(bot.lookT or 0) then bot.lookT,bot.low=G.time+.7,h.hp/h.max end
  local low=bot.low
  if h.poison and G.count('cure_potion')>0 and (h.potionT or 0)<=G.time and h.poison>=3 and low<.8 then use('cure_potion') bot.drinks=bot.drinks+1 end
  if low<.75 and h.hp<h.max*.95 and not h.bandage and G.count('bandage')>0 then if use('bandage') then bot.binds=bot.binds+1 end end
  if low<.5 and (h.potionT or 0)<=G.time and G.count('heal_potion')>0 then if use('heal_potion') then bot.potions=bot.potions+1 end end
  if own and bot.foe and not bot.foe.dead then local a,b=own(h,bot.foe,d) if a then return a,b end end
  -- A foe below the ground hears the steps of the hero and comes.
  if not m then local e=bot.foe if e and not e.dead and G.dist(h,e)>2 then return toward(h,e.x,e.y) end return 0,0 end
  -- The food of the last moment: step back until the bandage works.
  if low<.32 and (h.bandage or G.count('heal_potion')>0) and G.gap(h,m)<4 then
    local l=max(.1,G.dist(h,m))
    local dx,dy=(h.x-m.x)/l,(h.y-m.y)/l
    for a=0,5 do
      local u=(a%2==0 and 1 or -1)*floor((a+1)/2)*.6
      local x,y=dx*cos(u)-dy*sin(u),dx*sin(u)+dy*cos(u)
      if World.clear(h.x+x*1.2,h.y+y*1.2,.26) and free(h.x+x*.8,h.y+y*.8) then return x,y end
    end
  end
  local x,y,_=G.touch(m,h.x,h.y)
  local far=G.gap(h,m)
  -- A great foe goes home and heals when a rock stands between it and the hero. So the hero goes to its home, and they fight there.
  if m.homeT and m.hx and G.dist(h,{x=m.hx,y=m.hy})>1.5 then return toward(h,m.hx,m.hy) end
  if G.aloft(m) then
    -- Nobody reaches it now. Stay away from the place below it.
    if far<3 then local l=max(.1,sqrt((h.x-x)^2+(h.y-y)^2)) return (h.x-x)/l,(h.y-y)/l end
    return 0,0
  end
  if far<=d.reach-.42 then
    G.face(h,x,y)
    if h.cool<=0 and not h.rollX then
      if m.yield then h.mean=true end
      if not bot.readyT then bot.readyT=G.time+.1+rnd()*.25 end
      if G.time>=bot.readyT then G.attack() bot.readyT=nil end
      h.mean=nil
    end
    return 0,0
  end
  local dx,dy=toward(h,x,y)
  -- Do not walk into a mark. Wait at its edge.
  if not free(h.x+dx*.5,h.y+dy*.5) then return 0,0 end
  return dx,dy
end

-- A fight ---------------------------------------------------------------------------------------
local hurts                    -- What the hero took: the sums for each cause, the last cause and the largest parts.
local hurt=G.hurt
function G.hurt(t,amount,source,o)
  if t~=G.hero or not hurts then return hurt(t,amount,source,o) end
  local before=t.hp
  local done=hurt(t,amount,source,o)
  local n=before-t.hp
  if n>0 then
    local deed=source and source.deed
    -- The hit of a mark has a push, a throw or a slow step, also when its deed is over.
    local marked=deed or o and (o.push or o.throw or o.slow)
    local name=(source and (source.mob or source.name) or 'ground or poison')..':'..(o and o.pure and 'pure' or deed and deed.row.id or marked and 'mark' or 'blow')
    hurts.sum[name]=(hurts.sum[name] or 0)+n
    hurts.last,hurts.all=name,hurts.all+n
    local k=marked and 'deed' or 'blow'
    if n/t.max>(hurts[k] or 0) then hurts[k],hurts[k..'By']=n/t.max,name end
  end
  return done
end
-- TK_HARD=.15 tries another number for the blow that makes a bandage slip. TK_HARD=9 takes the rule away.
G.HARD=tonumber(os.getenv 'TK_HARD' or '') or G.HARD
local function clean() G.mobs,G.bodies,G.shots,G.zones={},{},{},{} G.spawnT,G.raidT,G.nightT=1e9,1e9,1e9 end
local starts={}
-- Bring the hero to the foe. The small ones of the lair are gone, because the hero beat them on his way.
local populate=G.populate
local function none() end
local function meet(q)
  local h=G.hero
  G.populate=none
  local s=lairOf(q[1])
  local x,y=FIELD[1],FIELD[2]
  if s then x,y=s.x+.5,s.y+.5 end
  h.won=true h.flags.elves_door,h.flags.alvey_found,h.flags.alvey_letter=true,true,true
  local ax,ay=G.place(x+4,y+4)
  if s then local u,v=wayTo(s) if u then ax,ay=u,v end end
  G.travel(ax,ay,true) clean() G.visit()
  local m
  if q.list then
    for i,id in ipairs(q.list) do if not q.late or i==1 then local a=i*2*pi/#q.list local u,v=G.place(x+cos(a)*5,y+sin(a)*5) local e=G.spawn(id,u,v,{alert=30,target=h}) m=m or e end end
    if q.late then bot.wait={at=G.time+q.late,i=2,q=q,x=x,y=y} end
  else
    s=s and setmetatable({alive=1},{__index=s})
    m=G.spawn(q[1],x,y,s and {spawner=s} or {})
    if starts[q[1]] then starts[q[1]](m,h) end
  end
  return m
end
local function count(list) local n=0 for _,m in ipairs(G.mobs) do if not m.dead and not m.yield and not m.leaves and (m.side=='foe' or m.side=='hunter') then n=n+1 end end return n end
local function fight(q,seed,tier,watch)
  math.randomseed(seed)
  World.load(map)
  local h=dress(tier or q[2])
  bot.seen,bot.id,bot.drinks,bot.potions,bot.binds,bot.wait,bot.routeT,bot.readyT,bot.lookT=setmetatable({},{__mode='k'}),q[1],0,0,0,nil,nil,nil,nil
  hurts={sum={},all=0}
  local m=meet(q)
  bot.foe=m
  local t,began=0,nil
  local ix,iy=0,0
  local calls=0
  while t<LIMIT do
    t=t+STEP
    G.spawnT,G.raidT,G.nightT=1e9,1e9,1e9
    if m.target==h or m.hp<m.max then began=began or t end
    if not q.list and not began and t>4 and not m.under then m.target,m.alert=h,20 if m.side~='foe' then m.side,m.hold='foe',nil end end
    local w=bot.wait
    if w and G.time>=w.at then local a,b=G.place(w.x+rnd(-2,2),w.y-4) G.spawn(w.q.list[w.i],a,b,{alert=60,target=h}) w.at,w.i=G.time+w.q.late,w.i+1 if w.i>#w.q.list then bot.wait=nil end end
    local dx,dy=play(h)
    ix,iy=screen(dx or 0,dy or 0)
    G.update(STEP,ix,iy) M.update(STEP)
    if h.shade then break end
    local over
    if q.list then over=not bot.wait and count()==0 else over=m.dead or m.yield or m.leaves or m.beaten or m.over end
    if over then break end
    if watch and floor(t)~=floor(t-STEP) then
      local e=m.deed and m.deed.row.id or m.act2 or m.hold or ''
      print(('%5.1f hero %3d/%d stam %2d at %.1f,%.1f  foe %4d/%d at %.1f,%.1f %s%s gap %.1f marks %d'):format(t,h.hp,h.max,h.stam,h.x,h.y,m.hp,m.max,m.x,m.y,e,m.target==h and ' >' or '',G.gap(h,m),#G.zones))
    end
  end
  local r={win=not h.shade and t<LIMIT,open=t>=LIMIT,time=t-(began or 0),lost=hurts.all/h.max,potions=bot.potions,binds=bot.binds,left=q.list and count()/#q.list or m.hp/m.max,cause=hurts.last,h=hurts}
  local best for k,v in pairs(hurts.sum) do if not best or v>hurts.sum[best] or v==hurts.sum[best] and k<best then best=k end end
  r.most=best
  hurts=nil
  return r
end
local function mean(l,k) if #l==0 then return 0 end local n=0 for _,r in ipairs(l) do n=n+r[k] end return n/#l end
local function series(id,n,tier)
  local q=byId[id] or X.creatures[id] and {id,tier or 3,'strong'}
  assert(q,'no foe with this name: '..tostring(id))
  n=n or q[3]=='strong' and 50 or 200
  -- TK_HP=1.4 TK_BLOW=1.6 try other numbers before anybody writes them into a pack.
  local kh,kb=tonumber(os.getenv 'TK_HP' or '') or 1,tonumber(os.getenv 'TK_BLOW' or '') or 1
  local seen={} for _,k in ipairs(q.list or {id}) do local c=X.creatures[k] if c and not seen[c] then seen[c]=true c.hp,c.lo,c.hi=floor(c.hp*kh+.5),floor(c.lo*kb+.5),floor(c.hi*kb+.5) end end
  local wins,falls,opens,all,why={},{},0,{},{}
  local blow,deed,blowBy,deedBy=0,0
  for seed=1,n do
    local r=fight(q,seed,tier)
    all[#all+1]=r
    if r.win then wins[#wins+1]=r elseif r.open then opens=opens+1 else falls[#falls+1]=r why[r.most]=(why[r.most] or 0)+1 end
    if (r.h.blow or 0)>blow then blow,blowBy=r.h.blow,r.h.blowBy end
    if (r.h.deed or 0)>deed then deed,deedBy=r.h.deed,r.h.deedBy end
  end
  local l={} for k,v in pairs(why) do l[#l+1]={k,v} end table.sort(l,function(a,b) if a[2]~=b[2] then return a[2]>b[2] end return a[1]<b[1] end)
  local text={} for i=1,min(3,#l) do text[i]=l[i][1]..' '..l[i][2] end
  table.sort(wins,function(a,b) return a.time<b.time end)
  local a=aim[q[3]]
  local share=#wins/n*100
  print(('%-18s kit %d %-6s wins %3.0f%% %-4s time %4.0f s (%.0f-%.0f) lost %3.0f%% potions %.1f bandages %.1f | foe left %2.0f%% open %d | blow %2.0f%% %s deed %2.0f%% %s | %s'):format(
    id,tier or q[2],q[3],share,share<a[1] and 'LOW' or share>a[2] and 'HIGH' or 'ok',mean(wins,'time'),wins[1] and wins[1].time or 0,wins[1] and wins[#wins].time or 0,mean(all,'lost')*100,mean(all,'potions'),mean(all,'binds'),
    mean(falls,'left')*100,opens,blow*100,blowBy or '',deed*100,deedBy or '',table.concat(text,', ')))
end

-- The part of the health that each blow takes, without a block. The largest blow counts.
local function part(h,amount,o)
  local ar=h.ar*(o.pierce and .5 or 1)
  local n=amount*46/(46+ar*(o.magic and .8 or 1.6))
  local w=h.worn
  local function proof(k,v) return v*(1-(w[X.proofs[k]] or 0)/100) end
  return (n+proof('fire',o.fire or 0)+proof('cold',o.cold or 0))/h.max
end
-- The largest normal blow and the largest marked blow of a foe against its fitting hero, and the name of the marked one.
local function largest(q)
  local c,h=X.creatures[q[1]],dress(q[2])
  local normal=part(h,c.hi,{fire=c.fire,cold=c.cold,magic=c.shot and c.shot~='arrow'})
  local worst,by=0,'none'
  for _,d in ipairs(c.deeds or {}) do
    local dmg=(c.lo+c.hi)/2*(d.dmg or 1)
    local o={}
    if d.form then for k,v in pairs(Marks.kinds[d.kind or 'slam'].hit) do o[k]=v end for k,v in pairs(d.hit or {}) do o[k]=v end end
    if d.bolts then dmg=dmg*(d.bolts.dmg or 1) o.magic=d.bolts.sprite~='arrow' end
    if d.form or d.bolts then local v=part(h,dmg,o) if v>worst then worst,by=v,d.id end end
  end
  return normal,worst,by
end

-- Find the factors that bring a foe to its goal. First the health for a fight of a fitting length, and then the blows.
-- Neither one leaves its limits, so a foe can stay easier than its goal.
local goal={early=.85,great=.67,last=.5,strong=.95}
local least={early=42,great=48,last=100,strong=8}
local function tune(id,n)
  local q=byId[id]
  local c=X.creatures[id]
  local hp,lo,hi=c.hp,c.lo,c.hi
  local kh,kb=1,1
  local function share()
    c.hp,c.lo,c.hi=floor(hp*kh/10+.5)*10,floor(lo*kb+.5),floor(hi*kb+.5)
    local wins,time,count=0,0,0
    for seed=1,n do local r=fight(q,seed) if r.win then wins,time=wins+1,time+r.time end count=count+(r.open and 1 or 0) end
    return wins/n,wins>0 and time/wins or 0,count
  end
  local w,t=share()
  if t>0 and t<least[q[3]] then kh=min(1.7,least[q[3]]/t) end
  -- A normal blow takes at most 45 percent of the health of a fitting hero, and a marked blow at most 75 percent.
  local n,d=largest(q)
  local from,to=.5,min(1.9,.45/max(n,.01),.75/max(d,.01))
  kb=to
  if share()<goal[q[3]] then
    for _=1,4 do kb=(from+to)/2 if share()>goal[q[3]] then from=kb else to=kb end end
    kb=(from+to)/2
  end
  local a,b,o=share()
  print(('%-18s %-6s wins %3.0f%% to %3.0f%% time %3.0f to %3.0f s open %d | health %d to %d, blows %d-%d to %d-%d | factors %.2f %.2f'):format(id,q[3],w*100,a*100,t,b,o,hp,c.hp,lo,hi,c.lo,c.hi,kh,kb))
  c.hp,c.lo,c.hi=hp,lo,hi
end

local function blows()
  local rows={}
  for _,q in ipairs(foes) do if X.creatures[q[1]] then rows[#rows+1]={q[1],q[2],largest(q)} end end
  table.sort(rows,function(a,b) if a[4]~=b[4] then return a[4]>b[4] end return a[1]<b[1] end)
  print('foe                kit  normal  marked')
  for _,r in ipairs(rows) do print(('%-18s %d    %3.0f%%%s   %3.0f%%%s %s'):format(r[1],r[2],r[3]*100,r[3]>.5 and '!' or ' ',r[4]*100,r[4]>.8 and '!' or ' ',r[5])) end
end

-- The rules of the foes ---------------------------------------------------------------------------
-- tricks[id](h,m,d) returns a direction when the rule of the foe asks for one, and nil for the normal fight.
-- starts[id](m,h) prepares the fight.
require('thornkeep.balance.tricks')({G=G,M=M,X=X,D=D,P=P,World=World,Marks=Marks,bot=bot,tricks=tricks,starts=starts,toward=toward,free=free,use=use,screen=screen})

-- The first hour ----------------------------------------------------------------------------------------
-- A new hero with his own things walks a way that most players take. The output is each line of the log with its time, each fight and each fall.
-- The end counts the lines that come together.
local function hour(seed,calling)
  math.randomseed(seed) World.load(map)
  G.new(calling,{name='Test'})
  local h=G.hero
  h.story=2 h.gold=h.gold+100 G.give('heal_potion',3)
  bot.seen,bot.id,bot.drinks,bot.potions,bot.binds,bot.foe=setmetatable({},{__mode='k'}),'none',0,0,0,nil
  local t,deaths,hints=0,0,{}
  local old=G.say
  G.say=function(text,c) old(text,c) hints[#hints+1]={t,text} print(('%5.1f min   %s'):format(t/60,text)) end
  local function note(s) print(('%5.1f min > %s'):format(t/60,s)) end
  -- The distance of each tile to a goal, on the land or in one level of a cave.
  local far,queue={},{}
  local function field(gx,gy)
    local x0,y0,x1,y1
    if gy<D.LAND then x0,y0,x1,y1=1,1,D.W-2,D.LAND-2 else x0,y0,x1,y1=World.bounds(gx,gy) end
    for k in pairs(far) do far[k]=nil end
    local W=D.W
    local i=floor(gy)*W+floor(gx) far[i]=0 queue[1]=i
    local a,b=1,1
    while a<=b do
      local i=queue[a] a=a+1
      local x,y=i%W,floor(i/W)
      for k=1,4 do
        local u,v=x+(k==1 and 1 or k==2 and -1 or 0),y+(k==3 and 1 or k==4 and -1 or 0)
        local j=v*W+u
        if u>=x0 and u<=x1 and v>=y0 and v<=y1 and not far[j] and World.clear(u+.5,v+.5,.26) then far[j]=far[i]+1 b=b+1 queue[b]=j end
      end
    end
  end
  local stop
  local fought
  -- One step of the hero: fight when a foe is near, or go on.
  local function step(dx,dy)
    G.nightT=G.nightT
    local m=prey(h)
    local near=m and (m.target==h or not (m.side=='hunter' and not m.target)) and G.gap(h,m)<(m.target==h and 9 or 5) and G.sees(m,h) and not (m.max>h.max*2.2 and m.target~=h)
    if near or h.hp<h.max*.7 and G.count('bandage')>0 or #G.zones>0 then
      if near and fought~=m then fought=m note('fight with '..m.def.name..', health '..floor(h.hp)..' of '..h.max..' at '..floor(h.x)..','..floor(h.y)) end
      local held=prey
      dx,dy=play(h)
      if not near and dx==0 and dy==0 then dx,dy=0,0 end
    end
    local ix,iy=screen(dx or 0,dy or 0)
    G.update(STEP,ix,iy) M.update(STEP)
    t=t+STEP
    if h.shade then deaths=deaths+1 note('DEATH '..deaths..' at '..floor(h.x)..','..floor(h.y)..' by '..(fought and fought.def.name or '?')) stop=true end
  end
  -- A priest wakes him in the first town, and he goes on.
  local function wake() if stop then stop=nil h.shade=nil h.hp=h.max G.travel(P.start[1],P.start[2]) note('a priest wakes him') end end
  local function go(x,y,name)
    note('go to '..name) field(x,y)
    local best,since=1e9,t
    while not stop and t<3600 do
      local i=floor(h.y)*D.W+floor(h.x)
      local here=far[i] or 1e9
      if here<=1 then note('at '..name) return true end
      if here<best then best,since=here,t end
      if t-since>150 then note('NO WAY to '..name..', '..here..' steps at '..floor(h.x)..','..floor(h.y)) return false end
      local bx,by,bd=0,0,here
      for v=-1,1 do for u=-1,1 do local d=far[i+v*D.W+u] if d and d<bd and (u==0 or v==0 or far[i+u] and far[i+v*D.W]) then bx,by,bd=u,v,d end end end
      step(floor(h.x)+bx+.5-h.x,floor(h.y)+by+.5-h.y)
      -- He takes what lies in the bodies beside him.
      if floor(t*2)~=floor((t-STEP)*2) then for _,b in ipairs(G.bodies) do if b.items and #b.items>0 and G.dist(h,b)<6 and not (b.mine==false) then for k=#b.items,1,-1 do if G.add(b.items[k]) then table.remove(b.items,k) end end end end end
    end
  end
  local function rest() while not stop and h.hp<h.max*.95 and t<3600 do step(0,0) end end
  local function shop() local n=min(30-G.count('bandage'),floor((h.gold-60)/6)) if n>0 then h.gold=h.gold-n*6 G.give('bandage',n) note('buys '..n..' bandages, '..h.gold..' gold') end end
  shop()
  for l,v in ipairs({P.dungeons[1]}) do
    if go(v.ex,v.ey+1.5,v.name) then
      G.enter(floor(v.ex),floor(v.ey))
      for k,q in ipairs(v.levels) do
        rest()
        if q.dx then if go(q.dx,q.dy,'the stairs of level '..k) then G.enter(q.dx,q.dy) end
        else for _,s in ipairs(P.spawns) do if s.lord and World.together(s.x,s.y,q.ux,q.uy) and not stop then go(s.x,s.y,'the lord '..s.k) end end end
      end
      note('leaves the cave with '..h.gold..' gold and '..#h.pack..' things') if stop then wake() else G.travel(v.ex,v.ey+3) end
    end
  end
  for _,k in ipairs{2,2,4} do
    local q=P.towns[k]
    if not go(q.x,q.y+4,q.name) then wake() else
      for i=#h.pack,1,-1 do local it=h.pack[i] local d=X.items[it.id] if (d.slot or d.kind=='jewel' or d.kind=='good') and it.id~='tome' then M.sell(it,it.n) end end
      shop() note('sold his finds, '..h.gold..' gold')
      if h.gold>=450 and not h.steeds.horse then h.gold=h.gold-450 h.steeds.horse={mob='horse',name='Horse'} note('buys a horse') end
    end
  end
  local most,at=0,0
  for i=1,#hints do local n=0 for j=i,#hints do if hints[j][1]-hints[i][1]<=6 then n=n+1 end end if n>most then most,at=n,hints[i][1] end end
  print(('seed %d: %.0f minutes, %d deaths, %d lines, at most %d lines in 6 seconds at %.1f min, %d gold, blades %.0f'):format(seed,t/60,deaths,#hints,most,at/60,h.gold,h.skills.blades))
end

local what,id,n,tier=...
if what=='list' then
  for _,q in ipairs(foes) do local s=lairOf(q[1]) print(('%-18s kit %d %-6s %s'):format(q[1],q[2],q[3],q.list and table.concat(q.list,' ') or s and (s.y>=D.LAND and World.level(s.x,s.y).name or World.regionName(s.x,s.y))..' '..s.x..','..s.y or 'open field')) end
elseif what=='fight' then series(id,tonumber(n),tonumber(tier))
elseif what=='watch' then
  local q=byId[id] or {id,3,'strong'}
  local r=fight(q,tonumber(n) or 1,tonumber(tier),true)
  print(r.win and 'victory' or r.open and 'open' or 'defeat',('%.0f s'):format(r.time),'last',r.cause)
  for k,v in pairs(r.h.sum) do print(('  %-34s %4.0f'):format(k,v)) end
elseif what=='tune' then tune(id,tonumber(n) or 40)
elseif what=='blows' then blows()
elseif what=='hour' then hour(tonumber(id) or 1,tonumber(n) or 1)
else print('Name what to do: list, fight, watch, tune or blows. The head of this file explains it.') end
return {fight=fight,dress=dress,kits=kits,foes=foes}

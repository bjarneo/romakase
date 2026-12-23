-- The places of the beasts to ride, and the rules test of the pack steeds.
local T={}
local abs,max,min,floor,sqrt,sin,cos,pi=math.abs,math.max,math.min,math.floor,math.sqrt,math.sin,math.cos,math.pi

-- The dens of the great wolves, the ground of the Pale Knight, and the two places of the jobs for the bear. Each one is a wish:
-- the closest open ground takes it.
local dens={{152,56,'frost_wolf'},{66,146,'frost_wolf'},{208,88,'frost_wolf'},{132,258,'wolf'},{188,332,'wolf'},{72,354,'wolf'}}
local rides={{112,202},{170,228},{106,248},{144,250}}
local bear={trappers={176,150},den={104,140}}
function T.world(kit)
  local places,at,put,free,things=kit.places,kit.at,kit.put,kit.free,kit.things
  -- Return the closest tile to x,y in the same land with dry and level ground for r tiles around. Trees do not count, because they go.
  local function open(x,y,r)
    local land=kit.rid[at(x,y)]
    local function ground(a,b)
      local k=at(a,b)
      if kit.rid[k]~=land or kit.floors[k]>0 or kit.build[k]>0 or kit.keepout[k]>0 then return false end
      local thing=things[k]
      things[k]=0
      local ok=free(a,b)
      things[k]=thing
      return ok
    end
    for q=0,24 do for b=y-q,y+q do for a=x-q,x+q do
      if max(abs(a-x),abs(b-y))==q then
        local ok=true
        for j=-r,r do for i=-r,r do if ok and i*i+j*j<=r*r+1 then ok=ground(a+i,b+j) end end end
        if ok then return a,b end
      end
    end end end
    error('No open ground near '..x..','..y,0)
  end
  -- Open a clearing with things around it. The middle stays free for a fight.
  local function dress(name,x,y,r,list)
    kit.late(name,x-r,y-r,x+r,y+r)
    for j=-r,r do for i=-r,r do if i*i+j*j<=r*r and things[at(x+i,y+j)]>0 then put(x+i,y+j,nil) end end end
    for _,q in ipairs(list) do local a,b=x+q[1],y+q[2] if free(a,b) then put(a,b,q[3]) end end
  end
  for i,q in ipairs(dens) do
    local x,y=open(q[1],q[2],4)
    local rock=q[3]=='frost_wolf' and 'snowrock' or 'boulder'
    dress('Den of a great wolf '..i,x,y,5,{{-4,-1,rock},{-3,-3,rock},{-1,-4,rock},{-2,-2,'bones'},{1,-3,'bones'},{3,0,'bones'},{0,3,'bones'},{-3,2,'bones'}})
    kit.spawn('great_wolf',x,y,1,{t=900,r=1})
    kit.spawn(q[3],x+1,y+1,3,{t=900,r=4})
  end
  -- The Unicorn stands beside the altar of its ring, and the riders circle their camps.
  for _,s in ipairs(places.sites) do
    if s.name=='The Antler Ring' then kit.spawn('unicorn',s.x+2,s.y-2,1,{t=120,r=1,on='dawn'})
    elseif s.kind=='camp' then
      -- A camp in a hard land has two riders. They start at the edge of the clearing.
      local r=kit.R[kit.rid[at(s.x,s.y)]]
      kit.spawn('orc_rider',s.x+5,s.y,(r.danger or 1)>2 and 2 or 1,{t=300,r=2})
    end
  end
  for _,q in ipairs(rides) do local x,y=open(q[1],q[2],3) kit.spawn('pale_knight',x,y,1,{t=600,r=1,on='pale'}) end
  -- The trappers and the den are empty until the hero has the job.
  local x,y=open(bear.trappers[1],bear.trappers[2],4)
  dress('The trappers',x,y,5,{{0,0,'campfire'},{-3,-2,'tent'},{2,-3,'crate'},{3,-2,'barrel'},{3,2,'logs'},{-3,2,'bones'}})
  kit.spawn('bandit',x+1,y+1,4,{t=45,r=3,on='trappers'}) kit.spawn('brigand',x-1,y+1,1,{t=45,r=3,on='trappers'})
  x,y=open(bear.den[1],bear.den[2],4)
  dress('The den of the bear',x,y,5,{{-4,-1,'snowrock'},{-3,-3,'snowrock'},{-1,-4,'snowrock'},{2,-3,'snowrock'},{-2,-2,'bones'},{0,-2,'bones'},{3,1,'bones'}})
  kit.spawn('troll',x+1,y+1,2,{t=45,r=3,on='den'})
end

-- The limits for the speed -------------------------------------------------------------------
function T.limits(kit)
  local cast=require 'cast'
  -- The fire behind a nightmare that gallops, in the densest place of the map.
  local pack,flame,flames=require 'more.steeds',{255,112,36,34,fire=true},nil
  kit.dense[#kit.dense+1]=function(scene,x,y)
    if not flames then
      local ids=require('render').sprites
      flames={}
      for i=1,#pack.trail do
        flames[i]={sprite=ids[pack.blaze[i%8+1]],scale=.8}
        scene.count=scene.count+1 scene.list[scene.count]=flames[i]
        if i%3==0 then flames[i].lamp={light=flame} scene.lights[#scene.lights+1]=flames[i].lamp end
      end
    end
    local z=kit.World.z(x,y)
    for i,e in ipairs(flames) do
      e.x,e.y,e.z=x-i*.7,y+.16,z
      e.depth=e.x+e.y
      if e.lamp then e.lamp.x,e.lamp.y,e.lamp.z=e.x,e.y,z+5 end
    end
  end
end

-- The rules ---------------------------------------------------------------------------------------
function T.test(kit)
  local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
  local C,S=X.creatures,require 'more.steeds'
  local h
  local step=1/60
  local function wait(seconds,ix,iy) for _=1,seconds*60 do G.update(step,ix or 0,iy or 0) M.update(step) end end
  -- A strong hero on open ground, with no creature near him.
  local function start(taming)
    kit.new() kit.strong() clean() h=kit.hero()
    h.x,h.y=G.place(300,300) h.z=World.z(h.x,h.y) h.fx,h.fy=1,0
    h.skills.taming,h.honour=taming or 100,200
    G.log={} G.clock=10*60
  end
  local function body(p) return G.findPet(p) end
  local function told(word) for _,l in ipairs(G.log) do if l[1]:find(word,1,true) then return true end end end
  local function said(word) for _,f in ipairs(G.floats) do if f.s==word then return true end end end
  -- A foe that stands still and does nothing.
  local function foe(id,dx,dy) local m=G.spawn(id,h.x+dx,h.y+(dy or 0)) m.met,m.hp,m.max,m.cool,m.root=true,1e6,1e6,1e9,1e9 return m end
  -- Bring a beast to a part of its health with a blow of the hero.
  local function beat(m,share) m.met=true m.hp=m.max*share+2 G.hurt(m,2,h,{pure=true}) return m end
  local function press() h.cool=0 G.findFocus() M.act() end
  -- Put the hero into the saddle at once.
  local function ride(mob) local p=h.steeds[mob] or G.win(mob) h.steed=mob if h.mount then G.getOff('leave') end local m=body(p) or G.callPet(p,h.x,h.y) m.x,m.y=h.x,h.y G.mountUp(m) wait(.3) return p end
  local function onFoot() if h.mount then G.getOff('leave') end for _,m in ipairs(G.mobs) do m.dead=true end clean() h.seat=nil end

  -- Places --------------------------------------------------------------------------------
  start()
  local list={}
  for id,c in pairs(C) do if c.tame then list[#list+1]=id check('places of '..id,G.placesOf(id)>=1 and G.placesOf(id)<=G.PLACES) end end
  table.sort(list)
  for id,n in pairs{wolf=1,panther=1,bear=2,white_bear=2,dire_wolf=2,great_wolf=2,drake=3,nightmare=3} do check('the places of '..id,G.placesOf(id)==n) end
  check('three places',G.PLACES==3 and G.hasPlace 'drake') h.pets={{mob='wolf',name='Wolf'}}
  check('two places are free',G.placesUsed()==1 and G.hasPlace 'bear' and not G.hasPlace 'drake' and G.noPlace('drake'):find 'only 2 are free')
  h.pets[2]={mob='bear',name='Bear'} check('no place is free',not G.hasPlace 'wolf' and G.noPlace('wolf'):find 'all 3 are taken') check('a steed needs no place',G.canKeep 'horse' and not G.canKeep 'spider')

  -- Tame each beast at 39 percent of its health, with three pets beside the hero ---------------------
  local riders=0
  for _,id in ipairs(list) do
    local c=C[id]
    if c.ride or c.side=='foe' or c.side=='hunter' then
      start()
      for i=1,3 do local p={mob='wolf',name='Wolf'} h.pets[i]=p G.callPet(p,h.x-1,h.y+i-2) end
      local m=G.spawn(id,h.x+1.3,h.y)
      if not c.ride then
        beat(m,.39) check(id..' does not kneel without a place',not m.yield)
        h.pets={} clean() m=G.spawn(id,h.x+1.3,h.y)
      end
      beat(m,.41) check(id..' stands at 41 percent',not m.yield)
      beat(m,.39)
      check(id..' kneels',m.yield and m.yield>11 and m.hp>0 and G.target~=m and not G.kit.hostile(m,h) and not G.kit.hostile(h,m) and not G.kit.threat(m))
      G.hurt(m,50,G.mobs[1]) check('no other blow reaches '..id,m.hp>m.max*.3 and m.yield)
      wait(.5) check('the pose of '..id,m.hold=='kneel' and m.yield)
      h.x,h.y=G.place(m.x-1.2,m.y) h.tries[id]=11
      G.findFocus() check('the word for '..id,G.focus and G.focus.kind=='tame' and G.focus.label=='Tame, certain',G.focus and G.focus.label)
      press() wait(2.2)
      check('the hero has '..id,m.pet and m.side=='ally' and not m.yield and not m.hold and not h.tries[id])
      if c.ride then
        riders=riders+1
        check(id..' is a steed',m.steed and h.steeds[id]==m.pet and h.steed==id and #h.pets==3)
        G.ride() wait(2.6) check('the hero rides '..id,h.mount==c.ride and h.mountPet==h.steeds[id])
        local x,y=h.x,h.y wait(1,1,0) check(id..' runs',(h.x-x)^2+(h.y-y)^2>16)
        M.unpack(assert(M.parse(M.pack()))) h=G.hero clean()
        check('a save in the saddle of '..id,h.mount==c.ride and h.mountPet==h.steeds[id] and h.steed==id and #h.pets==3)
        -- With wings the button starts a flight, so the hero leaves the saddle in the menu.
        if X.mounts[c.ride].fly then G.getOff() else G.ride() end wait(.6) check('the way down from '..id,not h.mount and body(h.steeds[id]) and G.dist(body(h.steeds[id]),h)<1.5)
      else check(id..' is a pet',#h.pets==1 and not m.steed) end
    end
  end
  check('riders of eight kinds',riders>=7,riders)
  -- The figure of each beast that kneels has a pose for it. A figure without the pose stands there and looks ready to fight.
  do
    local Cast,Plans=require 'cast',require 'models'
    for _,id in ipairs(list) do
      local c=C[id]
      local moves=(c.ride or c.side=='foe' or c.side=='hunter') and Plans[Cast[c.look or id].model].acts
      if moves then
        local found for _,name in ipairs(moves) do found=found or name=='kneel' end
        check('the figure of '..id..' can kneel',found)
      end
    end
  end

  -- The kneel ------------------------------------------------------------------------------------------
  start() h.skills.taming=60
  check('the chance',math.abs(G.tameChance 'dire_wolf'-(.16+(60-62)*.016))<1e-9 and G.tameChance 'nightmare'==.1)
  check('the gate',G.canTame 'dire_wolf' and not G.canTame 'nightmare')
  local m=beat(G.spawn('nightmare',h.x+1.3,h.y),.3) check('no kneel for a hero without the skill',not m.yield)
  clean() m=beat(G.spawn('dire_wolf',h.x+1.3,h.y),.39) check('the label',G.tameLabel(m)=='Tame, 13 percent',G.tameLabel(m))
  -- A press tries to tame. Eleven bad tries make the twelfth certain.
  local random=math.random
  math.randomseed(4)
  -- No try here can tame it, because one lucky first try leaves nothing to count.
  local chance=G.tameChance G.tameChance=function() return 0 end
  h.skills.taming=48 local bad=0
  for _=1,14 do if m.pet then break end if not m.yield then G.bow(m) end press() for _=1,130 do wait(step) if m.pet then break end end bad=math.max(bad,h.tries.dire_wolf or 0) h.gather=nil end
  G.tameChance=chance
  check('a bad try counts',bad>=1 and (m.pet or (h.tries.dire_wolf or 0)>=1)) h.tries.dire_wolf=11
  check('the twelfth try is certain',G.tameChance 'dire_wolf'==1)
  local kept=M.parse(M.pack()) check('a save keeps the tries',kept.hero.tries.dire_wolf==(h.tries.dire_wolf)) check('the same random numbers',math.random==random)
  -- The kneel ends on its own.
  start() m=beat(G.spawn('dire_wolf',h.x+2.6,h.y),.39) wait(11) check('it kneels for 12 seconds',m.yield) wait(1.6)
  check('it stands up and goes its way',not m.yield and not m.hold and m.hp>m.max*.5 and not G.kit.hostile(m,h) and m.target==nil)
  wait(61) check('it is wild again',not m.meek)
  -- It waits longer while another foe fights the hero.
  start() m=beat(G.spawn('dire_wolf',h.x+2.6,h.y),.39) local other=foe('bandit',3,1) other.target=h wait(5) h.hp=h.max check('the time stands still in a fight',m.yield>11.5,m.yield) other.dead=true
  -- The hero ends it with a blow. The button must stay down, so nobody strikes by mistake.
  start() m=beat(G.spawn('dire_wolf',h.x+1.3,h.y),.39) wait(.6) local hp=m.hp G.findFocus() M.act() M.update(step) check('a press does not strike',m.yield and m.hp==hp and h.gather)
  h.gather=nil for _=1,150 do M.act(true) wait(step) if not m.yield then break end end
  check('a hold strikes',not m.yield and m.defied and m.hp<hp)
  for _,mob in ipairs{'dire_wolf','horse'} do for late=0,1 do
    clean() h.steeds={} m=beat(G.spawn(mob,h.x+1.3,h.y),.39) if not m.yield then G.bow(m) end m.free=mob=='horse' or nil wait(.6) h.cool=0 h.tries.dire_wolf=11
    G.findFocus() M.act() for i=1,150 do if late==0 or i<40 then M.act(true) end wait(step) if m.pet or m.defied then break end end
    check('the same press, '..mob..(late==0 and ' held' or ' let go'),(late==0)==(m.defied and not m.pet or false) and (late==1)==(m.pet and true or false))
  end end
  start() m=beat(G.spawn('dire_wolf',h.x+1.3,h.y),.39) m.defied,m.yield=true,nil check('it does not kneel again',not beat(m,.2).yield)
  -- Nobody hurts it, and a strong blow does not kill a beast that can kneel.
  start() m=G.spawn('wolf',h.x+1.3,h.y) h.skills.taming=60 m.met=true G.hurt(m,1e4,h) check('a strong blow spares it one time',m.yield and m.hp>0)
  G.zones={} G.mark('circle',m.x,m.y,{r=2,time=.6,dmg=500,source=other,kind='fire'}) wait(1) check('a mark does not hurt it',m.yield and m.hp>0)
  local guard=G.spawn('wolf',m.x+1,m.y,{side='ally',fighter=true}) guard.met=true wait(2) check('nobody fights it',m.yield and guard.target~=m)
  -- An arrow that it shot before still flies. Its hit makes nobody angry with a beast that kneels.
  G.hurt(guard,1,m) check('a late arrow starts no fight',guard.angry~=m and guard.target~=m)
  do
    local own={mob='wolf',name='Wolf'} h.pets[1]=own local pet=G.callPet(own,m.x-1,m.y) G.target,h.lastHit=m,G.time wait(1)
    check('a pet leaves it alone',m.yield and pet.target~=m)
  end
  -- A hero without Taming, and one who hunts for hides.
  start(0) m=beat(G.spawn('wolf',h.x+1.3,h.y),.39) check('no kneel for a hero who never learned it',not m.yield)
  start() h.flags.steeds_hunter=true m=beat(G.spawn('wolf',h.x+1.3,h.y),.39) check('no kneel for a hunter',not m.yield)
  -- A calm animal needs no fight.
  start() m=G.spawn('horse',h.x+1.2,h.y) m.def=setmetatable({speed=0},{__index=C.horse}) h.sneak=true G.findFocus() check('a calm horse',G.focus and G.focus.kind=='tame' and G.focus.label:find '^Tame',G.focus and G.focus.kind..' '..G.focus.label) press() wait(20) check('a tame horse',m.pet and h.steeds.horse and h.steeds.horse.name=='Horse')
  -- A hunt counts a beast that the hero tamed.
  start() h.quests={{kind='hunt',mob='dire_wolf',n=2,have=0,town=1,title='Hunt',gold=5}} m=beat(G.spawn('dire_wolf',h.x+1.3,h.y),.39) h.tries.dire_wolf=11 wait(.4) press() wait(2) check('a tame beast counts for a hunt',m.pet and h.quests[1].have==1)

  -- The call ------------------------------------------------------------------------------------------------
  start() G.ride() check('no steed',not h.mount and told 'You have no steed')
  local p=G.win 'horse'
  local whistle={} local sound=G.sound G.sound=function(id) whistle[id]=true end
  G.ride() m=body(p)
  local u,v=(m.x-m.y)-(h.x-h.y),(m.x+m.y)-(h.x+h.y)
  check('it starts outside the picture',m.comes and (math.abs(u)*16>=160 or math.abs(v)*8>=120)) check('a whistle',whistle.whistle) G.sound=sound
  local t=0 while not h.mount and t<4 do wait(step) t=t+step end
  check('it is here after 1.5 seconds',h.mount==1 and t<2.6,t) check('one body',not body(p))
  G.ride() check('R2 ends the ride',not h.mount and body(p) and G.dist(body(p),h)<1.2) m=body(p) check('it does not fight',m.steed and m.calm and not m.fighter)
  -- It can shake its head first, and then it runs.
  wait(2,1,0) wait(1) check('it follows',G.dist(m,h)<5,G.dist(m,h)) G.ride() wait(1.6) check('it comes from near',h.mount==1)
  -- 200 calls at random places of the realm, on foot and at a run. At most 8 percent are late. A smaller number depends too much on luck.
  do
    local n,late=0,0
    math.randomseed(12)
    for k=1,4000 do
      if n>=200 then break end
      local x,y=math.random(20,D.OLD and D.OLD-20 or 490)+.5,math.random(20,k%4==0 and D.H-20 or D.LAND-20)+.5
      if World.clear(x,y,.3) and World.build[World.at(x,y)]==0 then
        onFoot() h.x,h.y=x,y h.z=World.z(x,y) G.flow=nil h.stun,h.root=0,0 G.ride()
        if body(p) then
          n=n+1
          t=0 while not h.mount and t<5 do wait(step,k%2,0) t=t+step h.hp=h.max if indoors then break end if World.build[World.at(h.x,h.y)]>0 then break end end
          if h.mount then if t>2.6 then late=late+1 end check('no wall around the rider',World.clear(h.x,h.y,.26)) else check('a call ends in the saddle or at a house',World.build[World.at(h.x,h.y)]>0,x..','..y) end
        end
      end
    end
    check('200 calls',n==200) check('few late calls',late<=16,late)
  end
  -- Not in a house, not on the water, not on a ship.
  start() p=G.win 'horse'
  local b for _,q in ipairs(P.buildings) do if q.kind~='stable' then b=q break end end
  h.x,h.y=G.place((b.x0+b.x1)/2,(b.y0+b.y1)/2) if World.build[World.at(h.x,h.y)]>0 then G.ride() check('no steed in a house',not body(p) and told 'waits outside') end
  -- The movement out of the saddle goes to the side on which the hero then stands, also when something closes the side of the player.
  do
    local knows,way=G.knows,World.way
    G.knows=function() return true end
    for k=0,15 do
      start() ride 'horse' wait(.3)
      local a=k*math.pi/8+.1
      local x,y,fx,fy=h.x,h.y,math.cos(a),math.sin(a)
      local side=fx>fy and 1 or -1
      h.fx,h.fy=fx,fy
      World.way=function(x0,y0,u,v,r,boat) return not (k%2==0 and math.abs(u-x+fy*side*.8)+math.abs(v-y-fx*side*.8)<.01) and way(x0,y0,u,v,r,boat) end
      G.getOff() local q=h.goal wait(.5) World.way=way
      local f,l=(h.x-x)*fx+(h.y-y)*fy,(h.x-x)*fy-(h.y-y)*fx
      check('the side of the way down '..k,not h.mount and not h.goal and q and math.abs(q[1]-f)<.3 and math.abs(q[2]-l)<.3 and (math.abs(l)<.1 or (k%2==0)==(l*side>0)),l)
    end
    G.knows=knows onFoot()
  end
  start() p=G.win 'horse' h.boat=true G.ride() check('no steed on the water',not body(p) and told 'walks on the water') h.boat=nil
  h.ship={} G.callSteed(p) check('no steed on a ship',not body(p)) h.ship=nil
  -- Another steed comes when the chosen one rests.
  start() G.win 'war_boar' p=G.win 'nightmare' p.rest=G.clock+300 G.ride() wait(3) check('another one comes',h.mount==3 and told 'The Nightmare rests. The War Boar comes.')
  local n,q=G.nextSteed() check('the pictures of the other one are ready',n==3 and q==h.steeds.war_boar)
  -- The window calls a steed for a hero in the saddle. He never has two bodies of one steed.
  start() p=G.win 'war_boar' q=G.win 'horse' ride 'horse' G.callSteed(q) check('the steed below him stays',h.mount==1 and not body(q))
  G.callSteed(p) check('he gets off for another one',not h.mount and body(q) and body(p)) wait(3) check('and he rides the other one',h.mount==3 and h.mountPet==p and not body(p))
  local bodies=0 for _,m in ipairs(G.mobs) do if m.pet==q and not m.dead then bodies=bodies+1 end end check('one body of the first one',bodies<=1,bodies)
  -- A dead hero does not ride, and a blow ends before the hero swings up.
  start() p=G.win 'horse' h.shade=true G.callSteed(p) check('no steed for a shade',not body(p) and told 'carries a shade') h.shade=nil
  m=G.callPet(p,h.x+1,h.y) h.stun=.4 G.callSteed(p) check('no swing for a stunned hero',not h.mount and m.comes) wait(1.6) check('the swing comes after it',h.mount==1)

  -- Speed, gallop and the first blow ---------------------------------------------------------------------------
  -- The speed on a free way from west to east, without a gallop.
  local lane
  for y=20,D.LAND-20 do local n=0 for x=20,490 do
    local i=World.at(x,y)
    local free=World.floor[i]==0 and World.terrain[i]==D.t.grass and World.thing[i]==0 and World.build[i]==0 and World.clear(x+.5,y+.5,.45)
    n=free and n+1 or 0
    if n>=26 then lane={x-25,y+.5} break end
  end if lane then break end end
  check('a free way',lane)
  local function along(seconds,gallop)
    h.x,h.y=lane[1]+.5,lane[2] h.z=World.z(h.x,h.y) h.vx,h.vy,h.pace=0,0,0 h.fx,h.fy=1,0
    -- The world direction to the east is two parts to the right and one part down on the screen.
    for _=1,20 do G.update(step,2,1) end
    if gallop then G.gallop() end
    local x=h.x for _=1,seconds*60 do G.update(step,2,1) end
    return (h.x-x)/seconds
  end
  start() clean() local foot=along(1)
  for i,row in ipairs(X.mounts) do if row.mob and not row.air then
    start() ride(row.mob) h.sum={} local v=along(1)
    check('the speed of '..row.name,math.abs(v/foot-row.speed)<.05,v/foot..' '..row.speed)
  end end
  start() ride 'horse' h.stam=h.maxStam local v=along(.8,true) check('a gallop is faster',v>foot*1.55*1.25,v/foot)
  h.dash=nil h.stam=h.maxStam local full=h.stam G.gallop() check('a gallop of a horse costs 9',full-h.stam==9) h.dash=nil h.stam=5 check('no gallop without stamina',not G.gallop())
  start() ride 'dire_wolf' h.stam=h.maxStam full=h.stam G.dodge() check('B is a gallop',h.dash and h.mount and full-h.stam==14)
  -- The first blow after a run of four tiles.
  do
    local hurt,hits=G.hurt,{}
    G.hurt=function(q,n,source,o) hits[#hits+1]=n return hurt(q,n,source,o) end
    local function blow(run,mob)
      start() h.gear.weapon=G.item('longsword',1,{mat='iron'}) h.dirty=true G.recalc() ride(mob) clean()
      h.x,h.y,h.fx,h.fy,h.vx,h.vy=lane[1]+9.5-run,lane[2],1,0,0,0
      local q=G.spawn('ogre',lane[1]+11,lane[2]) q.met,q.hp,q.max,q.cool,q.root,hits=true,1e6,1e6,1e9,1e9,{}
      -- The same random numbers in each frame give the same blow.
      for _=1,240 do
        if h.cool<=0 and G.dist(q,h)<3 then G.attack() end
        math.randomseed(9) if hits[1] then break end
        G.update(step,run>0 and 2 or 0,run>0 and 1 or 0)
      end
      return hits[1],q
    end
    local plain=blow(0,'horse') local rush,q=blow(5,'horse') check('the first blow after a run',math.abs(rush/plain-1.5)<.01 and said 'Charge',rush/plain) check('only the first one',(h.run or 0)==0)
    local x=q.x wait(.5) local still=q.x-x _,q=blow(5,'war_boar') x=q.x q.root=0 wait(.6) check('a war boar pushes',q.x-x>still+.5,q.x-x)
    G.hurt=hurt
  end

  -- What a rider pays ----------------------------------------------------------------------------------------------
  start() p=ride 'horse' clean() h.x,h.y=lane[1]+12.5,lane[2]
  local x0,y0=h.x,h.y check('a heavy blow throws the rider',G.throwRider(1,0) and not h.mount) m=body(p) wait(1.4) check('he is on his feet again',not h.fling and World.clear(h.x,h.y,.26))
  G.ride() check('no call in the first seconds',not m.comes and told 'still runs from the fight') wait(3) local far=math.sqrt((m.x-x0)^2+(m.y-y0)^2) check('the steed runs 8 tiles away',far>5 and far<11,far)
  wait(6) G.ride() wait(2.6) check('it is back after 10 seconds',h.mount==1)
  -- A blow at the rider hurts his steed. It falls, and it rests for one day of the realm.
  h.hp=h.max p.hp=3 other=foe('bandit',1.2) G.hurt(h,40,other,{pure=true}) h.hp=h.max check('a steed falls',not h.mount and p.rest and told 'rests for one day',tostring(h.mount)..' '..tostring(p.rest)..' '..tostring(p.hp)..' '..G.log[#G.log][1]) wait(8) check('it limps away',not body(p))
  G.ride() check('it cannot come',not body(p) and told 'rests after its fall') clean()
  do
    -- A steed in the air falls at the first blow after it lands.
    start() local air=ride 'horse' air.hp,h.air=3,30 local far=foe('bandit',1.2)
    G.hurt(h,40,far,{pure=true}) h.hp=h.max check('a steed in the air does not fall',h.mount==1 and not air.rest and air.hp==1)
    h.air=nil h.safe=nil wait(1) h.hp=h.max G.hurt(h,40,far,{pure=true}) h.hp=h.max check('it falls on the ground',not h.mount and air.rest)
  end
  start() p=G.win 'horse' p.rest=G.clock+1440
  G.clock=G.clock+1300 wait(.1) check('it still rests',p.rest) G.clock=G.clock+200 wait(.1) check('it is well again',not p.rest and not p.hp and told 'has rested') G.ride() wait(2.6) check('and it comes',h.mount==1)
  -- Sleep counts.
  start() p=G.win 'horse' p.rest=G.clock+200 G.quiet=20 M.sleep(true) wait(.1) check('sleep counts for the rest',not p.rest)
  -- A steed does not go near a boss.
  start() p=ride 'horse' clean() h.x,h.y=lane[1]+3.5,lane[2] h.steeds.horse.hp=nil
  local boss=G.spawn('the_stag',lane[1]+20,lane[2]) boss.met,boss.root,boss.cool=true,1e9,1e9 boss.def=setmetatable({sight=0,speed=0},{__index=C.the_stag})
  for _=1,300 do G.update(step,2,1) h.hp=h.max if not h.mount then break end end
  far=G.dist(boss,h) check('a steed stops before a lord',not h.mount and far>9 and far<13.5 and told 'does not go near',far) G.ride() check('no call near a lord',not body(p).comes and told 'does not come near')
  boss.dead=true clean()

  -- The properties of the mounts -----------------------------------------------------------------------------------------
  -- Plants and a forest.
  do
    local fern for i,q in ipairs(D.things) do if q.name=='fern' then fern=i end end
    local i=World.at(300,300) local old=World.thing[i]
    start() h.x,h.y=300.5,300.5 World.thing[i]=fern
    check('plants slow a horse',G.ridePace(h,X.mounts[1],10,0)<15) check('plants do not slow a stag',G.ridePace(h,X.mounts[C.stag.ride],10,0)==14)
    World.thing[i]=old
  end
  check('a stag is gentle',X.mounts[C.stag.ride].gentle and X.mounts[C.dire_wolf.ride].quiet and X.mounts[C.white_bear.ride].steady)
  start() ride 'stag' clean() m=G.spawn('deer',h.x+2.5,h.y) wait(1.5) check('prey stays calm near a stag',G.dist(m,h)<4) onFoot() ride 'horse' clean() m=G.spawn('deer',h.x+2.5,h.y) wait(1.5) check('prey runs from a horse',G.dist(m,h)>4)
  start() ride 'white_bear' h.slow=5 v=along(.5) check('cold does not slow a bear',v>foot*1.4) onFoot() ride 'horse' h.slow=5 check('cold slows a horse',along(.5)<foot*1.1)
  start() local bite=G.petPower() ride 'great_wolf' check('the pets of a great wolf bite harder',math.abs(G.petPower()/bite-1.15)<1e-6) check('a lord shakes off a part',G.petPower{def=C.the_stag}<G.petPower())
  -- The unicorn heals and cures. The nightmare burns.
  start() h.honour=200 ride 'unicorn' clean() h.poison,h.poisonT=1,20 wait(1.5) check('a unicorn cures poison',not h.poison) h.hp=20 h.sum={} G.quiet=20 wait(3) check('a unicorn heals',h.hp>25,h.hp)
  start() ride 'nightmare' clean() for i=1,#S.trail do S.trail[i].t=0 end m=foe('bandit',0,0) m.x,m.y=lane[1]+8.5,lane[2]+.1 along(1.6)
  local fires=0 for _,f in ipairs(S.trail) do if f.t>0 then fires=fires+1 end end check('hoofs leave fire',fires>5,fires) wait(.6) check('the fire hurts a foe',m.hp<m.max) onFoot() wait(2.2) for _,f in ipairs(S.trail) do check('the fire goes out after 2 seconds',f.t<=0) end

  -- The unicorn of The Antler Ring -------------------------------------------------------------------------------------
  local function meet(honour) start(0) h.honour=honour G.clock=1440*3+7*60 m=G.spawn('unicorn',h.x+8,h.y) wait(.2) end
  local function near(sneak) for _=1,900 do if m.yield or m.leaves or m.dead then break end h.sneak=sneak G.update(step,2,1) end end
  -- A straight way along the free lane.
  local place=start start=function(n) place(n) h.x,h.y=lane[1]+1.5,lane[2] end
  meet(200) check('it is there at sunrise',G.gates.dawn()) near(true) check('it kneels before an honest hero who walks slowly',m.yield and m.free and not m.leaves) wait(.4) h.sneak=nil press() wait(1.6) check('no skill is needed',h.steeds.unicorn and m.steed) check('one unicorn',not G.gates.dawn())
  G.ride() wait(2.6) check('a ride on the unicorn',h.mount==C.unicorn.ride) h.honour=70 wait(1.1) check('a warning',told 'is uneasy') h.honour=59 wait(1.1) check('it leaves a hero without honour',not h.mount and not h.steeds.unicorn and h.steed~='unicorn') wait(4) check('it is gone',not G.findPet(m.pet or {}))
  meet(119) near(true) check('it asks for honour',m.leaves and not m.yield and told 'it asks for 120') check('not again on this day',not G.gates.dawn()) G.clock=G.clock+1440 check('it is back on the next day',G.gates.dawn())
  meet(200) near(false) check('it runs from a hero who runs',m.leaves and told 'Too fast')
  meet(200) G.hurt(m,100,h) check('no blow reaches it',m.hp==m.max and m.leaves and h.honour==188) G.clock=1440+14*60 check('not at noon',not G.gates.dawn())
  start=place

  -- The riders ----------------------------------------------------------------------------------------------------------------
  start(0) m=G.spawn('orc_rider',h.x+1.4,h.y) m.met=true G.hurt(m,1e4,h) local boar for _,q in ipairs(G.mobs) do if q.mob=='war_boar' then boar=q end end
  check('the boar of a rider stays',m.dead and boar and boar.free and boar.yield and boar.yield>50) check('a word without a skill',G.tameLabel(boar)=='Take the reins')
  h.x,h.y=G.place(boar.x-1.2,boar.y) wait(.4) press() wait(1.6) check('it accepts each hero',h.steeds.war_boar and boar.steed and h.skills.taming==0)
  clean() m=G.spawn('orc_rider',h.x+1.4,h.y) m.met=true G.hurt(m,1e4,h) boar=nil for _,q in ipairs(G.mobs) do if q.mob=='war_boar' then boar=q end end check('a second boar runs away',boar and boar.leaves) wait(8) check('and it is gone',boar.dead)
  -- An orc rider circles his camp, sees the hero, fights him with his deeds, and circles again.
  do
    local camp for _,q in ipairs(P.spawns) do if q.k=='orc_rider' then camp=q break end end
    if camp then
      start() h.x,h.y=G.place(camp.x+30,camp.y) m=G.spawn('orc_rider',camp.x+.5,camp.y+.5,{spawner=camp})
      local x,y,way=m.x,m.y,0 for _=1,60 do wait(.1) way=way+math.sqrt((m.x-x)^2+(m.y-y)^2) x,y=m.x,m.y end check('an orc rider on patrol',way>6,way)
      local used={} h.max=1e6 h.x,h.y=G.place(m.x+4,m.y) m.target,m.alert,m.met=h,60,true
      for _=1,1500 do h.hp=h.max wait(step) if m.deed then used[m.deed.row.id]=true end end
      check('he fights with his deeds',next(used)) h.x,h.y=G.place(camp.x+30,camp.y) m.target,m.alert=nil,0 wait(3) check('he goes on',not m.dead)
    end
  end
  -- The Pale Knight rides on each third night at one place.
  local spots=0 for _,q in ipairs(P.spawns) do if q.k=='pale_knight' then spots=spots+1 end end
  if spots>0 then
    local nights,most=0,0
    for d=0,29 do start() G.clock=d*1440+30 local n=0 for _,q in ipairs(P.spawns) do if q.k=='pale_knight' and G.gates.pale(q) then n=n+1 end end if n>0 then nights=nights+1 end most=math.max(most,n) end
    check('the nights of the Pale Knight',nights==10 and most==1,nights..' '..most) G.clock=1440*3+12*60 for _,q in ipairs(P.spawns) do if q.k=='pale_knight' then check('no Pale Knight at noon',not G.gates.pale(q)) end end
  else print('  The map does not hold the places of this pack yet. Run scripts/make-thornkeep-world.lua to test them too.') end
  start(0) m=G.spawn('pale_knight',h.x+1.6,h.y) m.met=true check('a boss with a title',m.boss and m.boss.title=='Rider of the Blight') G.hurt(m,1e5,h)
  local mare for _,q in ipairs(G.mobs) do if q.mob=='nightmare' then mare=q end end check('his nightmare kneels',mare and mare.free and mare.yield and not G.bossReady 'pale_knight' and told 'No hoofs ring')
  h.x,h.y=G.place(mare.x-1.3,mare.y) wait(.4) press() wait(1.6) check('it takes the hero',h.steeds.nightmare)
  -- A rider who strikes first in the charge breaks the lance.
  clean() m=G.spawn('pale_knight',h.x+3,h.y) m.met=true ride 'nightmare' G.stopDeed(m) G.startDeed(m,C.pale_knight.deeds[1],h,3) h.run=6 G.hurt(m,10,h) check('a broken lance',m.stun>2 and said 'Lance broken')

  -- The pack of a great wolf ----------------------------------------------------------------------------------------------------
  start() m=G.spawn('great_wolf',h.x+1.4,h.y) local kin={} for i=1,3 do kin[i]=G.spawn('wolf',h.x+3,h.y+i-2) kin[i].target,kin[i].met=h,true end
  beat(m,.39) for _,q in ipairs(kin) do check('a wolf runs without its leader',m.yield and (q.fear or 0)>0 and not q.target and not G.kit.hostile(q,h)) end
  if spots>0 then
    local dens,where=0,{}
    for i,q in ipairs(P.spawns) do if q.k=='great_wolf' then
      dens=dens+1 local r=P.regions[World.region[World.at(q.x,q.y)]].name where[r]=(where[r] or 0)+1
      local pack=0 for _,s in ipairs(P.spawns) do if (s.k=='wolf' or s.k=='frost_wolf') and math.abs(s.x-q.x)<3 and math.abs(s.y-q.y)<3 and s.t==900 then pack=pack+s.n end end check('three wolves follow it',pack==3)
    end end
    check('six dens in two lands',dens==6 and where.Frostmark==3 and where['Elder Weald']==3)
    local camps=0 for _,s in ipairs(P.sites) do if s.kind=='camp' then local some for _,q in ipairs(P.spawns) do if q.k=='orc_rider' and math.abs(q.x-s.x)<8 and math.abs(q.y-s.y)<8 then some=true end end check('a rider at '..s.name,some) camps=camps+1 end end check('five camps',camps==5)
    local ring for _,q in ipairs(P.spawns) do if q.k=='unicorn' and q.on=='dawn' then ring=q end end check('the unicorn has its ring',ring and ring.on=='dawn')
  end

  -- The bear of Whitepike ----------------------------------------------------------------------------------------------------------------
  start(0)
  local function bear() for _,q in ipairs(M.jobs(S.bear)) do if q.bear then return q end end end
  for n=1,3 do
    local q=bear() check('job '..n..' for the bear',q and q.bear==n and #M.jobs(S.bear)>=6 and #M.jobs(1)>=5)
    M.accept(q) check('one job at a time',not bear())
    if spots>0 then check('a place on the map for job '..n,q.kind=='bring' or q.x and q.place) check('the gates of job '..n,G.gates.trappers()==(n==2) and G.gates.den()==(n==3)) end
    M.unpack(assert(M.parse(M.pack()))) h=G.hero clean() q=h.quests[1] check('a save keeps the job',q and q.bear==n and not bear())
    if q.kind=='bring' then G.give(q.item,q.n) else for _=1,q.n do G.hunted{mob=q.mob} end end
    check('the job '..n..' is done',M.ready(q)) M.finish(q)
  end
  check('the bear follows',h.steeds.white_bear and h.steeds.white_bear.name=='Notch' and not bear()) wait(3) check('it comes at once',h.mount==C.white_bear.ride)

  -- The stable ----------------------------------------------------------------------------------------------------------------------------
  start() h.gold=1000 M.buyHorse() p=h.steeds.horse check('a horse from the stable',p and h.gold==550 and h.steed=='horse' and body(p)) M.buyHorse() check('one horse',h.gold==550)
  check('six cloths',#X.cloths==6) for i,c in ipairs(X.cloths) do h.gold=c.price check('cloth '..i,M.buyCloth(p,i) and h.gold==0 and p.cloth==i) end
  check('no gold and no cloth',not M.buyCloth(p,1) and p.cloth==6) M.unpack(assert(M.parse(M.pack()))) h=G.hero p=h.steeds.horse check('a save keeps the cloth',p.cloth==6) check('the cloth goes back',M.buyCloth(p) and not p.cloth)
  G.toPet(p) check('a steed fights as a pet',#h.pets==1 and not h.steeds.horse and body(p).fighter) G.toSteed(p) check('and it is a steed again',#h.pets==0 and h.steeds.horse==p and not body(p).fighter)
  M.setFree(p) check('a free horse',not h.steeds.horse and not h.steed and not body(p))
  h.steeds={} h.stable={{mob='horse',name='Horse'},{mob='drake',name='Drake'},{mob='wolf',name='Wolf'}} h.pets={} M.claim(1) check('a horse from an old stable is a steed',h.steeds.horse and #h.stable==2) M.claim(1) check('a drake from an old stable is a steed',h.steeds.drake and #h.stable==1)
  h.stable[2]={mob='drake',name='Second'} M.claim(2) check('a second drake takes 3 places',#h.pets==1 and G.placesUsed()==3 and #h.stable==1) M.claim(1) check('a full group',#h.pets==1 and #h.stable==1)

  -- The Book of Deeds ---------------------------------------------------------------------------------------------------------------------------
  start()
  local ids={}
  for _,page in ipairs(X.book) do
    check('a page of the book',page.id and not ids[page.id] and page.name and page.rows) ids[page.id]=page
    for _,r in ipairs(page.rows) do check('a row of the book: '..tostring(r.id),r.id and r.name and type(r.text)=='string' and #r.text>8 and (r.look or r.icon or r.mount) and type(r.have(h))~='table') end
  end
  -- A hero has one dragon, so the four large dragons share one row.
  local count=1 for _,q in ipairs(X.mounts) do if q.mob and not q.mob:find '^dragon_mount_' then count=count+1 end end
  check('each mount has a row',ids.mounts and #ids.mounts.rows==count and count>=8) for _,r in ipairs(ids.mounts.rows) do check('nothing yet',not r.have(h)) G.win(r.id=='dragon_mount' and 'dragon_mount_fire' or r.id) check(r.name..' shows',r.have(h) and #r.own(h)>5) end
  local r=ids.mounts.rows[1] check('the choice in the book',r.verb(h)=='Choose' and not r.mark(h)) r.act(h) check('the star',h.steed==r.id and r.mark(h) and not r.verb(h))
  -- The order of the mounts, because a save holds the number.
  for i,id in ipairs{'horse','wolf','boar','nightmare','bear','great_wolf','great_stag','unicorn'} do check('mount '..i,X.mounts[i].id==id and C[X.mounts[i].mob].ride==i) end

  -- A save of version 0.6.0 --------------------------------------------------------------------------------------------------------------------------
  do
    local function old(pets,mount,index)
      start() local s=assert(M.parse(M.pack())) local q=s.hero
      s.version,q.steeds,q.steed,q.tries,q.pets,q.mount,q.mountIndex=1,nil,nil,nil,pets,mount,index
      M.unpack(s) h=G.hero
    end
    old({{mob='wolf',name='Wolf'},{mob='horse',name='Wild Horse',hp=40}}) check('an old save keeps its horse',h.steeds.horse and h.steeds.horse.name=='Horse' and h.steeds.horse.hp==40 and h.steed=='horse' and #h.pets==1 and body(h.steeds.horse))
    old({{mob='wolf',name='Wolf'},{mob='horse',name='Wild Horse'}},1,2) check('an old save in the saddle',h.mount==1 and h.mountPet==h.steeds.horse and #h.pets==1) G.ride() wait(.6) check('and the way down',not h.mount and body(h.steeds.horse))
    old{{mob='drake',name='Drake'},{mob='nightmare',name='Nightmare'},{mob='bear',name='Bear'}} check('an old save keeps a strong group',#h.pets==3 and G.placesUsed()==8 and not G.hasPlace 'wolf') G.ride() check('an old nightmare becomes the steed',h.steeds.nightmare and #h.pets==2)
    start() local s=assert(M.parse(M.pack())) s.hero.steeds={horse={mob='horse',name='Horse',rest='soon',cloth=99},moon_cow={name='Moo'},wolf={name='Wolf'},war_boar=7} s.hero.steed='moon_cow' M.unpack(s) h=G.hero run(.2)
    check('a damaged list of steeds',h.steeds.horse and not h.steeds.horse.rest and not h.steeds.moon_cow and not h.steeds.wolf and not h.steeds.war_boar and h.steed=='horse')
  end

  -- The strongest legal groups of pets do not beat a lord without the hero -------------------------------------------------------------------------------
  for id,c in pairs(C) do if c.lord then
    for _,group in ipairs{{'nightmare'},{'frost_wolf','frost_wolf','frost_wolf'},{'great_wolf','frost_wolf'}} do
      local wins=0
      for n=1,12 do
        start() math.randomseed(n*97) h.shade,h.hp=true,0
        local x,y=G.place(300,300,1.6) h.x,h.y=x,y
        local lord=G.spawn(id,x+4,y+1) lord.met=true
        local own={} for i,mob in ipairs(group) do local q={mob=mob,name=mob} h.pets[i]=q own[i]=G.callPet(q,x+1.5,y-1.5+i*.9) end
        for _=1,240*30 do
          G.update(1/30,0,0)
          local some for _,q in ipairs(own) do some=some or not q.dead end
          if lord.dead or not some then break end
        end
        if lord.dead then wins=wins+1 end
      end
      check(id..' beats '..table.concat(group,' and '),wins<=4,wins)
    end
  end end
end
return T

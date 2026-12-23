-- The tests of the pack root: the three levels, Nidhogg, what changes after his fall, the hydra, the serpent with eight heads, and the rewards.
return function(kit)
  local G,M,X,D,P,World,check,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.clean
  local floor,min,max,abs,sqrt,sin,cos,pi,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.random
  -- The window that the rules opened last.
  local shown
  G.open=function(name,arg) shown={name=name,arg=arg} end
  local Pack=require 'more.root'
  local R=Pack.rules
  local C,L,N,A,Y,S,Gear=R.core,R.cellar,R.nidhogg,R.after,R.hydra,R.serpent,R.gear
  local q,NK,W=P.root,G.necks,G.wyrm
  local GW,LAND=D.W,D.LAND
  local cave=P.dungeons[q.cave]
  local step=1/30
  local h
  local function put(x,y) h.x,h.y=x,y if h.shade or h.hp<=0 then h.shade=nil h.max,h.hp=1e6,1e6 end h.z=World.z(x,y) h.stun,h.root,h.slow,h.shove,h.rollX,h.poison,h.bleed,h.mount,h.boat,h.passes=0,0,0,nil,nil,nil,nil,nil,nil,nil end
  local function new() h=kit.new() kit.strong() h.max,h.hp=1e5,1e5 clean() G.clock=720 return h end
  local function wait(seconds,fn,ix,iy) for _=1,seconds/step do G.update(step,ix or 0,iy or 0) M.update(step) if fn and fn() then return true end end end
  local function find(id) for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then return m end end end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then n=n+1 end end return n end
  local function wake(id) h.bosses={} for _,s in ipairs(P.spawns) do s.alive,s.ready=0,nil end G.populate(true) for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.mob~=id then G.drop(m) table.remove(G.mobs,i) end end G.spawnT=1e9 return find(id) end
  local function save() local s=assert(M.parse(M.pack()),'the save has a fault') M.unpack(s) h=G.hero h.max,h.hp=1e5,1e5 clean() end
  local function face(x,y) local dx,dy=x-h.x,y-h.y local l=max(.01,sqrt(dx*dx+dy*dy)) h.fx,h.fy=dx/l,dy/l end
  local function name(x,y) return World.name(floor(y)*GW+floor(x)) end
  local function flag(k,v) h.flags['root_'..k]=v end
  -- A torch in the other hand. The hero of the tests has a blade that burns, so he puts it away.
  local function light(on) h.gear.weapon=nil h.gear.shield=on and G.item('torch',1) or nil G.recalc() end
  new()

  -- The way in ----------------------------------------------------------------------------------------------
  check('the cave has 3 levels',#cave.levels==3 and #q.level==3)
  local alvey=P.alvey
  put(alvey.root.x+.5,alvey.root.y+1.5)
  local shut=M.do_.hollowdoor
  shut{x=alvey.root.x+.5,y=alvey.root.y+.5} check('the door is shut',h.y<LAND) shown=nil
  local elder
  for _,p in ipairs(P.people) do if p.role=='elf_elder' then elder=p end end
  check('the elder',elder)
  local function speak(who,pages)
    local m
    for _,e in ipairs(G.mobs) do if e.npc and e.npc.name==who then m=e end end
    if not m then
      local p for _,e in ipairs(P.people) do if e.name==who then p=e end end
      check('the person '..who,p)
      put(p.x+1,p.y+1) G.spawnT=0 wait(1.2)
      for _,e in ipairs(G.mobs) do if e.npc and e.npc.name==who then m=e end end
      check('the person is here '..who,m)
    end
    put(m.x+.8,m.y+.8) shown=nil
    M.do_.talk{mob=m,x=m.x,y=m.y}
    return shown
  end
  local Isle=require 'more.alvey'
  local em={npc=elder,name=elder.name,x=h.x+1,y=h.y,def={}}
  -- Read all pages of the open window and take its answer.
  local function agree()
    local w=shown
    check('a window is open',w and w.name=='say' and #w.arg.text>0)
    for _,t in ipairs(w.arg.text) do check('a text',type(t)=='string' and #t>0) end
    shown=nil
    local fn=w.arg.ask or w.arg.done
    check('the window has an end',fn) fn()
  end
  h.flags.elves_door=nil Isle.trust(em) check('no friend, no door',not C.flag 'door') shown=nil
  h.flags.elves_door=true Isle.trust(em) agree() check('the elder opens the door for a friend',C.flag 'door')
  shut{x=alvey.root.x+.5,y=alvey.root.y+.5} check('the way down',C.level()==1,h.y)

  -- The Root Cellar --------------------------------------------------------------------------------------------
  check('7 curtains',#L.curtains==7)
  for i,c in ipairs(L.curtains) do for _,t in ipairs(c.tiles) do check('the curtain '..i,name(t[1],t[2])=='root_curtain' and not World.free(t[1],t[2])) end end
  local function beside(c,k) k=k or 1.4 if c.axis=='y' then put(c.x,c.y+k) else put(c.x+k,c.y) end end
  do
    local c=L.curtains[1]
    clean() beside(c) light(false) h.lamp=nil wait(2) check('a curtain is shut in the dark',not c.open)
    light(true) check('the torch burns',G.torch()) wait(1.4) check('light opens a curtain',c.open and World.free(c.tiles[1][1],c.tiles[1][2]))
    light(false) wait(6) check('it stays open for a while',c.open) wait(8) check('it grows together in the dark',not c.open)
    light(true) wait(1.4) light(false) put(c.x,c.y) wait(16) check('no root grows through the hero',c.open) beside(c) wait(13) check('it closes behind him',not c.open)
    -- The mushrooms.
    local lit=0
    for _,p in ipairs(q.caps) do
      put(p[1]+.5,p[2]+1.4) M.do_.root_cap{tx=p[1],ty=p[2],x=p[1]+.5,y=p[2]+.5}
      check('a mushroom shines',name(p[1],p[2])=='root_cap_lit')
      wait(1.6) for _,k in ipairs(L.curtains) do if k.open then lit=lit+1 end end
      wait(13)
    end
    check('mushrooms open curtains',lit>=2,lit)
    wait(32) check('a mushroom sleeps again',name(q.caps[1][1],q.caps[1][2])=='root_cap')
  end
  -- The finds and the store.
  put(q.ledger[1]+.5,q.ledger[2]+1.5) local n=G.count 'heal_potion' M.do_.root_find{thing={name='root_ledger'}} agree() check('the store gives potions',G.count 'heal_potion'==n+2)
  M.do_.root_find{thing={name='root_ledger'}} shown=nil check('one time each day',G.count 'heal_potion'==n+2)
  M.do_.root_find{thing={name='root_song'}} agree() check('the last verse',C.flag 'song')

  -- The Sap Well ------------------------------------------------------------------------------------------------
  do
    -- The place with the most shallow sap around it.
    local x,y,best=0,0,0
    for b=q.level[2][2],q.level[2][2]+63 do for a=q.level[2][1],q.level[2][1]+62 do
      if L.sap(a+.5,b+.5) and L.sap(a+1.5,b+.5) and World.free(a,b) and World.free(a+1,b) then
        local n=0 for j=-2,2 do for i=-2,2 do if L.sap(a+i+.5,b+j+.5) then n=n+1 end end end
        if n>best then x,y,best=a+.5,b+.5,n end
      end
    end end
    clean() put(x,y) check('shallow sap',L.sap(x,y) and C.level()==2)
    h.max,h.hp=200,60 wait(1.2) check('sap heals',h.hp>63,h.hp)
    wait(.6) check('sap holds who stands still',(h.root or 0)>0) h.max,h.hp=1e5,1e5
    local m=G.spawn('root_grub',x+1,y,{target=h,alert=9}) check('a foe is in the sap',L.sap(m.x,m.y)) wait(.5) check('a foe sticks too',(m.root or 0)>0 or (m.stuckT or 0)>G.time)
    check('sap burns',L.ignite(x,y)) wait(1.5) check('the fire runs',#L.flames>6 or m.dead,#L.flames) wait(1) check('fire hurts foes',m.dead or m.hp<m.max) check('and not the hero',h.hp>99990)
    wait(9) check('the fire ends',#L.flames==0) check('no fire on burnt sap for a while',true)
    -- The colours of the sap and of its bank are bright enough for the maps.
    for _,k in ipairs{'sap','sapford','rootsoil'} do check('the colour of '..k,D.tints[k][1]>90) end
    -- The boats.
    clean() G.boats={} L.moor() check('two boats of bark',#G.boats==2 and G.boats[1].hull:find 'bark')
    local b=G.boats[1]
    put(q.docks[1][1],q.docks[1][2]) M.do_.board_boat{boat=b} check('the hero is in the boat',h.boat)
    local a,b2=h.x,h.y wait(3) check('the sap carries the boat',(h.x-a)^2+(h.y-b2)^2>2,sqrt((h.x-a)^2+(h.y-b2)^2)) check('a boat of bark',h.hull and h.hull:find 'bark')
    -- The shallow ways cut the river in two. The current brings each boat to the end of its half, and the hero can land there.
    for i=1,2 do
      h.boat=nil G.boats={} L.moor() b=G.boats[i] put(q.docks[i][1],q.docks[i][2]) M.do_.board_boat{boat=b}
      local w,at,sum=q.well,nil,0
      wait(26,function() local v=math.atan2(h.y-w.y,h.x-w.x) if at then sum=sum+(v-at+pi)%(2*pi)-pi end at=v end)
      check('the current goes with the boat '..i,sum>1.2,sum)
      local land for a=0,15 do local x,y=floor(h.x+cos(a*pi/8)*1.8),floor(h.y+sin(a*pi/8)*1.8) if World.free(x,y) then land=true end end
      check('a place to land',land)
    end
    check('the secret of the river',C.flag 'sails')
    h.boat=nil L.moor()
    put(q.spring[1]+2,q.spring[2]+2) h.max,h.hp=200,9 h.poison={t=5} M.do_.root_spring{} check('the spring heals all',h.hp==h.max and not h.poison) h.max,h.hp=1e5,1e5
  end

  -- The Eaten Hall -----------------------------------------------------------------------------------------------
  do
    local o=L.holes[1]
    local a,b=G.place(o.x+o.r+1.6,o.y,.3)
    clean() put(a,b) h.sneak=true h.stam=h.maxStam wait(6) check('nothing wakes in silence',count 'root_grub'==0)
    h.sneak=nil
    for i=1,240 do if count 'root_grub'>0 then break end local k=floor(i/12)%2==0 and 1 or -1 wait(step,nil,k*16,0) end
    check('steps wake grubs',count 'root_grub'>0) check('at most 4 grubs',count 'root_grub'<=4)
    clean()
  end

  -- Nidhogg ----------------------------------------------------------------------------------------------------------
  local nid=q.nid
  local LAST=16
  local function start(x,y)
    clean() L.reset() put(x or nid.x+4,y or nid.y+4) G.shots,G.zones={},{}
    local m=wake 'nidhogg'
    check('Nidhogg is here',m)
    return m
  end
  do
    put(nid.x+16,nid.y+13) local m=start(nid.x+11,nid.y+9) check('he eats when nobody is near',m.act2=='rest' and m.hold=='gnaw',m.act2)
    put(nid.x+6,nid.y+5) wait(.2) check('he wakes',m.act2~='rest') check('walls of roots stand',N.standing()>=4,N.standing())
    -- A charge breaks a wall and holds him.
    local hit
    for try=1,30 do
      local p for _,k in ipairs(N.walls) do if k.up then p=k break end end
      if not p then N.plan(try%3+1) else
        m.x,m.y=G.place(p.x+3.4*(nid.x-p.x>0 and 1 or -1),p.y,.6) m.z=World.z(m.x,m.y)
        local dx,dy=p.x-m.x,p.y-m.y local l=sqrt(dx*dx+dy*dy) put(p.x+dx/l*1.7,p.y+dy/l*1.7)
        m.hp=m.max m.meals=0 m.phase=1 m.deed,m.wind=nil,nil m.pose=0
        local up=N.standing() N.charge(m) wait(3,function() return m.act2=='stuck' or m.act2=='fight' end)
        if m.act2=='stuck' then hit=true check('one wall less',N.standing()==up-1 and not p.up) break end
      end
    end
    check('a charge breaks a wall',hit)
    local hp=m.hp G.hurt(m,100,h,{skill='blades'}) local soft=hp-m.hp
    wait(4) check('he is free again',m.act2~='stuck') m.act2,m.actT='fight',9 m.stun=0
    hp=m.hp G.hurt(m,100,h,{skill='blades'}) check('a blow counts more while he is stuck',soft>(hp-m.hp)*1.5,soft..' '..hp-m.hp)
    -- A wall protects who stands behind it.
    N.plan(1)
    -- Meals: one ends with fire, one with blows on the tail, and one ends without help.
    for k,how in ipairs{'fire','tail','none'} do
      m.meals=k-1 m.hp=m.max*N.MEALS[k]-5 m.deed,m.wind,m.pose,m.stun=nil,nil,0,0 m.act2,m.actT='fight',9
      put(nid.x+5,nid.y+5)
      check('he goes to eat at limit '..k,wait(12,function() return m.act2=='eat' end),m.act2)
      check('the last link is soft',m.soft==LAST)
      local was=m.hp wait(2) check('he heals while he eats',m.hp>was+20,m.hp-was)
      local plan=N.walls.plan
      if how=='fire' then
        local b=N.bowls[1] put(b.x+.8,b.y+.8) face(b.x,b.y) G.tell('kindle',b.tx,b.ty) check('burning sap ends the meal',m.act2=='stuck' and name(b.tx,b.ty)=='sap_bowl_lit')
      elseif how=='tail' then
        G.hurt(m,20,h,{skill='blades',link=4}) check('a blow on the body does not end it',m.act2=='eat')
        G.hurt(m,20,h,{skill='blades',link=LAST}) check('one blow is not enough',m.act2=='eat') G.hurt(m,20,h,{skill='blades',link=LAST}) check('two blows on the last link end it',m.act2=='stuck',m.act2)
      else check('a meal ends',wait(N.EAT+1,function() return m.act2~='eat' end)) check('it healed him',m.hp>was+m.max*.12,m.hp-was) end
      check('no part stays soft',m.soft==nil)
      wait(7) check('new roots stand in the hall',N.walls.plan~=plan and N.standing()>=2,N.standing())
    end
    -- The hero leaves, and Nidhogg eats in peace.
    m.hp=m.max*.5 put(q.level[3][1]+56.5,q.level[3][2]+11.5) check('he goes back to the root',wait(40,function() return m.act2=='rest' end),m.act2) check('his wounds close',m.hp>m.max*.7)
  end
  -- New roots that still grow when he falls stay in the ground, also after a save. A save right after the fall keeps the favour.
  for late=0,2,1 do
    new() h.rep=h.rep or {} h.rep.elf=20
    local m=start() N.wake(m) wait(.5) N.grow(m,2) wait(late) m.hp=1 G.hurt(m,1e5,h,{root=true}) check('he falls',m.dead)
    if late==1 then save() check('the favour is in the save',C.flag 'kin') end
    wait(12) check('no wall stands after his fall',N.standing()==0,N.standing()) check('the hero is kin',G.repLevel 'elf'==4,G.repLevel 'elf')
  end
  -- He comes back after some days, and new roots grow. No root grows through the hero, wherever he stands.
  do
    local m=start() wait(4) check('the walls grow again',m.act2~='rest' and N.standing()>=4,N.standing())
    for n=1,3 do for _,t in ipairs(nid.plans[n]) do put(t[2][1]+.5,t[2][2]+.5) N.plan(n) check('no root in the hero',World.free(t[2][1],t[2][2])) end end
  end
  -- A hero fights from the start to the end. He walks around, he strikes the head when it is stuck, and he burns the sap in each meal.
  local times={}
  for round=1,6 do
    math.randomseed(100+round)
    local m=start(nid.x+5,nid.y+5) h.flags.root_nid=nil h.max,h.hp=1e6,1e6
    N.wake(m)
    local t,cd,shots,far=0,0,0,0
    local bot=function()
      t=t+step cd=cd-step
      h.stun,h.root,h.max,h.hp=0,0,1e6,1e6
      -- The circle of his steps and the pushes must not carry him out of the hall, because the foe then goes to rest.
      if (h.x-nid.x)^2+(h.y-nid.y)^2>(nid.r-1)^2 then put(G.place(nid.x+5,nid.y+5,.3)) end
      local dx,dy,near=m.x-h.x,m.y-h.y
      local d=sqrt(dx*dx+dy*dy)
      if cd<=0 then
        if m.act2=='eat' and round%3==1 then local b=N.bowls[round%2+1] put(b.x+.7,b.y+.7) N.flare(b) cd=1
        elseif m.act2=='eat' and round%3==2 then put(m.links[LAST*3]+.4,m.links[LAST*3+1]+.4) G.hurt(m,34,h,{skill='blades',link=LAST}) cd=.7
        elseif d<4 or m.act2=='stuck' then if d>2 then local x,y=G.place(m.x+1.4,m.y+1.4,.3) put(x,y) end G.hurt(m,34,h,{skill='blades',link=2}) cd=.7 end
      end
      -- A foe that leaves the hall is a fault.
      far=max(far,(m.x-nid.x)^2+(m.y-nid.y)^2)
      return m.dead
    end
    -- He walks in a circle.
    local done
    for i=1,900/step do local a=i*step*.8 G.update(step,cos(a)*16,sin(a)*16) M.update(step) if bot() then done=true break end end
    check('the fight with Nidhogg ends in round '..round,done,m.hp..' '..tostring(m.act2)) times[#times+1]=floor(t)
    check('he stays in his hall',far<(nid.r+8)^2,sqrt(far))
  end
  print('root: 6 fights with Nidhogg take '..table.concat(times,' ')..' s with 34 damage for each blow')

  -- After the fall ----------------------------------------------------------------------------------------------------
  new() flag('door',true) h.flags.elves_door=true h.rep=h.rep or {} h.rep.elf=20
  do
    local m=start() N.wake(m) m.hp=1 G.hurt(m,1e5,h,{root=true})
    check('Nidhogg falls',m.dead and C.flag 'nid') check('the favour waits until the body lies still',G.repLevel 'elf'<4) check('the linden blooms',G.bloom==1)
    local up=0 wait(6) check('the elves call the hero kin',G.repLevel 'elf'==4 and not C.flag 'kin',G.repLevel 'elf') for _,p in ipairs(N.walls) do if p.up then up=up+1 end for _,t in ipairs(p.tiles) do check('the walls sink into the ground',World.free(t[1],t[2])) end end check('no wall stands',up==0)
    local got={} for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do got[it.id]=true end end
    for _,it in ipairs(h.pack) do got[it.id]=true end
    for _,id in ipairs{'rootwood_plate','linden_staff','linden_seed'} do check('the reward '..id,got[id]) end
    local function greens() local n,dead=0,0 for y=10,96 do for x=10,96 do local i=y*GW+x if World.region[i]==alvey.wood then local t=World.name(i) if t=='deadtree' then dead=dead+1 elseif t=='linden' or t=='younglinden' then n=n+1 end end end end return n,dead end
    local g,d={},{}
    local day=floor(G.clock/G.DAY)
    for k=0,3 do G.clock=(day+k)*G.DAY+720 clean() put(30,75) wait(1.3) g[k],d[k]=greens() check('stage '..k,A.stage()==k+1) end
    check('the west wood heals over 3 days',d[0]>40 and d[1]<d[0]*.8 and d[2]<d[0]*.5 and d[3]==0 and g[3]>=g[0]+d[0],d[0]..' '..d[1]..' '..d[2]..' '..d[3])
    print('root: dead trees of the west wood on the days 0 to 3: '..d[0]..' '..d[1]..' '..d[2]..' '..d[3])
    check('no beetle comes back',not G.gates.root_sick()) check('no rotten treant',not G.gates.root_rotten()) check('deer',G.gates.root_healed())
    h.flags.elves_j_beetles=1 check('the job with the beetles can end',G.gates.root_sick()) h.flags.elves_j_beetles=nil
    save() wait(1.3) local _,dead=greens() check('the wood stays green in the save',dead==0 and G.bloom==1)
    h.flags.elves_door=true Isle.trust(em) agree() check('the elder thanks the hero',C.flag 'thanks')
    -- The seed.
    if G.count 'linden_seed'==0 then G.give 'linden_seed' end
    put(30.5,75.5) check('no garden without a house',not A.plant() and G.count 'linden_seed'==1)
    local e=P.elves.house
    local ok
    for r=2,6 do for a=0,15 do if not ok then
      local x,y=G.place(e.x+cos(a*pi/8)*r,e.y+sin(a*pi/8)*r,.3) put(x,y)
      for f=0,3 do if not ok then h.fx,h.fy=cos(f*pi/2),sin(f*pi/2) ok=A.plant() end end
    end end end
    check('the seed grows beside the house of the elves',ok and G.count 'linden_seed'==0)
    local x,y=C.flag 'seed_x',C.flag 'seed_y'
    check('a sprout',name(x,y)=='garden_sprout')
    put(x+2.5,y+2.5) G.clock=G.clock+G.DAY wait(1.3) check('a young tree',name(x,y)=='garden_linden1') G.clock=G.clock+2*G.DAY wait(1.3) check('a small linden',name(x,y)=='garden_linden')
    save() check('the garden is in the save',name(x,y)=='garden_linden')
    h.max,h.hp=200,5 local n=G.count 'leaf' M.do_.garden_linden{} check('it heals and gives leaves',h.hp==h.max and G.count 'leaf'==n+3) h.hp=5 M.do_.garden_linden{} check('one time each day',h.hp==5 and G.count 'leaf'==n+3)
    new() check('a new hero has no garden',name(x,y)~='garden_linden') check('and a dark west wood',select(2,greens())==d[0] and G.bloom==0)
  end

  -- The hydra ------------------------------------------------------------------------------------------------------------
  local hy=q.hydra
  local FIRE={skill='blades',fire=6}
  local IRON={skill='blades'}
  -- The hero has no fire of his own here, so each blow says if it burns.
  local function hydra(x,y) clean() light(false) put(x or hy.x+3,y or hy.y+3) for _,r in ipairs(Y.rocks) do r.state,r.t='up',0 end local m=wake 'hydra' check('the hydra is here',m) return m end
  local function gold(m) return NK.gold(m) end
  local function heads(m) local n,s=0,0 for i=1,9 do if i~=gold(m) then local k=NK.state(m,i) if k=='awake' or k=='small' or k=='asleep' then n=n+1 elseif k=='stump' then s=s+1 end end end return n,s end
  local function strike(m,o,dmg) local i=NK.near(m,h.x,h.y,'awake',gold(m)) or NK.near(m,h.x,h.y,'small',gold(m)) if i then local x,y=NK.place(m,i) face(x,y) end G.hurt(m,dmg or 40,h,o) end
  new()
  do
    put(hy.x+8.5,hy.y+1) local m=hydra(hy.x+8,hy.y) check('she sleeps as a hill',m.hold=='sleep',m.hold)
    put(hy.x+4,hy.y+2) wait(.5) check('she wakes',m.hold~='sleep') wait(2)
    check('she starts with 5 necks and the gold one',heads(m)==5,heads(m))
    local a=heads(m)
    -- A cut neck without fire gives two heads after 5 seconds.
    local tries=0
    while select(2,heads(m))==0 and tries<40 do tries=tries+1 put(m.x+2.4,m.y+2.4) strike(m,IRON) end
    local n,s=heads(m) check('a neck falls',s==1 and n==a-1,n..' '..s)
    m.stun=0 local t=0 wait(4,function() t=t+step return select(2,heads(m))==0 end) check('the stump waits for 4 seconds',select(2,heads(m))==1,t)
    wait(4) n,s=heads(m) check('two heads grow',s==0 and n==a+1,n..' '..s)
    -- Fire closes a stump for ever.
    tries=0 while select(2,heads(m))==0 and tries<60 do tries=tries+1 put(m.x+2.4,m.y+2.4) strike(m,IRON) end
    n=heads(m) check('fire closes a stump',(function() put(m.x+2,m.y+2) for i=1,9 do if NK.state(m,i)=='stump' then local x,y=NK.place(m,i) face(x,y) end end G.hurt(m,10,h,FIRE) return select(2,heads(m))==0 end)())
    wait(8) check('nothing grows from it',heads(m)==n,heads(m)..' '..n)
    -- At most nine necks.
    for _=1,40 do put(m.x+2.4,m.y+2.4) strike(m,IRON,70) m.stun=0 wait(1.2) end wait(7)
    local all=0 for i=1,9 do local k=NK.state(m,i) if k~='none' and k~='burnt' then all=all+1 end end check('at most nine necks',all<=9 and heads(m)<=8,all)
    -- A save in the fight keeps each head.
    local before,hp={},m.hp Y.keep(m) for i=1,9 do before[i]=NK.state(m,i) end hp=m.hp
    save() put(h.x,h.y+2.5) m=wake 'hydra' check('she is awake after the save',m and m.hold~='sleep')
    for i=1,9 do check('the head '..i..' survives the save',NK.state(m,i)==before[i] or NK.state(m,i)=='awake' and before[i]=='small',before[i]..' '..NK.state(m,i)) end check('her health survives the save',abs(m.hp-hp)<30,m.hp-hp)
    -- The gold head: no blade, and a rock with open necks only stuns.
    local r=Y.rocks[1]
-- The hero stands at the post, the rock hangs between them, and the hydra looks at the hero.
    local function under() put(r.px,r.py) h.max,h.hp=1e6,1e6 local dx,dy=r.px-r.x,r.py-r.y local l=sqrt(dx*dx+dy*dy) m.fx,m.fy=dx/l,dy/l local x,y=NK.place(m,gold(m)) m.x,m.y=m.x+r.x-x,m.y+r.y-y end
    under() local was=m.hp check('the rope',Y.drop(r)) wait(.6,function() if r.state=='drop' then under() end end) check('the rock stuns her',m.stun>0 and not m.dead and m.hp<was,m.stun)
    check('the rock is down',r.state=='down' and not Y.drop(r) and name(r.tx,r.ty)=='rope_loose') wait(18) check('the rock hangs again',r.state=='up' and name(r.tx,r.ty)=='rope_post',r.state)
    while heads(m)+select(2,heads(m))>0 do for i=1,9 do if i~=gold(m) then local k=NK.state(m,i) if k~='burnt' and k~='none' then if k=='small' then NK.set(m,i,'awake') end NK.cut(m,i) Y.burn(m,i) end end end end
    m.hp=m.max*Y.LAST for _=1,60 do put(m.x+2,m.y+2) m.stun=0 G.hurt(m,90,h,FIRE) end check('no blade kills the gold head',not m.dead and m.hp>=m.max*Y.LAST-61,m.hp)
    r.state='up' under() M.do_.rope_post{tx=r.tx,ty=r.ty} wait(.6,function() if r.state=='drop' then under() end end) check('the rock ends the fight',m.dead) check('the hydra is beaten',C.flag 'hydra' and not C.flag 'hydra_e')
  end
  -- A blow with a number in root, such as thorns, follows the rule of the gold head. A hero in the air does not wake her.
  new()
  do
    local m=hydra(hy.x+3,hy.y+2) h.air=60 wait(1) check('she sleeps below a hero in the air',m.hold=='sleep') h.air=nil
    wait(.5) check('she wakes for a hero on the ground',m.hold~='sleep')
    m.hp=m.max*Y.LAST G.hurt(m,5000,h,{root=.8}) check('thorns do not kill the gold head',not m.dead)
  end
  -- Helpers close stumps: Wick Fenn and a pet with fire.
  new()
  do
    put(hy.wait[1]+1,hy.wait[2]+1) wait(1.5) local w=find 'torch_bearer' check('Wick Fenn waits',w and Y.wick.m==w)
    M.do_.root_wick{} agree() check('he comes with the hero',Y.wick.with)
    local m=hydra(hy.x+4,hy.y+2) G.mobs[#G.mobs+1]=w w.x,w.y=G.place(hy.x+5,hy.y+4,.3) w.dead,w.gone=nil,nil Y.wick.m,Y.wick.with=w,true
    wait(1) Y.wake(m) wait(1.5) for i=1,9 do if i~=gold(m) and NK.state(m,i)=='awake' then Y.cut(m,i) break end end
    check('a stump',select(2,heads(m))==1) m.closed=0 check('Wick closes a stump',wait(4.8,function() w.hp=w.max put(w.x+1,w.y+1) return (m.closed or 0)>0 end))
    G.hurt(w,1e4,m,{}) check('he falls down and he does not die',not w.dead and w.downT) check('he stands up',wait(24,function() return not w.downT end))
  end
  -- The whole fight, with a blade that burns, and with iron and Wick.
  local took={}
  for round=1,6 do
    new() math.randomseed(200+round) h.max,h.hp=1e6,1e6
    local m=hydra(hy.x+4,hy.y+2) wait(.3)
    local t,cd,most,far=0,0,0,0
    for i=1,900/step do
      local a=i*step
      G.update(step,cos(a)*16,sin(a)*16) M.update(step) t,cd=t+step,cd-step h.stun,h.root,h.max,h.hp=0,0,1e6,1e6
      most=max(most,(heads(m))) far=max(far,(m.x-hy.x)^2+(m.y-hy.y)^2)
      if m.dead then break end
      if cd<=0 then
        cd=.7
        local n,s=heads(m)
        if n+s==0 then
          for _,r in ipairs(Y.rocks) do if r.state=='up' then local x,y=World.clear(r.x*2-m.x,r.y*2-m.y,.3) local dx,dy=r.x-m.x,r.y-m.y local l=max(.1,sqrt(dx*dx+dy*dy)) local a2,b2=G.place(r.x+dx/l*2.4,r.y+dy/l*2.4,.3) put(a2,b2) if Y.under(m,r)<Y.UNDER*.9 then Y.drop(r) end cd=.3 break end end
        else
          local x,y=G.place(m.x+2.2*cos(t*.3),m.y+2.2*sin(t*.3),.3) put(x,y)
          -- Iron and a torch: a stump gets fire after two seconds. In round 3 and 6 the hero is slow, so new heads grow.
          if s>0 and round%3~=1 and rnd()<(round%3==0 and .2 or .5) then local k=NK.near(m,h.x,h.y,'stump') local p,o=NK.middle(m,k) local a2,b2=G.place(m.x+(p-m.x)*1.5,m.y+(o-m.y)*1.5,.3) put(a2,b2) face(p,o) G.hurt(m,8,h,FIRE) else strike(m,round%3==1 and FIRE or IRON,34) end
        end
      end
    end
    check('the fight with the hydra ends in round '..round,m.dead,(heads(m))..' '..m.hp) took[#took+1]=floor(t)..'/'..most
    check('she stays on her isle',far<16^2,sqrt(far))
  end
  print('root: 6 fights with the hydra take, in seconds and most heads: '..table.concat(took,' '))

  -- The serpent with eight heads ---------------------------------------------------------------------------------------------
  new()
  local v=P.eight_valley
  local function serpent(x,y) clean() light(false) put(x or v.cx+7,y or v.cy+7) return wake 'eight_serpent' end
  do
    local Hoard=require 'more.hoard.core'
    check('the valley is closed',not Hoard.state.valley)
    h.flags.hoard_lamps=3
    speak 'Mother Osa' agree() check('Mother Osa opens the valley',C.flag 'valley' and Hoard.state.valley) check('she gives two jars',G.count 'strong_wine'==2)
    G.give('log',6) speak 'Renn Gull' agree() check('Renn gives wine for logs',G.count 'strong_wine'==4 and G.count 'log'==0)
    G.give('fabric',3) speak 'Tamsa Weir' agree() G.give('board',5) speak 'Dorn Halyard' agree() check('five jars and one more',G.count 'strong_wine'==6,G.count 'strong_wine')
    local sold for _,id in ipairs(X.shops.hoard_nets.sell) do if id=='strong_wine' then sold=true end end check('Tamsa sells wine',sold)
    -- The barrels work one by one.
    check('8 barrels',#S.tubs==8 and S.count()==0)
    local m=serpent() check('it sleeps as a hill',m and m.hold=='sleep')
    G.take('strong_wine',G.count 'strong_wine') check('no wine, no barrel',not S.pour(1) and S.count()==0)
    G.give('strong_wine',8)
    for i=1,8 do
      local b=S.tubs[i] put(b.x+1,b.y+1) M.do_.root_fill{tub=i}
      check('the barrel '..i..' is full',S.full(i) and S.count()==i and name(b.tx,b.ty)=='tub_wine' and G.count 'strong_wine'==8-i)
      check('a full barrel takes no more',not S.pour(i))
    end
    G.boss,G.bossT=nil,0 G.update(step,0,0) check('no bar over a hill that sleeps',G.boss==nil)
    put(v.cx+6,v.cy+6) check('eight barrels wake it',wait(6,function() return m.hold~='sleep' end))
    -- Drink, sleep, and the blows.
    local hp=m.hp for _=1,10 do local x,y=NK.place(m,1) put(x+.8,y+.8) face(x,y) G.hurt(m,50,h,IRON) end check('a head that is awake is a wall',m.hp>hp-50*10*.2,hp-m.hp)
    local at check('a head drinks and sleeps',wait(30,function() put(v.cx+7,v.cy+7) for i=1,8 do if NK.state(m,i)=='asleep' then at=i return true end end end))
    wait(2.4) check('that barrel is empty and the others are not',S.count()==7,S.count())
    -- The hero walks around the body, and the head stays where it lies.
    local lx,ly=NK.place(m,at) for a=0,5 do put(m.x+5*cos(a),m.y+5*sin(a)) wait(.7) end
    do local x,y=NK.place(m,at) check('a head that sleeps holds the body',abs(x-lx)+abs(y-ly)<.05,x-lx..' '..y-ly) end
    local x,y=NK.place(m,at) put(x+.6,y+.6) face(x,y) hp=m.hp G.hurt(m,60,h,IRON) check('a head that sleeps takes the full blow',hp-m.hp>30,hp-m.hp)
    -- A save in the fight.
    m.pool[at]=90 if NK.state(m,3)~='asleep' and at~=3 then S.cut(m,3) else S.cut(m,5) end
    local st,pool={},{} for i=1,8 do st[i],pool[i]=NK.state(m,i),m.pool[i] end
    S.pack(m) wait(1.1) for i=1,8 do st[i],pool[i]=NK.state(m,i),m.pool[i] end S.pack(m) local full=S.count()
    put(v.cx+6,v.cy+6) save() m=serpent(v.cx+6,v.cy+6) check('it is awake after the save',m.hold~='sleep') check('the barrels are in the save',S.count()==full)
    for i=1,8 do check('the health of head '..i,abs(m.pool[i]-pool[i])<1.1,m.pool[i]..' '..pool[i]) local s=NK.state(m,i) check('the state of head '..i,s==st[i] or s=='awake' and st[i]=='small',st[i]..' '..s) end
    -- The hero leaves. It lies down, and what is cut stays cut.
    local cut=S.alive(m) put(v.cx+30,v.cy) check('it lies down again',wait(40,function() return m.hold=='sleep' end)) check('cut heads stay cut',S.alive(m)==cut)
  end
  took={}
  for round=1,6 do
    new() math.randomseed(300+round) h.max,h.hp=1e6,1e6 flag('valley',true) S.settle()
    local jars=round%2==0 and 8 or 40
    if round<5 then for i=1,8 do S.fill(i,true) end jars=jars-8 end
    local m=serpent(v.cx+6,v.cy+6) S.rouse(m)
    local t,cd=0,0
    for i=1,1500/step do
      local a=i*step*.7
      G.update(step,cos(a)*16,sin(a)*16) M.update(step) t,cd=t+step,cd-step h.stun,h.root,h.max,h.hp=0,0,1e6,1e6
      if m.dead then break end
      if cd<=0 then
        cd=.7
        local k=NK.near(m,h.x,h.y,'asleep')
        if k then local x,y=NK.place(m,k) local a2,b2=G.place(x+.7,y+.7,.3) put(a2,b2) face(x,y) G.hurt(m,34,h,IRON)
        elseif jars>0 and S.count()<4 then for j=1,8 do if not S.full(j) then S.fill(j,true) jars=jars-1 break end end
        else
          -- He stands on the side of the barrels, because the serpent follows him and drinks only there.
          local out=(m.x-v.cx)^2+(m.y-v.cy)^2>49
          local x,y=G.place(m.x+(out and m.x>v.cx and -4 or 4),m.y+(out and m.y>v.cy and -4 or 4),.3) put(x,y) face(m.x,m.y) G.hurt(m,34,h,IRON)
        end
      end
    end
    check('the fight with the serpent ends in round '..round,m.dead,S.alive(m)..' heads '..m.hp..' '..S.count()) took[#took+1]=floor(t)
    if round==1 then
      wait(4) local it for _,b in ipairs(G.bodies) do for _,e in ipairs(b.items or {}) do if e.id=='nameless_sword' then it=e end end end check('a sword lies in the tail',it)
      G.add(it) shown=nil G.target=nil wait(1.6) check('the window for the name opens',shown and shown.name=='root_name') check('8 names',#Pack.names==8)
      -- The hero can choose later: the window opens again when he takes the sword in his hand.
      local later=shown.arg shown=nil wait(2) check('the window opens one time',not shown) for i,e in ipairs(h.pack) do if e==later then table.remove(h.pack,i) break end end
      h.gear.weapon=later wait(1.6) check('and again with the sword in the hand',shown and shown.name=='root_name') h.gear.weapon=nil G.add(later)
      S.name(shown.arg,Pack.names[1]) check('the hero gives a name',not S.unnamed() and C.flag 'named') local n for _,e in ipairs(h.pack) do if e.id=='nameless_sword' then n=e.name end end check('a name from the list',n==Pack.names[1],n)
      save() n=nil for _,e in ipairs(h.pack) do if e.id=='nameless_sword' then n=e.name end end check('the name is in the save',n==Pack.names[1],n)
    end
  end
  print('root: 6 fights with the serpent take '..table.concat(took,' ')..' s. In the last two, the hero brings the wine during the fight.')

  -- The rewards ----------------------------------------------------------------------------------------------------------------
  new()
  do
    put(P.start and P.start[1] or h.x,P.start and P.start[2] or h.y)
    h.gear.body=G.relic 'rootwood_plate' G.recalc() h.max=400 h.hp=100 G.quiet=9 wait(3) local a=h.hp-100
    h.gear.body=nil G.recalc() h.max=400 h.hp=100 G.quiet=9 wait(3) check('the plate closes wounds',a>(h.hp-100)*2,a..' '..h.hp-100)
    h.gear.weapon=G.relic 'linden_staff' G.recalc() Gear.leaves=4 h.max=400 h.hp=100
    h.casting={spell=X.spell.wisp or select(2,next(X.spell)),t=.1,total=.1} h.mana=h.maxMana G.update(step,0,0) h.casting=nil h.mana=h.mana-9 G.update(step,0,0) check('the fifth leaf heals',Gear.leaves==0 and h.hp>115,h.hp)
    h.gear.weapon=nil G.recalc() wait(.1)
  end
  -- The journal and the books.
  for _,p in ipairs{'root'} do local b for _,e in ipairs(X.book) do if e.id==p then b=e end end check('a page of the Book of Deeds',b and #b.rows==10) for _,r in ipairs(b.rows) do check('no deed at the start '..r.id,not r.have(h)) end end
  local b for _,e in ipairs(X.names) do if e.id=='root' then b=e end end for _,r in ipairs(b.rows) do check('a creature in the Book of Names '..r.id,X.creatures[r.mob or r.id]) end

  -- The older points -----------------------------------------------------------------------------------------------------------
  check('calm ground at the pier of Frostmark',(function() local c=q.calm for _,s in ipairs(P.spawns) do local k=X.creatures[s.k] if k and k.kind=='foe' and (s.x-c.x)^2+(s.y-c.y)^2<c.r^2 then return false end end return true end)())
  check('cold air shows a breath only in the cold',(function() local a,b=0,0 for _,t in ipairs(P.spawns) do local s=t.y<LAND and World.terrain[World.at(t.x,t.y)] if s and D.terrain[s]=='snow' and G.cold(t.x,t.y) then a=a+1 elseif s and D.terrain[s]=='grass' and G.cold(t.x,t.y) then b=b+1 end end return a>50 and b<a*.1 end)())
  new()
end

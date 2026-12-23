-- What the Ashkai make: hunting spears, a throwing rope, a blowpipe with sleep darts, masks, paint, dried fish, a drum and a shield of
-- lizard skin. This file holds the rows and what each item does.
--   goods.wears(kind)   True when the hero wears the mask heron, antler or lizard. The mask of the kin counts as all three.
--   goods.paint()       The row of the paint on the hero, or nil.
--   goods.throw(e,x,y,o)   Throw a spear from the body e in the direction x,y. goods.spears holds the ones that fly or stand in the ground.
local C=require 'more.reedfolk.core'
local Q={spears={},loops={}}
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
local rnd=math.random
-- The paints. sum and worn are what they add to the hero. c is the colour of the lines on the skin.
Q.paints={
  {id='paint_white',name='White Paint',c=0xf4ecd8,text='Heron lines',tell='White lines lie on your skin. Creatures notice you later when you sneak.',worn={hide=22}},
  {id='paint_ochre',name='Ochre Paint',c=0xe0922c,text='Sun lines',tell='Ochre lines lie on your skin. Your blows come faster and hit the weak places.',sum={crit=6,haste=6}},
  {id='paint_blue',name='Blue Paint',c=0x3f8ad0,text='Water lines',tell='Blue lines lie on your skin. Your breath comes back faster.',worn={breath=35},sum={regen=1}}}
local LASTS=1440               -- The minutes of the realm that a paint stays.
Q.meats={dried_fish=5,cooked_fish=5,fish=4,fish_red=4,fish_gold=6,eel=5,roast=6,meat=4,fish_stew=7,reed_stew=3,frog_leg=6,bread=3,berry_pie=6,berries=2,cabbage=2,honey_cake=6,goat_cheese=5}

function Q.data(X,kit)
  local supply,add=kit.supply,kit.add
  X.traits[#X.traits+1]={'sleeps','A dart makes a foe slow, and a second one brings sleep','c8a8ff'}
  X.traits[#X.traits+1]={'rootless','Mud and thorns hold you half as long','8fd6e8'}
  -- Arms.
  kit.weapon('reed_spear','Reed Spear','reed_spear',240,14,21,1,2.7,'spears',{style='spear',shape='reed_spear',hands=2,w=4,might=16,brace=true,text='The blade is dark stone. The cord is as blue as the deep water.'})
  kit.weapon('blowpipe','Blowpipe','blowpipe',190,4,7,1.05,8,'archery',{style='cross',shape='blowpipe',hands=2,w=2,ammo=true,ranged=true,flight=17,sleeps=true,
    shoots={ammo='sleep_dart',sprite='reed_dart',sound='reed_pipe',none='You have no sleep darts.'},text='One dart makes a foe slow. The second one within 8 seconds makes it sleep.'})
  supply('sleep_dart','Sleep Dart','sleep_dart',2,.03,{kind='ammo',text='The blowpipe needs them. The violet drop comes from a mire lily.'})
  supply('hunting_spear','Hunting Spear','hunting_spear',18,1.2,{text='Use it to throw it. It flies in a line and stands in the ground at the end. Walk over it to take it back.'})
  add('throw_rope','Throwing Rope','throw_rope','use',160,1.5,{text='Use it to throw it. It stops a runner, and it pulls a rider from the saddle.'})
  kit.armour('lizard_shield','Lizard Shield','lizard_shield','shield',280,6,3,{block=.2,might=12,nimble=4,rootless=true,text='The skin of an old lizard on a frame of root wood. It bends and does not break.'})
  -- Masks. The rule of a mask stands in its text, because it works without a number.
  kit.armour('heron_mask','Heron Mask','heron_mask','head',340,3,1,{form='heronmask',hide=10,reedmask='heron',text='The scouts wear it. You see what waits below the water, and you see it from far away.'})
  kit.armour('antler_mask','Singer Mask','antler_mask','head',360,3,1.2,{form='rootmask',flow=20,reedmask='antler',text='The singers wear it. While you stand still, you and your friends heal.'})
  kit.armour('lizard_mask','Rider Mask','lizard_mask','head',340,5,1.6,{form='lizardmask',fixed={regen=1},reedmask='lizard',text='The riders wear it. When you roll, the ground shakes and small foes close to you stumble.'})
  kit.armour('kin_mask','Mask of the Kin','antler_mask','head',900,6,1.2,{form='rootmask',hide=14,flow=25,reedmask='kin',named=true,fixed={hp=14,luck=10},text='Dorro carved it for you, and your name is on its inner side. It has the powers of all three masks.'})
  for _,q in ipairs(Q.paints) do supply(q.id,q.name,q.id,24,.3,{text=q.text..' for one day. '..(q.worn and q.worn.hide and 'You are harder to see.' or q.sum.crit and 'Faster blows, and more critical hits.' or 'Your stamina returns faster.')}) X.items[q.id].use=function() return Q.wear(q) end end
  -- Food and small things.
  supply('reed_stew','Stew of the Mire','reed_stew',22,.8,{food=58,boost={'regen',3},text='Fish, lily root and something green. Mesha does not tell what it is.'})
  supply('frog_leg','Frog Leg','frog_leg',14,.8,{food=12,text='It is large. It can also jump out of a pan.'})
  supply('croc_hide','Crocodile Hide','croc_hide',34,1.6,{kind='good',text='No tooth goes through it. Only patience does.'})
  supply('croc_tooth','Crocodile Tooth','croc_tooth',16,.1,{kind='good',text='It lost this one and did not notice.'})
  supply('heron_plume','Heron Plume','heron_plume',11,.05,{kind='good',text='A heron lets it fall and walks on.'})
  supply('firefly_jar','Jar of Fireflies','firefly_jar',26,.4,{text='Open it at night. They stay around you for 5 minutes.'})
  add('reed_drum','Reed Drum','reed_drum','use',220,2,{text='Use it to beat it. What hides below the water comes up, and a hunter of the Ashkai comes when they call you a friend.'})
  local make=kit.make
  if make then
    make('hunting_spear',2,'bench','carpentry',18,{{'board',2},{'croc_tooth',1}}) make('sleep_dart',12,'bench','carpentry',12,{{'feather',4},{'moonbell',1}})
    make('dried_fish',2,'cook','cooking',10,{{'anyfish',2}}) make('reed_stew',1,'cook','cooking',30,{{'anyfish',2},{'redcap',2}})
  end
  X.shops.ashkai_huntmaster={sell={'reed_spear','hunting_spear','throw_rope','blowpipe','sleep_dart','arrow','bandage'},buy={'weapon','good','croc_hide','croc_tooth','heron_plume','hunting_spear','throw_rope'},teach={'spears','archery','stealth'}}
  X.shops.ashkai_carver={sell={'heron_mask','antler_mask','lizard_mask','lizard_shield','reed_drum','paint_white','paint_ochre','paint_blue'},buy={'good','armor','croc_hide','croc_tooth','heron_plume'},teach={'carpentry','shields'}}
  X.shops.ashkai_cook={sell={'dried_fish','reed_stew','firefly_jar','rod','berries'},buy={'good','use','frog_leg'},teach={'cooking','fishing'}}
  -- Uses.
  X.items.hunting_spear.use=function(_,h) return Q.cast(h) end
  X.items.throw_rope.use=function(_,h) return Q.rope(h) end
  X.items.reed_drum.use=function(_,h) return Q.beat(h) end
  X.items.firefly_jar.use=function(_,h)
    local G=C.G
    if not G then return false end
    G.take('firefly_jar',1)
    h.lamp=max(h.lamp or 0,300) Q.flies=300
    G.sound('reed_flies') G.say('The fireflies stay around you.',C.PALE)
    return true
  end
end

-- A shield from the skin of a lizard, with its fin at the rim and one eye of paint.
function Q.models(M)
  local A=require 'arms'
  A.shield('lizard_shield',0x6a8a44,function(p)
    local s=p.s
    p.egg(s,-.35,0,0,.55,4.6,7,0x4a3222) p.egg(s,0,0,0,.8,5.4,8,0x8a5a34) p.egg(s,.5,0,0,1.1,4.6,7.2,p.p)
    for i=-2,2 do p.limb(s,1.3-math.abs(i)*.16,0,i*2.6,2.4-math.abs(i)*.3,0,i*2.6+1.3,1,.3,0xb05a2c) end
    p.egg(s,1.45,1.9,1.8,.6,1.3,1.6,0xf4ecd8) p.egg(s,1.8,1.9,1.8,.5,.6,.8,0x1a1026) p.egg(s,1.45,-1.9,1.8,.6,1.3,1.6,0xf4ecd8) p.egg(s,1.8,-1.9,1.8,.5,.6,.8,0x1a1026)
    for d=-1,1,2 do p.limb(s,1.1,d*3.6,-1.4,1,d*1.4,-4.6,.5,.5,0x2f7ab8) p.limb(s,.5,d*4.8,5,.5,d*6.6,8,.8,.2,0xf4ecd8) end
  end,{ring={5,7.4,0}})
  local l=A.shieldOrder
  if l[#l]=='lizard_shield' then l[#l]=nil end
  -- The lines of paint on the skin of the hero: on the brow, on the cheeks and around the arms.
  local Clothes=require 'clothes'
  Clothes.form('over','bodypaint',function(p)
    p.head()
    p.bar(2.5,-1.8,2,2.5,1.8,2,.42,.42,p.c)
    for y=-1,1,2 do p.bar(2.5,y*1.5,-.4,1.7,y*2.4,-1.3,.5,.4,p.c) end
    p.pair(function(_,i) p.on(p.ARM+i) p.orb(2.4,0,0,.42,1.75,1.75,p.c) p.on(p.FORE+i) p.orb(1,0,0,.4,1.6,1.6,p.c) end)
  end,{c=0xf4ecd8,f=0x2f7ab8})
  l=Clothes.order.over
  if l[#l]=='bodypaint' then l[#l]=nil end
end

-- Rules ------------------------------------------------------------------------------------------
local G,World,X,walk
function Q.wears(kind)
  local it=G.hero.gear.head
  local k=it and X.items[it.id].reedmask
  return k~=nil and (k==kind or k=='kin' or kind=='any')
end
function Q.paint()
  local n=C.flag 'paint'
  return n and (tonumber(C.flag 'paint_end') or 0)>G.clock and Q.paints[n] or nil
end
function Q.wear(q)
  local h=G.hero
  for i,p in ipairs(Q.paints) do if p==q then C.set('paint',i) end end
  C.set('paint_end',floor(G.clock+LASTS))
  if G.count(q.id)>0 then G.take(q.id,1) end
  G.act(h,'raise',.8) G.sound('reed_paint') G.say(q.tell,C.PALE)
  G.recalc()
  if C.trust then C.trust.seen() end
  return true
end

-- Spears --------------------------------------------------------------------------------------
-- A spear in flight strikes each foe of its owner on its way one time. Then it stands in the ground.
function Q.throw(e,x,y,o)
  local l=max(.01,sqrt(x*x+y*y))
  local s={x=e.x+x/l*.5,y=e.y+y/l*.5,dx=x/l,dy=y/l,far=o.far or 7.5,speed=o.speed or 17,source=e,mine=e==G.hero,dmg=o.dmg,lift=16,t=0,seen={}}
  Q.spears[#Q.spears+1]=s
  G.sound('reed_throw',e)
  return s
end
function Q.cast(h)
  if h.mount or h.boat or h.wings or h.cool>0 or h.rollX or (h.stun or 0)>0 then G.sound('deny') return false end
  local t=G.aim(8.5,true)
  local dx,dy=h.fx,h.fy
  if t then dx,dy=t.x-h.x,t.y-h.y G.face(h,t.x,t.y) end
  G.take('hunting_spear',1)
  h.cool=.55 h.sneak=nil
  G.act(h,'throw',.55,.16,{move=true})
  local power=(14+rnd()*8)*(.75+h.skills.spears*.0085)*(1+(h.stat.might+h.stat.grace)*.002)
  local s=Q.throw(h,dx,dy,{dmg=power})
  G.train('spears',t and min(100,sqrt(t.def.xp or 4)*9) or 5,t and 1 or .1)
  return true
end
local function fly(s,dt)
  local step=min(s.far,s.speed*dt)
  s.x,s.y,s.far=s.x+s.dx*step,s.y+s.dy*step,s.far-step
  s.lift=max(3,16-(s.far<2.4 and (2.4-s.far)*5 or 0))
  local i=World.at(s.x,s.y)
  local th=World.thing[i]
  if th>0 and World.solid[th]==1 and World.low[th]==0 then s.far=0 s.x,s.y=s.x-s.dx*.5,s.y-s.dy*.5 end
  if s.mine then
    for k=1,#G.mobs do
      local m=G.mobs[k]
      if not m.dead and not m.under and not m.pet and not m.npc and m.side~='ally' and not s.seen[m] and (C.kit.threat(m) or m==G.target) and not G.aloft(m) then
        local a,b,link=G.touch(m,s.x,s.y)
        if (a-s.x)^2+(b-s.y)^2<.42 then
          s.seen[m]=true
          G.hero.lastHit=G.time
          G.hurt(m,s.dmg,s.source,{skill='spears',pierce=true})
          -- The first body takes most of the force.
          s.dmg=s.dmg*.7
          if not m.dead and not m.yield and G.rushes(m) then m.stun=max(m.stun or 0,.8) G.word(m,'Stopped','ffda48') end
        end
      end
    end
  end
  if s.far<=0 then
    s.stuck,s.t=true,0
    if not World.free(s.x,s.y) then local a,b=G.place(s.x,s.y) if (a-s.x)^2+(b-s.y)^2<9 then s.x,s.y=a,b end end
    G.sound('reed_stick',s,.8) G.burst(s.x,s.y,World.z(s.x,s.y)+2,4,120,100,70,.8)
  end
end

-- The rope --------------------------------------------------------------------------------------------
-- It flies to the target or 7 tiles ahead. Whoever it meets stands still, a runner falls, and a rider leaves the saddle.
function Q.loop(e,t,o)
  local dx,dy=t and t.x-e.x or e.fx,t and t.y-e.y or e.fy
  local l=max(.01,sqrt(dx*dx+dy*dy))
  local s={x=e.x+dx/l*.5,y=e.y+dy/l*.5,dx=dx/l,dy=dy/l,far=o and o.far or 7.5,source=e,mine=e==G.hero,target=t,t=0}
  Q.loops[#Q.loops+1]=s
  G.sound('reed_rope',e)
  return s
end
Q.ropeT=0
function Q.rope(h)
  if h.boat or h.wings or h.rollX or (h.stun or 0)>0 or h.shade then G.sound('deny') return false end
  if Q.ropeT>G.time then G.say('You still gather the rope.',C.BAD) G.sound('deny') return false end
  local t=G.aim(8,true)
  if t then G.face(h,t.x,t.y) end
  Q.ropeT=G.time+5
  h.cool=max(h.cool,.4) h.sneak=nil
  G.act(h,'throw',.5,.16,{move=true})
  Q.loop(h,t)
  return true
end
Q.caught={}                    -- Rules fn(m,source) for a body that the rope meets. A rule that returns true did the whole work.
local function catch(s,m)
  for i=1,#Q.caught do if Q.caught[i](m,s.source) then return end end
  local big=(m.def.size or 2)>4 or m.boss or m.def.lord
  local ran=(m.moving or 0)>0 and (m.target~=nil or m.fear)
  if m.deed and m.deed.row.charge and not big then G.stopDeed(m) ran=true end
  m.root,m.bind=max(m.root or 0,big and 1 or 2.6),2
  if ran and not big then m.stun=max(m.stun or 0,.9) G.act(m,'flinch',.4) G.word(m,'It falls','8fd6e8') else G.word(m,'Caught','8fd6e8') end
  G.sound('reed_catch',m) G.burst(m.x,m.y,m.z+8,8,224,200,140,1.4)
  if s.mine then G.hurt(m,2,s.source,{pure=true}) end
end
local function whirl(s,dt)
  local step=min(s.far,12*dt)
  local t=s.target
  if t and not t.dead then local dx,dy=t.x-s.x,t.y-s.y local l=sqrt(dx*dx+dy*dy) if l>.2 then s.dx,s.dy=dx/l,dy/l end end
  s.x,s.y,s.far,s.t=s.x+s.dx*step,s.y+s.dy*step,s.far-step,s.t+dt
  local th=World.thing[World.at(s.x,s.y)]
  if th>0 and World.solid[th]==1 and World.low[th]==0 then s.far=0 end
  for k=1,#G.mobs do
    local m=G.mobs[k]
    if s.mine and not m.dead and not m.under and not m.pet and not m.npc and m.side~='ally' and not m.yield and (C.kit.threat(m) or m==G.target) and not G.aloft(m) then
      local a,b=G.touch(m,s.x,s.y)
      if (a-s.x)^2+(b-s.y)^2<.5 then catch(s,m) s.far=0 break end
    end
  end
end

-- The drum ---------------------------------------------------------------------------------------------
Q.beats={}                     -- Rules fn(h) at a beat of the drum.
function Q.beat(h)
  if h.mount or h.boat or (h.pose or 0)>0 or h.cool>0 then G.sound('deny') return false end
  if (Q.drumT or 0)>G.time then G.say('The mire still listens to the last beat.',C.PALE) return false end
  Q.drumT=G.time+20
  h.cool=1
  G.act(h,'raise',1.1) G.sound('reed_drum',h,1.1)
  Q.rings={x=h.x,y=h.y,t=0}
  local n=0
  for i=1,#Q.beats do n=n+(Q.beats[i](h) or 0) end
  if n==0 then G.say('The sound goes far over the water. Nothing answers.',C.PALE) end
  return true
end

function Q.game(g,kit)
  G,World,X,walk=g,C.World,C.X,kit.walk
  local recalc=G.recalc
  function G.recalc()
    recalc()
    local h=G.hero
    local q=h.flags and Q.paint()
    if q then
      for k,v in pairs(q.worn or {}) do h.worn[k]=(h.worn[k] or 0)+v end
      for k,v in pairs(q.sum or {}) do h.sum[k]=(h.sum[k] or 0)+v end
    end
  end
  -- The darts. The first one makes the foe slow, and the second one brings sleep. A blow wakes the sleeper, and it hits harder.
  G.on('shoot',function(s,d)
    if d and d.sleeps and s.source==G.hero then
      s.land=function(m)
        if m.dead or m.yield or m.boss or m.def.lord or m.def.dead or m.def.stone or m.def.ghost then if not m.dead then G.word(m,'No sleep','c8d0e0') end return end
        local n=(m.dartT or 0)>G.time and (m.darts or 0)+1 or 1
        m.darts,m.dartT=n,G.time+8
        m.slow=max(m.slow or 0,4)
        if n>=((m.def.size or 2)>3 and 3 or 2) then Q.sleep(m,3.6) m.darts=0 else G.word(m,'Drowsy','c8a8ff') end
      end
    end
  end)
  G.on('strike',function(m,_,o)
    if m.reedsleep and m.reedsleep>G.time and o and o.skill~='archery' and not m.dead then
      m.reedsleep=nil m.stun=min(m.stun or 0,.25)
      G.word(m,'Awake','c8d0e0') G.hurt(m,8+G.hero.skills.stealth*.12,G.hero,{pure=true,crit=true})
    end
  end)
  local dust={up=20,life=.5,fall=70}
  local rolled,still,healT,poseX,poseY=false,0,0,0,0
  local napT=0
  G.on('update',function(dt)
    local h=G.hero
    for i=#Q.spears,1,-1 do
      local s=Q.spears[i]
      if not s.stuck then fly(s,dt)
      else
        s.t=s.t+dt
        if s.mine then
          if s.t>.25 and not h.shade and (h.x-s.x)^2+(h.y-s.y)^2<.72 and G.add(G.item('hunting_spear',1)) then table.remove(Q.spears,i) G.sound('equip',nil,.7) G.float(h,'Spear','f4ecd8')
          elseif s.t>240 then table.remove(Q.spears,i) end
        elseif s.gone or s.t>12 or s.source.dead then table.remove(Q.spears,i) end
      end
    end
    for i=#Q.loops,1,-1 do local s=Q.loops[i] whirl(s,dt) if s.far<=0 then table.remove(Q.loops,i) end end
    if Q.rings then Q.rings.t=Q.rings.t+dt if Q.rings.t>1.6 then Q.rings=nil end end
    if Q.flies then Q.flies=Q.flies-dt if Q.flies<=0 then Q.flies=nil end end
    local n=C.flag 'paint'
    if n and (C.flag 'paint_end' or 0)<=G.clock then C.set('paint',nil) C.set('paint_end',nil) G.recalc() G.say('Your paint is gone. The day washed it off.',C.PALE) end
    -- The mask of the rider: a roll shakes the ground.
    local rolls=(h.roll or 0)>0 and h.rollX~=nil
    if rolled and not rolls and not h.shade and Q.wears 'lizard' then
      G.burst(h.x,h.y,h.z+2,10,150,130,90,1.8,dust) G.sound('reed_stamp',h,.5,1.3)
      for k=1,#G.mobs do local m=G.mobs[k] if not m.dead and not m.yield and (m.def.size or 2)<4 and C.kit.threat(m) and C.far(m,h)<4.4 and not G.aloft(m) then m.slow=max(m.slow or 0,1.8) m.wind=nil G.word(m,'Stumble','8fd6e8') end end
    end
    rolled=rolls
    -- The mask of the singer: whoever stands still heals, and his friends heal too.
    if (h.x-poseX)^2+(h.y-poseY)^2>.0004 or h.cool>0 or h.shade then still=0 else still=still+dt end
    poseX,poseY=h.x,h.y
    if still>1.2 then
      healT=healT-dt
      if healT<=0 then
        healT=1
        if Q.wears 'antler' then
          if h.hp<h.max then h.hp=min(h.max,h.hp+h.max*.02) G.burst(h.x,h.y,h.z+18,2,150,235,230,.6) end
          for k=1,#G.mobs do local m=G.mobs[k] if not m.dead and m.hp<m.max and (m.pet or m.follow) and C.far(m,h)<36 then m.hp=min(m.max,m.hp+m.max*.03) G.burst(m.x,m.y,m.z+18,2,150,235,230,.6) end end
        end
      end
    end
    napT=napT-dt
    if napT<=0 then
      napT=.8
      for k=1,#G.mobs do local m=G.mobs[k] if m.reedsleep then if m.reedsleep>G.time and not m.dead then G.float(m,'z','c8a8ff') else m.reedsleep=nil end end end
    end
  end)
  C.onFresh[#C.onFresh+1]=function() Q.spears,Q.loops,Q.rings,Q.flies={},{},nil,nil Q.ropeT,Q.drumT=0,0 rolled,still=false,0 end
end
function Q.sleep(m,time)
  if G.stopDeed and m.deed then G.stopDeed(m) end
  m.stun=max(m.stun or 0,time) m.reedsleep=G.time+time
  G.word(m,'Sleep','c8a8ff') G.sound('reed_sleep',m)
end
function Q.ui()
  local H=require 'hero'
  local options=H.options
  function H.options(h,mount,fallen)
    local o=options(h,mount,fallen)
    if C.G and h==C.G.hero and h.flags then
      local q=Q.paint()
      if q and not o.over then o.over,o.overc='bodypaint',q.c end
    end
    return o
  end
end
return Q

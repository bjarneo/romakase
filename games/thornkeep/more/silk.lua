-- The Silk Deeps: a cave with four levels below Webwood, its spiders, their queen Old Spindle, and what her silk is good for.
local A={}
local sin,cos,pi,min,max,floor,abs,sqrt,exp,random=math.sin,math.cos,math.pi,math.min,math.max,math.floor,math.abs,math.sqrt,math.exp,math.random

-- Floors, walls and things -------------------------------------------------------
function A.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  for _,name in ipairs{'nestdust','nestorb','gorgestone','silkbridge','silknet','weavefloor','loomfloor','silkfelt'} do D.floors[#D.floors+1]=name end
  -- The round picture in the hall of the loom covers 12 by 12 tiles.
  for i=1,9 do D.floors[#D.floors+1]='loomrose'..i end
  for _,name in ipairs{'nestwall','gorgewall','weavewall','loomwall'} do D.wall(name,nil,nil,3,true) end
  D.wall('nestcrack',nil,nil,nil,true) D.things.wall_nestcrack.use='silk_wall'
  -- The door in Webwood, first closed and then open. far is the distance at which the action button finds it.
  T('silk_gate',solid{use='silk_gate',far=2.6}) T('silk_mouth',solid{use='enter',far=2.6,light={150,190,255,60}})
  T('silk_web',{v=3,web=true}) T('silk_veil',{v=2,web=true,thick=true}) D.things.web.web=true
  T('sac_husk',{v=2}) T('bone_heap',solid{v=2}) T('silk_lever',solid{use='silk_lever',light={230,190,130,40}}) T('silk_lever_down',solid{})
  T('silk_hole',{use='silk_hole',light={210,214,235,66}}) T('silk_loom',solid{}) T('silk_spool',solid{v=2}) T('dye_vat',solid{v=2})
  T('silk_harp',solid{light={190,165,255,52}}) T('silk_harp_burnt',solid{}) T('silk_glow',{v=2,light={105,190,255,74}}) T('silk_lamp',solid{light={245,120,190,82}})
  T('silk_fire',solid{light={255,140,50,110,fire=true},use='silk_tip',moves='brazier'}) T('silk_fire_down',{light={255,110,40,56,fire=true}})
  T('silk_chest',solid{use='silk_chest',light={150,90,255,46}}) T('silk_chest_open',solid{}) T('silk_snare',{web=true,snare=true})
  T('silk_sun',{light={255,226,160,96}}) T('silk_bundle',{v=3}) T('silk_span_1') T('silk_span_2') T('silk_orb',{v=2}) T('silk_pillar',solid{v=3})
end

-- Creatures, items and texts --------------------------------------------------------
local CAVE='The Silk Deeps'
-- These creatures walk over webs, and so does a creature with webwalk=true in its row. Webs hold the other small ones.
local kin={spider=true,widow=true,widow_wind=true,spiderling=true,frost_spinner=true,night_spinner=true,old_spindle=true}
function A.data(X,kit)
  local add,armour,weapon,supply,make,mob=kit.add,kit.armour,kit.weapon,kit.supply,kit.make,kit.mob
  -- The gifts of Old Spindle, and what a weaver makes from her silk.
  add('ember_1','First Ember','ember_1','key',0,.1,{key=true,text='The first of the three embers of The First Fire. It always points down.'})
  supply('spindle_silk','Silk of Old Spindle','spindle_silk',90,.1,{kind='good',safe=true,text='It does not stick to your hands. A weaver knows what to do with it.'})
  armour('web_cloak','Web Cloak','web_cloak','cloak',640,4,1,{webwalk=true,climb=true,hue=0x4c4462,form='webcloak'})
  weapon('harp_bow','Harp Bow','harp_bow',660,17,27,1.3,10.5,'archery',{style='bow',hands=2,might=34,ammo=true,ranged=true,w=6,tie=true})
  add('ninth_eye','The Ninth Eye','ninth_eye','jewel',900,.1,{slot='charm',named=true,fixed={crit=8,grace=6,luck=25},sees=true,text='Eight eyes watch the web. This one watches you.'})
  for _,q in ipairs{{'webwalk','Webs do not hold you','dcd2ff'},{'climb','You go down each shaft at once','dcd2ff'},{'tie','The third arrow ties the foe','dcd2ff'},{'sees','Shows hidden doors and traps','c89aff'}} do X.traits[#X.traits+1]=q end
  X.stations.loom='Loom'
  for _,q in ipairs{{'loom',-18,-18},{'bench',80,84}} do
    make('web_cloak',1,q[1],'carpentry',q[2],{{'spindle_silk',3},{'fabric',3}})
    make('harp_bow',1,q[1],'carpentry',q[3],{{'spindle_silk',3},{'board',5},{'silver',1}})
  end

  mob('spiderling','Spiderling',12,2,5,0,3.9,.9,1.05,8,0,'foe',{size=1,poison=1,xp=3,drops={{'silk',1,1,.12}},
    deeds={{id='hop',act='leap',form='circle',from='target',r=.8,kind='venom',leap=13,time=.7,rest=.55,wait=7,near=1.5,far=3.6,dmg=1.2}}})
  mob('frost_spinner','Frost Spinner',64,6,12,2,4.6,1,1.5,9,6,'foe',{size=3,sheds={'slime',0x8ad0f4},cold=2,drops={{'silk',1,3},{'frost_ore',1,1,.25}},xp=26,
    deeds={{id='rush',act='leap',form='line',r=5.5,half=.5,kind='frost',charge=13,time=.85,rest=1.1,wait=5,near=1.8,far=5.5,dmg=1.9,push=.5,hit={slow=2.4}}}})
  mob('night_spinner','Night Spinner',130,10,18,5,3.3,1.15,1.8,8,42,'foe',{size=3,sheds={'slime',0x8a4ae0},poison=6,drops={{'silk',3,6},{'heal_potion',1,1,.25}},gear=.4,xp=50,
    deeds={{id='stab',act='heavy',form='circle',from='ahead',r=1.3,kind='venom',time=1.1,rest=.8,wait=5,far=2.4,dmg=1.9,hit={poison=5}},
      {id='spit',act='spit',form='line',r=5.5,half=.5,kind='venom',time=1,rest=.6,wait=7,near=2.4,far=5.8,dmg=.9,hit={poison=4}}}})
  -- sheds names what a blow knocks from a body, and its colour. These do not fight. side='still' keeps the other creatures away from them.
  mob('egg_sac','Egg Sac',22,0,0,0,0,1,0,0,0,'still',{size=1,dry=true,sheds={'slime',0xcdb4c0},xp=6,voice=false})
  mob('venom_sac','Swollen Sac',22,0,0,0,0,1,0,0,0,'still',{size=1,dry=true,sheds={'slime',0x8ac84a},xp=6,voice=false})
  for _,q in ipairs{{'silk_victim','Somebody in silk'},{'silk_dead','A bundle of silk'},{'silk_brood','A bundle of silk'},{'silk_weaver','Somebody in silk'}} do
    mob(q[1],q[2],10,0,0,0,0,1,0,0,0,'still',{size=1,dry=true,sheds={'feather',0xe8e2f0},xp=1,voice=false})
  end
  mob('old_spindle','Old Spindle',900,46,72,12,3.3,1.5,2.4,11,560,'foe',{size=5,body=.95,poison=6,sheds={'slime',0xd09a34},gear=1,gifts=2,xp=420,drops={{'spindle_silk',3,4},{'silk',10,16}},
    boss={days=3,title='The Weaver below the Weald',lair=true},
    phases={.66,.33,words={[2]='Old Spindle shakes the roof and climbs into the dark. Watch the ground.',[3]='Her strings are dry. Fire takes them now.'}},
    deeds={{id='web',act='weave',form='cone',r=6.2,half=.5,kind='silk',time=1.55,rest=.9,wait=8,near=1.4,far=7,dmg=.45,hit={root=1.4}},
      {id='leap',act='leap',form='circle',from='target',track=true,r=2.5,leap=54,time=1.6,rest=1.2,wait=7,near=3,far=8.5,dmg=2.2,push=1.4,throw=true},
      {id='spit',act='spit',form='line',r=8.5,half=.62,kind='venom',time=1.2,rest=.8,wait=6,near=2.4,far=9,dmg=1.5,hit={poison=6}},
      {id='stab',act='heavy',form='circle',from='ahead',r=2,time=1.4,rest=.9,wait=4,far=3,dmg=2.1,push=1},
      {id='sweep',act='sweep',form='circle',r=3,time=1.45,rest=.9,wait=8,far=2.8,dmg=1.5,push=1.8,throw=true},
      {id='shake',act='roar',phase=2,till=2,opens=2,form='circle',n=6,spread=2.9,each=.13,r=1.35,kind='slam',time=1.25,rest=.5,wait=16,near=1,far=10,dmg=.9,share=.4,sound='spindle_call'},
      {id='strings',act='roar',phase=3,opens=3,form='line',r=9,half=.45,kind='silk',time=1.4,rest=.9,wait=7,far=12,dmg=1.2,share=2,hit={root=.5}}}})
  local C=X.creatures
  for id,q in pairs{spiderling={'bug',1.7},frost_spinner={'bug',1.18},night_spinner={'bug',.82},old_spindle={'spindle',1}} do C[id].voice,C[id].pitch=q[1],q[2] end

  -- What the people say. Each line about a creature teaches its rule.
  local function speak(l,...) for _,q in ipairs{...} do l[#l+1]=q end end
  speak(X.rumours,'A great stump in Webwood wears a web like a door. Take a blade or fire.','Old Spindle weaves below Webwood. Her strings burn when they are dry, and she keeps them wet until the end.',
    'Weavers worked below the Weald once. They left. Their best worker stayed, and she has eight legs.','Something warm and old lies under the loom of Old Spindle. Nobody asks for it twice.')
  speak(X.talk.folk,'My aunt went to Webwood for mushrooms. We found her basket. It was wrapped very well.','A bundle of silk can hold a friend, a dead man or a brood. Look how it kicks.')
  speak(X.talk.guard,'Do not walk into a web. Cut it, or burn it.','A thread that hangs alone has a Night Spinner at its upper end. Do not stand still below it.')
  speak(X.talk.adventurer,'An egg sac shakes before it opens. Fire is faster.','A Frost Spinner springs back after each bite. Wait for its rush, then hit it.','Webs hold a wolf as well as they hold you. Think about that.')
  speak(X.talk.noble,'I would pay a fortune for a cloak of that silk. I would not go and get it.')
  -- A page of the Book of Deeds.
  X.book=X.book or {}
  local function flag(name) return function(h) return h.flags[name] and true or false end end
  X.book[#X.book+1]={id='silk',name=CAVE,rows={
    {id='silk_spindle',name='Old Spindle',look='old_spindle',text='She weaves in The Loom, the last level below Webwood.',have=function(h) local b=(h.bosses or {}).old_spindle return b and b.n>0 or false end},
    {id='silk_weaver',name='The Weaver',look='weaver_woman',text='Somebody in The Egg Hall still knows her name.',have=flag'silk_weaver'},
    {id='silk_nest',name='The Hidden Nest',icon='i_silk',text='A draught moves the webs on one wall of The Dry Nest.',have=flag'silk_wall'},
    {id='silk_rope',name='The Way Back',icon='i_silk_rope',text='A lever of the old weavers still holds a rope.',have=flag'silk_rope'},
    {id='silk_eye',name='The Ninth Eye',icon='i_ninth_eye',text='It lies between candles. Carry it to the light.',have=flag'silk_curse'}}}
end

-- Figures ----------------------------------------------------------------------
function A.models(M,kit)
  local R,TAU=kit.Rig,kit.TAU
  -- The Web Cloak. clothes.lua draws its cloth, and the threads go from node to node of the cloth, so they move with it.
  local Clothes=package.loaded.clothes
  if Clothes then Clothes.form('mantle','webcloak',function(p)
    local s,W=p.s,p.W
    p.cape{long=20.5,wide=5.1,flare=1.9,e=W.torn}
    local n,X,Y=s.m.cape.n,s.m.cape.X,s.m.cape.Y
    -- i is the row from the shoulders to the hem, and j is the column from the left to the right. up lifts the sides of a cross thread,
    -- so that it runs around the middle of the web between the shoulders.
    local function thread(i,j,u,v,r,up) p.bond(s,n+i*5+j,-.5*X[j],.5*Y[j],up*abs(j-2),n+u*5+v,-.5*X[v],.5*Y[v],up*abs(v-2),r,r,p.f) end
    for j=1,3 do thread(0,2,1,j,.36,0) thread(1,j,2,j,.34,0) thread(2,j,3,j,.3,0) end
    for j=0,3 do thread(2,j,2,j+1,.3,1.1) if j%3>0 then thread(1,j,1,j+1,.3,1.1) end end
    p.body(p.CHEST)
    p.orb(-.5,0,1,3.2,4.7,1.5,p.c)
    -- A ball of bone closes it.
    p.stud(3.1,0,.7,0xe8dcc0,3,3)
  end,{c=0x4c4462,f=0xe8e2f6}) end
  local limb,egg,ball,dot,tri,bond=R.limb,R.egg,R.ball,R.dot,R.tri,R.bond
  local joint,spot,stretch,Z=R.joint,R.spot,R.stretch,R.Z
  -- A bag of eggs. BAG is the skin, BAND a thread around it, YOUNG+n a dark body below the skin and FLAP+n a piece of torn skin.
  -- HOLD carries the threads to the ground.
  -- extra goes from 0 to 1 while the eggs become ripe. The bag swells, and the young push from the inside.
  local BAG,BAND,YOUNG,FLAP,HOLD=1,2,4,12,20
  M.sac={acts={'flinch','quake'},build=function(s,o)
    local m,c,silk=s.m,o.c,o.silk or 0xe8e2ee
    m.size,m.stride=o.k or 1,{20,20,20,20,2}
    s.node=HOLD
    for i=0,6 do
      local a=i*TAU/7+.3
      local x,y=cos(a),sin(a)*.95
      limb(s,x*3.5,y*3.5,4.4+i%3*1.6,x*(9.4+i%2*1.6),y*(9.4+i%2*1.6),0,.42,.2,silk)
    end
    s.node=BAG
    egg(s,0,0,6,5.9,5.7,6.2,c) egg(s,.2,0,10.6,3.5,3.4,3.7,o.top or c) limb(s,0,0,13,.4,.3,16.4,1.1,.15,silk)
    for i=0,1 do s.node=BAND+i egg(s,0,0,0,6.05-i*.5,5.85-i*.5,.55,silk) end
    for i=0,6 do
      s.node=YOUNG+i
      ball(s,0,0,0,1.55-i%3*.2,o.young,o.glow)
      dot(s,.6,.2,1.1,o.eye or 0xff5a4a,2.4)
    end
    for i=0,4 do
      local a=i*TAU/5
      s.node=FLAP+i tri(s,{0,-2.6,0},{0,2.6,0},{2.6,0,5.6-i%2*1.6},i%2==0 and c or silk)
    end
  end,move=function(s,p)
    local act,u,k=p.act,p.u or 0,p.k or 0
    local ripe,fall,slow=p.extra or 0,p.fall,TAU*p.time
    -- The bag breathes. A blow lets it swing, and before it opens, it shakes.
    local breath=1+(.02+.03*ripe)*sin(slow*2)
    local shake=act=='quake' and k*sin(u*TAU*11) or act=='flinch' and k*1.6*sin(u*TAU*2) or 0
    local w,h=(1+.14*ripe)*breath*(1+.55*fall),(1+.12*ripe)*(2-breath)*(1-.82*fall)
    joint(BAG,0,0,0,0,0,.1*shake+.03*sin(slow),.13*shake)
    stretch(BAG,w,w,h)
    Z[BAG]=1+.12*ripe
    spot(HOLD,0,0,0,0) stretch(HOLD,1,1,1-.92*fall)
    joint(BAND,BAG,0,0,5.4,0,.34,.2) joint(BAND+1,BAG,0,0,8.2,0,-.28,-.3)
    for i=0,6 do
      -- Each young one pushes against the skin, one after the other.
      local a,e=i*2.4+.35*sin(slow+i*1.7)*(1+ripe),.5+i%4*.62
      local r=5.05+(.5+1*ripe)*max(0,sin(slow*2+i*2.1))+.6*abs(shake)
      local q=sin(e)
      spot(YOUNG+i,BAG,cos(a)*q*r,sin(a)*q*r*.97,6.4+cos(e)*r*1.05)
      Z[YOUNG+i]=fall>.3 and 0 or 1
    end
    for i=0,4 do
      local a=i*TAU/5+.4
      Z[FLAP+i]=fall>.15 and 1 or 0
      if fall>.15 then joint(FLAP+i,0,cos(a)*4.4,sin(a)*4.2,.6,a,.9*fall-.5,0) end
    end
  end}
  -- Somebody whom the spiders wrapped for later. HIPS and WAIST are the two parts of the bundle, HEAD hangs below them,
  -- ROPE is the thread to the roof and LOOSE+n an end of silk. A living one kicks, and one with young inside twitches.
  local HIPS,WAIST,HEAD,ROPE,LOOSE,BUMP=1,2,3,4,6,10
  M.cocoon={acts={'flinch','kick'},idle={{'kick',1.5}},build=function(s,o)
    local m,c,silk=s.m,o.c or 0xd8d4e4,o.silk or 0xf2f0fa
    m.size,m.stride,m.dead,m.young=o.k or 1,{20,20,20,20,2},o.dead,o.young and true
    s.node=ROPE limb(s,0,0,0,0,0,96,.42,.3,silk)
    s.node=HIPS
    limb(s,0,0,0,0,0,-6,2.3,4.3,c) limb(s,0,0,-6,0,0,-11,4.3,4.6,c)
    limb(s,-.6,-4.3,-5,.8,4.3,-7,.6,.6,silk) limb(s,.9,-4.5,-9.2,-.8,4.6,-8,.6,.6,silk)
    -- The boots look out of the upper end.
    for d=-1,1,2 do limb(s,0,d*1.2,-1.4,.2,d*1.5,2.2,1.25,1.2,o.boots or 0x4a3222) limb(s,.2,d*1.5,2.2,2.2,d*1.7,2.6,1.15,.95,o.boots or 0x4a3222) end
    s.node=WAIST
    limb(s,0,0,0,0,0,-6.5,4.6,3.9,c) limb(s,0,0,-6.5,0,0,-9,3.9,2.6,c)
    limb(s,-.7,-4.5,-1.4,.9,4.6,-3.2,.62,.62,silk) limb(s,.8,-4,-6.4,-.6,4,-4.8,.6,.6,silk)
    s.node=HEAD
    if o.young then ball(s,0,0,-1.2,2.7,c) egg(s,1.6,0,-1.8,1.6,1.6,1.3,0x2a1a2e)
    elseif o.dead then
      egg(s,0,0,-2.3,2.7,2.5,2.8,0xe8dcc0) for d=-1,1,2 do egg(s,2.2,d*1,-2.2,.7,.75,.9,0x1a1026) end limb(s,1.6,-.7,.2,1.6,.7,.2,.4,.4,0x1a1026)
    else
      egg(s,0,0,-2.4,2.8,2.6,3,o.skin or 0xe0a878) for d=-1,1,2 do dot(s,2.6,d*1.1,-2.4,0xffffff,1.6,2,1) dot(s,3,d*1.1,-2.4,0x1a1026,2.4) end
      -- The hair hangs down, because the head points to the ground.
      egg(s,-.5,0,-4,2.7,2.7,1.9,o.hair or 0x5a3a22) for i=-1,1 do limb(s,-.6+i%2*.8,i*1.4,-4.6,-.4,i*1.8,-8+i%2*1.2,1,.3,o.hair or 0x5a3a22) end
    end
    for i=0,3 do s.node=LOOSE+i limb(s,0,0,0,.4,0,-4.6+i%2*1.4,.4,.15,silk) end
    if o.young then for i=0,3 do s.node=BUMP+i ball(s,0,0,0,1.5,o.young) dot(s,.9,0,.6,0xff5a4a,2.4) end end
  end,move=function(s,p)
    local m,act,u,k=s.m,p.act,p.u or 0,p.k or 0
    local slow,fall=TAU*p.time,p.fall
    local still=1-fall
    -- The bundle turns and swings a little. A kick bends the waist and lets the whole thread swing.
    local w=act=='kick' and k*sin(u*TAU*(m.young and 7 or 2.5))*(m.young and .35 or 1) or act=='flinch' and k*.8*sin(u*TAU*2) or 0
    local swing,bend=.03*sin(slow)*still+.09*w,.05*sin(slow+1)*still+.42*w
    local top=31*still+5*fall
    joint(HIPS,0,3.4*sin(swing*3)*still-3*fall,1.6*sin(slow*.7)*.4*still,top,.25*sin(slow*.5)*still,swing-pi/2*fall,.05*sin(slow*.8)*still)
    joint(WAIST,HIPS,0,0,-10.6,0,bend*still-.12*fall,0)
    joint(HEAD,WAIST,0,0,-9.2,.2*sin(slow)*still,bend*.7*still,0)
    Z[ROPE]=fall>.05 and 0 or 1
    joint(ROPE,0,3.4*sin(swing*3),1.6*sin(slow*.7)*.4,top,0,-swing*.3,0)
    for i=0,3 do
      local a=i*TAU/4+.6
      joint(LOOSE+i,i<2 and HIPS or WAIST,cos(a)*4.3,sin(a)*4.3,i<2 and -5 or -2.6,a,-.35-.2*sin(slow+i)-bend*.5,0)
    end
    if m.young then for i=0,3 do
      local a=i*1.7+.4
      local r=3.9+1.1*max(0,sin(slow*3+i*1.9))+abs(w)*1.5
      spot(BUMP+i,i<2 and HIPS or WAIST,cos(a)*r,sin(a)*r,i<2 and -8+i*2.4 or -2.6-i%2*2.6)
      Z[BUMP+i]=fall>.2 and 0 or 1
    end end
  end}
  -- A bow like a small harp. Four strings stand between its upper limb and its grip.
  require'arms'.weapon('harp_bow','bow',14,{2.6,-10,2.6,10},function(pen)
    local bar,both,ball,limb,s,c=pen.bar,pen.both,pen.ball,pen.limb,pen.s,pen.c
    local rod,silk=0x3e3048,0xe6dcff
    bar(2.6,-2,2.6,2,1.25,1.25,0x6a5a80) both(2.6,1.8,2.9,2.8,1.7,1.5,c)
    both(2.9,2.8,5.4,6.8,1.35,1.15,rod) both(5.4,6.8,3.4,10.6,1.15,.85,rod) both(3.4,10.6,-1.6,12.4,.85,.6,rod)
    both(-1.6,12.4,-1,15.4,.7,.12,c) both(5.4,6.8,8.6,8.4,.85,.1,c)
    for i=0,2 do both(3+i*.8,3.4+i*1.2,3.6-i*1.6,10.4+i*.6,.24,.24,silk,true) end
    ball(s,3.6,0,0,1.25,0xb890ff,true)
  end,{deep=2,string=12.4,glow=true,thread=0xf2ecff,stuff=0xe6dcff,streak=0xc8b0ff})
end
function A.cast(add)
  add('old_spindle','spider',{c=0x46404e,leg=0x3a3444,knee=0xcabca2,tip=0xb4a68e,mark=0xf0e6cc,sign='skull',hair=0x9a90a0,fur=0xa89eae,long=1.15,eye=0xffb03a,face=0x5a5260,
    spindles=0xdcd6e6,rod=0xd8c8a4,collar=0x8a829c,rags=0x7c748c,bundles=0xc4bed2,weaves=true,head=1.34,spurs=0xcabca2,k=2.2},220,190)
  add('frost_spinner','spider',{c=0xbcd8f2,leg=0xa4c4e4,knee=0x5aa8e4,tip=0x7aa4cc,mark=0x3a7ac4,eye=0x2a6aff,fang=0xeaf8ff,shards=0xa8e4ff,k=1.1},56,48)
  add('night_spinner','spider',{c=0x241e34,leg=0x1c1828,knee=0x5a3a8a,tip=0x0e0c18,mark=0x9a5aff,hair=0x3a3050,long=1.2,eye=0xc88aff,head=1.15,rags=0x3a2c58,k=1.35},76,64)
  add('spiderling','spider',{c=0x8a6a7a,mark=0xe8c8a0,knee=0xc89a8a,tip=0x5a4450,tiny=true,k=.5},26,22)
  add('egg_sac','sac',{c=0xcdb4c0,top=0xdcc8d2,young=0x6a3a54,silk=0xeae2ee},28,30)
  add('venom_sac','sac',{c=0x9aa86a,top=0xb4be7c,young=0x7ada4a,glow=true,eye=0xe8ffb0,silk=0xd8dcc0,k=1.2},32,34)
  add('silk_victim','cocoon',{skin=0xe0a878,hair=0x5a3a22},24,44)
  add('silk_weaver','cocoon',{skin=0xe8c09a,hair=0xc8c4d0,boots=0x5a4a7a},24,44)
  add('silk_dead','cocoon',{c=0xb8b0b8,silk=0xd4ccd2,dead=true,boots=0x3a3034},24,44)
  add('silk_brood','cocoon',{c=0xc8bcc4,young=0x7a4a62,boots=0x3a3034},24,44)
  add('weaver_woman','human',{skin=0xe8c09a,shirt=0xc9bfdc,robe=0x6a5a94,hair=0xc8c4d0,long=true,apron=0xf0ecf4,belt=0xe0b040,trim=0xe6dcff},24,40)
end

-- Rules -------------------------------------------------------------------------
-- game sets these when the rules are ready.
local G,World,D,X,P,kit
local cave                     -- The row of the cave. cave.silk holds the places of its secrets, and the world script writes them.
local web={}                   -- 1 for a web, 2 for a thick one and 3 for a snare, by the number of the thing.
local spot={x=0,y=0}           -- The place of a sound without a figure.
local dust,fall={up=26,life=.8,fall=26},{up=8,life=.7,fall=150}
local function dist(a,b) local x,y=a.x-b.x,a.y-b.y return sqrt(x*x+y*y) end
local function thingAt(tx,ty) return World.thing[ty*D.W+tx] end
local function soundAt(name,x,y,volume,pitch) spot.x,spot.y=x,y G.sound(name,spot,volume,pitch) end
local function wears(field) local g=G.hero.gear for _,it in pairs(g) do if X.items[it.id][field] then return true end end return false end
-- The level of the cave where a body is, or nil.
local function levelOf(e) local d,l=World.level(e.x,e.y) return d==cave and l or nil end
-- The creatures that the player can see now. A view holds at most 14.
local MOST=14
local function crowd(x,y)
  local n=0
  for _,m in ipairs(G.mobs) do if not m.dead and not m.under and (m.x-x)^2+(m.y-y)^2<150 then n=n+1 end end
  return n
end
-- Say a line once in the life of a hero.
local function once(flag,s,c) local f=G.hero.flags if not f[flag] then f[flag]=true G.say(s,c or 'ffda48') end end

-- Webs ------------------------------------------------------------------------------
-- A web slows the hero and holds small creatures. A blade, an axe or fire removes it, and it grows again after 10 minutes.
local GROW=600
local function tear(tx,ty,quiet)
  local x,y=tx+.5,ty+.5
  World.swap(tx,ty,nil,GROW)
  G.burst(x,y,World.z(x,y)+5,quiet and 3 or 8,228,222,240,1.1,dust)
  if not quiet then soundAt('silk_tear',x,y) end
end
-- Fire takes a web and jumps to the next one, because the end of its mark is a fire too.
local function burn(tx,ty,source)
  tear(tx,ty,true)
  -- The fire of a foe gives the hero time to leave the web.
  local mine=not source or source==G.hero or source.pet
  G.mark('circle',tx+.5,ty+.5,{r=.75,time=mine and .12 or .6,dmg=8,source=source or G.hero,kind='fire',hit={fire=5}})
end
local function fire(x,y,r,source,q)
  local far=r+.9
  for ty=floor(y-far),floor(y+far) do for tx=floor(x-far),floor(x+far) do
    local u,v=tx+.5,ty+.5
    local t=thingAt(tx,ty)
    if t>0 and (u-x)^2+(v-y)^2<far*far and (not q or G.inMark(q,u,v,.75)) then
      if web[t] then burn(tx,ty,source) elseif D.things[t].fire then D.things[t].fire(tx,ty,source) end
    end
  end end
  for i=#G.mobs,1,-1 do
    local m=G.mobs[i]
    if m and m.def.torch and not m.dead and not m.under and (q and G.inMark(q,m.x,m.y,.4) or not q and (m.x-x)^2+(m.y-y)^2<(r+.5)^2) then m.def.torch(m,source) end
  end
end
-- The blow of the hero cuts the webs in front of him. A hammer and a staff only push them. A burning weapon lights what can burn.
local function swing(d,hot)
  if not hot and d.skill~='blades' and d.skill~='spears' and d.style~='axe' and not d.chop then return end
  local h=G.hero
  local r=min(3,d.reach)
  for ty=floor(h.y-r),floor(h.y+r) do for tx=floor(h.x-r),floor(h.x+r) do
    local t=thingAt(tx,ty)
    local lit=hot and t>0 and D.things[t].fire
    if web[t] or lit then
      local a,b=tx+.5-h.x,ty+.5-h.y
      local l=sqrt(a*a+b*b)
      if l<.8 or l<r+.2 and (a*h.fx+b*h.fy)/l>.3 then if lit then lit(tx,ty,h) elseif hot then burn(tx,ty,h) else tear(tx,ty) end end
    end
  end end
end
local spring
local function treadHero(h)
  if h.shade or h.boat or h.fling or (h.air or 0)>0 then return end
  local tx,ty=floor(h.x),floor(h.y)
  local k=web[thingAt(tx,ty)]
  if not k then return end
  if k==3 then tear(tx,ty) spring(tx,ty) return end
  if h.gear.cloak and X.items[h.gear.cloak.id].webwalk then return end
  if k==2 then
    -- A roll goes through a curtain.
    tear(tx,ty)
    if not h.rollX then h.root,h.bind=max(h.root or 0,1.1),2 G.float(h,h.mount and G.gallop and 'Held. Gallop!' or 'Held. Roll!','e6dcff') end
  else
    if (h.slow or 0)<.05 then G.sound('silk_stick') end
    h.slow=max(h.slow or 0,.25)
  end
  once('silk_webs','Webs slow you. A blade, an axe or fire removes them.')
end
local function treadMobs()
  for _,m in ipairs(G.mobs) do
    local c=m.def
    if (c.size or 2)<3 and not m.dead and not m.under and m.side~='still' and not c.ghost and not c.fly and not (kin[m.mob] or c.webwalk) and (m.webT or 0)<G.time then
      local tx,ty=floor(m.x),floor(m.y)
      local k=web[thingAt(tx,ty)]
      if k and k<3 then
        tear(tx,ty)
        m.webT,m.root,m.bind=G.time+9,max(m.root or 0,3),2
        G.float(m,'Held','e6dcff')
      end
    end
  end
end

-- The young ----------------------------------------------------------------------------
local function hatch(x,y,n)
  local h=G.hero
  for i=1,min(n,max(0,MOST-crowd(x,y))) do
    local a=i*2.1+x
    local u,v=G.place(x+cos(a)*.8,y+sin(a)*.8)
    local m=G.spawn('spiderling',u,v,{target=not h.shade and h or nil,alert=20,ability=.8+i*.4})
    m.hop,m.jump=nil,{x0=x,y0=y,x1=u,y1=v,t=.12,time=.45,high=12}
  end
end
-- A bag of eggs. It wakes when the hero comes near, and it opens after 8 seconds or at a blow. Fire destroys it.
local RIPE=8
local sac={}
function sac.update(m,dt)
  local h=G.hero
  if m.fallT then
    -- It comes down from the roof on its thread.
    m.fallT=m.fallT-dt
    if m.under and m.fallT<.4 then m.under=nil end
    m.hop=m.fallT>0 and 190*(1-(1-min(1,m.fallT/.4))^2) or nil
    if m.fallT<=0 then m.fallT=nil G.act(m,'flinch',.4) soundAt('sac_wake',m.x,m.y,1,.8) end
    return true
  end
  if not m.ripe then
    if not h.shade and dist(m,h)<4.4 and World.sight(m.x,m.y,h.x,h.y) then m.ripe=0 soundAt('sac_wake',m.x,m.y) once('silk_sacs','An egg sac opens after a short time. Fire destroys it.') end
    return true
  end
  m.ripe=m.ripe+dt
  -- Each step is a new picture, so the bag grows in 8 steps.
  local k=floor(min(1,m.ripe/RIPE)*8)/8
  if m.extra~=k then m.extra=k end
  if m.ripe>RIPE-1.3 and not m.shook then m.shook=true G.act(m,'quake',1.3) soundAt('sac_shake',m.x,m.y) end
  if m.ripe>=RIPE then G.kill(m) end
  return true
end
function sac.harm(m,amount,source,o) if o.fire then m.burnt=true end return m.hp+1 end
function sac.torch(m,source) m.burnt=true G.kill(m,source) end
-- A bag full of poison. It bursts beside a body, and it does not know its friends.
local swollen={}
local function burst(m)
  if m.lit then return end
  m.lit=true
  soundAt('sac_shake',m.x,m.y,1,.75)
  G.mark('circle',m.x,m.y,{r=2.1,time=.95,dmg=16,kind='venom',hit={poison=4},fn=function(q)
    soundAt('sac_burst',q.x,q.y)
    if not m.dead then m.burnt=true G.kill(m) end
  end})
end
function swollen.update(m)
  local h=G.hero
  if not m.lit and not h.shade and dist(m,h)<1.7 then G.act(m,'quake',.95) burst(m) once('silk_swollen','A swollen sac bursts beside you. Step back, or shoot it.') end
  return true
end
function swollen.harm(m) burst(m) return m.hp+1 end
function swollen.torch(m,source) burst(m) G.kill(m,source) end

-- The people in silk ---------------------------------------------------------------------
local names={'Ansel Reed','Brida Moss','Colm Hatcher','Dorit Vane','Edda Birk','Fenn Tolliver','Gisla Horn','Hob Tanner','Ivo Marsh','Jory Quill','Kett Alder','Lova Stern'}
local looks={'farmer','merchant','sailor','ranger','keeper','noble'}
local thanks={'I counted the drops from the roof. All of them.','My arms! I had forgotten that I have arms.','You are not a spider. This is the best day of my life.','I came for mushrooms. I leave without mushrooms.'}
local advice={'She keeps her strings wet. They burn only when she is weak.','A thread that hangs alone has a spinner at its upper end.','The sacs wake when you come near. Burn them, or be quick.','There is a lever below, near the last stair. It lets a rope down.','Do not touch the thing between the candles. It looked at me.'}
local victim={}
-- Cut a bundle open. What comes out depends on the bundle, and its movement tells it before.
function victim.free(m)
  local id=m.mob
  m.dead=true
  if m.spawner then m.spawner.alive=max(0,(m.spawner.alive or 1)-1) if m.spawner.alive<=0 then m.spawner.ready=G.time+m.spawner.t end end
  if G.target==m then G.target=nil end
  soundAt('silk_tear',m.x,m.y,1,.8)
  G.burst(m.x,m.y,m.z+22,14,232,226,244,1.4,fall)
  G.focus,G.focusT=nil,0
  local h=G.hero
  if id=='silk_brood' then
    G.say('The bundle is full of young.','ff6a7a') soundAt('sac_open',m.x,m.y)
    hatch(m.x,m.y,4) return
  elseif id=='silk_dead' then
    local items={G.item('gold',random(20,70)),G.loot(random(2,4),random()<.4 and 1 or 0)}
    if random()<.5 then items[#items+1]=G.item(random()<.5 and 'heal_potion' or 'bandage',random(1,3)) end
    G.bodies[#G.bodies+1]={body=true,x=m.x,y=m.y,z=m.z,look=m.look,figure=m.figure,fx=m.fx,fy=m.fy,age=0,t=300,name='Bones in silk',items=items,tall=-8,lift=0,raised=true}
    G.focusT=0 return
  end
  local lost=id=='silk_weaver'
  local p={role=lost and 'silk_weaver' or 'silk_saved',look=lost and 'weaver_woman' or looks[random(#looks)],name=lost and 'Marit' or names[random(#names)],x=m.x,y=m.y,roam=0,voice=lost and 'woman' or nil}
  local q=G.person(p)
  G.live[p]=q
  q.saved=true
  G.face(q,h.x,h.y)
  G.act(q,'cheer',1.4)
  h.honour,h.fame=h.honour+(lost and 20 or 6),h.fame+(lost and 12 or 3)
  soundAt('heal',m.x,m.y,.7)
  if lost then
    h.flags.silk_weaver=true
    G.speak(q,'Nine days. I mended her webs for nine days.')
    G.say('You free Marit, the last weaver of the Weald.','ffda48') G.sound('triumph')
  else
    G.speak(q,thanks[random(#thanks)])
    G.say('You free '..p.name..'.','ffda48')
  end
end
function victim.update(m) return true end
-- A blade that hits the bundle cuts it open. Fire is a rough way to do the same.
function victim.harm(m,amount,source,o)
  o.quiet,o.soft=true,true
  if source==G.hero or source and source.pet then
    if m.mob=='silk_brood' and o.fire then m.dead=true G.burst(m.x,m.y,m.z+20,14,255,150,60,1.6) soundAt('sac_open',m.x,m.y,.6,1.3) return 0 end
    victim.free(m)
  end
  return 0
end
function victim.torch(m,source)
  if m.mob=='silk_brood' then m.dead=true G.burst(m.x,m.y,m.z+20,14,255,150,60,1.6) G.say('The young burn with their bundle.') return end
  victim.free(m)
end

-- The frost spinner ------------------------------------------------------------------------
-- It runs in, bites and springs back. After its rush it stands still, and fire hurts it most.
local frost={}
function frost.update(m)
  if m.wind then m.bite=true return end
  if not m.bite then return end
  m.bite=nil
  local t=m.target
  if not t or (m.root or 0)>0 then return end
  local dx,dy=m.x-t.x,m.y-t.y
  local l=max(.01,sqrt(dx*dx+dy*dy))
  dx,dy=dx/l,dy/l
  for k=0,4 do
    local a=(k%2==0 and 1 or -1)*floor((k+1)/2)*.6
    local x,y=m.x+(dx*cos(a)-dy*sin(a))*2.6,m.y+(dx*sin(a)+dy*cos(a))*2.6
    if World.way(m.x,m.y,x,y,m.r) then
      m.jump={x0=m.x,y0=m.y,x1=x,y1=y,t=0,time=.42,high=9}
      m.cool=max(m.cool,.75)
      G.face(m,t.x,t.y) G.act(m,'leap',.42,.4,{move=true})
      return true
    end
  end
end
function frost.harm(m,amount,source,o)
  if not o.fire then return amount end
  G.burst(m.x,m.y,m.z+14,6,200,236,255,1.2,dust)
  return amount*1.35
end

-- On the roof ---------------------------------------------------------------------------------
-- A spinner climbs its thread into the dark, and nobody can reach it there. A mark shows where it comes down.
-- m.roof is climb, wait, drop or rest, and m.roofT is the time that is left. def.drop holds the measures.
-- With m.homing, the creature comes down at its own place. A large one also does this when it lost the hero for 5 seconds.
local FALL=.42
local roof={}
function roof.climb(m)
  local o=m.def.drop
  if m.deed then G.stopDeed(m) end
  m.wind,m.back,m.roof,m.roofT,m.hold=nil,nil,'climb',o.climb,'hang'
  soundAt('silk_thread',m.x,m.y,1,m.def.size>3 and .7 or 1)
  G.burst(m.x,m.y,m.z+3,8,190,180,205,1.6,dust)
end
-- Put the creature on the roof without a climb.
function roof.start(m) m.roof,m.roofT,m.under,m.hold='wait',0,true,'hang' end
-- Find free ground near x,y. A body does not land on the hero. It stands above him on the picture, so that he stays in sight.
local function perch(m,x,y)
  local h,far=G.hero,m.r+.6
  for r=0,8 do for k=0,max(0,r*8-1) do
    local a=r==0 and 0 or k/(r*8)*2*pi-3*pi/4
    local u,v=x+cos(a)*r*.3,y+sin(a)*r*.3
    if (u-h.x)^2+(v-h.y)^2>=far*far and World.clear(u,v,m.r) and World.way(x,y,u,v,.2) then return u,v end
  end end
  return G.place(x,y,m.r)
end
function roof.step(m,dt)
  local o,h=m.def.drop,G.hero
  m.roofT=m.roofT-dt
  local s=m.roof
  local again=o.again and m.phase==2 and not m.homing and o.again or 1
  if s=='climb' then
    local u=max(0,m.roofT/o.climb)
    m.hop=o.high*(1-u)*(1-u)
    if m.roofT<=0 then m.roof,m.roofT,m.under,m.hop='wait',o.pause,true,nil if G.target==m and m.def.size<5 then G.target=nil end end
  elseif s=='wait' then
    if m.def.size>4 and m.roofT<-5 then m.homing=true end
    if m.roofT<=0 and (m.homing or not h.shade and dist(m,h)<o.near and World.sight(m.x,m.y,h.x,h.y)) then
      local c=m.def
      local q=G.mark('circle',m.homing and m.hx or h.x,m.homing and m.hy or h.y,{r=o.r,time=o.time,dmg=(c.lo+c.hi)/2*o.dmg,source=m,kind=o.kind,hit=o.hit,track=not m.homing and h or nil})
      q.heavy=true
      m.roof,m.roofT,m.roofMark,m.target='drop',q.time,q,h
      soundAt('silk_thread',q.x,q.y,1,c.size>3 and .8 or 1.2)
    end
  elseif s=='drop' then
    local q=m.roofMark
    if m.roofT>=FALL then m.x,m.y=q.x,q.y
    else
      if m.under then m.under=nil m.x,m.y=perch(m,q.x,q.y) if m.def.size<5 then m.hx,m.hy=m.x,m.y end G.face(m,h.x,h.y) G.voice(m,'blow',1,true) end
      local u=1-max(0,m.roofT)/FALL
      m.hop=o.high*(1-u*u)
    end
    if m.roofT<=0 then
      m.roofMark,m.hop=nil,o.hang
      m.drops=(m.drops or 0)+1
      if m.drops<again and not h.shade then m.roof,m.roofT='rest',.35 else m.roof,m.roofT='rest',o.rest end
      if not o.hang then m.hold=nil G.act(m,'heavy',.6,.06) end
      if o.heavy then G.sound('boom',m) end
    end
  else
    if m.hop then m.hop=(o.hang or 0)*min(1,m.roofT/.3) end
    if m.roofT<=0 then
      m.hop=nil
      if m.drops<again and not h.shade then m.hold='hang' roof.climb(m) m.roofT=o.climb*.8
      else m.drops,m.roof,m.hold,m.homing=0,nil,nil,nil m.roofAt=G.time+(o.stay or 10)*(.8+random()*.5) m.cool,m.ability=.2,.4 end
    end
  end
  m.z=World.z(m.x,m.y)
  return true
end
local night={}
function night.update(m,dt)
  if m.roof then return roof.step(m,dt) end
  -- It climbs again when it is hurt, and then it waits for its moment.
  if m.y>=D.LAND and m.target==G.hero and m.hp<m.max*.6 and G.time>(m.roofAt or 0) and not m.wind and (m.root or 0)<=0 then roof.climb(m) return true end
end

-- Old Spindle ------------------------------------------------------------------------------------
-- 1. She walks, throws webs, leaps and spits. 2. She shakes the roof, climbs up, drops on marks, and her sacs hatch.
-- 3. She plays the strings of the hall. They are dry now, and each one that burns hurts her.
local queen={}
local function strings() return cave and cave.silk and cave.silk.harps or {} end
local function strung(q) return thingAt(q[1],q[2])==D.things.silk_harp.id end
-- She strings the burnt harps again. This also happens when a new queen comes.
function queen.string()
  for _,q in ipairs(strings()) do if not strung(q) then World.swap(q[1],q[2],'silk_harp',1) end end
end
-- She is whole again, so her fight starts from the beginning.
function queen.renew(m)
  m.phase,m.dry,m.roofAt,m.turns,m.lays,m.homing=1
  queen.string()
  if dist(m,G.hero)<24 then G.act(m,'weave',2.2) soundAt('harp_note',m.x,m.y,1,.6) end
end
function queen.phase(m,n)
  -- The deeds that open a phase come first. Then she climbs.
  if n==2 then m.roofAt=0 else m.roofAt,m.dry=1e9,true G.sound('spindle_call',m) end
end
-- Sacs come down around the hero. More than three do not fit into the fight.
function queen.lay(m,n)
  local h,have=G.hero,0
  for _,e in ipairs(G.mobs) do if e.mob=='egg_sac' and not e.dead and dist(e,m)<16 then have=have+1 end end
  local a=random()*2*pi
  for i=1,min(n,3-have) do
    local l=3+random()*2
    local x,y=G.place(h.x+cos(a+i*2.1)*l,h.y+sin(a+i*2.1)*l)
    if World.sight(h.x,h.y,x,y) and World.together(h.x,h.y,x,y) then
      local time=1+i*.25
      local q=G.mark('circle',x,y,{r=.8,time=time,dmg=14,source=m,kind='silk'})
      G.spawn('egg_sac',x,y,{caller=m,ripe=0,fallT=q.time,under=true})
    end
  end
end
-- Tell if a body stands on the floor of the hall. The balcony is higher.
local function inside(e)
  local q=cave.silk.hall
  local x,y=e.x-q[1],e.y-q[2]
  return x*x+y*y<160 and abs(World.z(e.x,e.y)-World.z(q[1],q[2]))<14
end
queen.inside=inside
-- She weaves at her loom until the hero comes into the hall or hurts her, so he can look at her from the balcony.
-- m.awake is true in the fight. A hero who shoots from outside finds her above his head. When she is outside for 4 seconds, she goes
-- back over the roof, and when the hero stays away, she heals at her loom. Return true when this frame needs nothing more.
function queen.keep(m,dt)
  local h=G.hero
  local here=not h.shade and inside(h)
  if m.phase>1 and m.hp>=m.max and not m.wind then queen.renew(m) end
  if m.hp<(m.last or m.max)-.5 then m.awake,m.sting=true,G.time end
  m.last=m.hp
  if not m.awake then
    if not here then
      m.target=nil
      m.loomT=(m.loomT or .5)-dt
      if m.loomT<=0 then
        m.loomT=4.5+random()*2.5
        if dist(m,h)<18 then G.face(m,m.x+1,m.y+1) G.act(m,'weave',2.2) soundAt('silk_thread',m.x,m.y,.6,.7) end
      end
      return true
    end
    m.awake,m.target=true,h
    if not m.met then m.met=true G.face(m,h.x,h.y) G.act(m,'roar',1.2) G.sound('spindle_call',m) return true end
  end
  if here or not inside(m) then
    m.farT=0
    m.outT=inside(m) and 0 or (m.outT or 0)+dt
    if m.outT>4 and not m.wind and m.root<=0 then m.outT,m.homing=0,true roof.climb(m) return true end
    return
  end
  -- The hero left the hall, and she stays. His pets still get her full attention.
  for _,e in ipairs(G.mobs) do if e.pet and not e.dead and dist(e,m)<5 then return end end
  m.farT=(m.farT or 0)+dt
  if h.shade or m.farT>9 and G.time-(m.sting or 0)>6 then
    m.target=nil
    if m.hp>=m.max then m.awake=nil else m.homeT,m.vainX,m.vainY=G.time+12,h.x,h.y end
    return true
  end
  if m.wind then return end
  m.target,m.after=h,max(0,(m.after or 0)-dt)
  if m.after>0 or m.pose>0 and not m.poseMove then return true end
  local d=dist(m,h)
  if m.farT>2.5 and G.time-(m.sting or -9)<1 and G.time>(m.diveT or 0) and m.root<=0 then
    m.diveT=G.time+7 roof.climb(m) return true
  end
  if m.cool<=0 and d<9 and World.sight(m.x,m.y,h.x,h.y) and G.wantDeed(m,h,d,dt) then return true end
  G.face(m,h.x,h.y)
  return true
end
function queen.update(m,dt)
  if m.roof then
    if m.roof=='wait' and m.lays then m.lays=nil queen.lay(m,3) end
    return roof.step(m,dt)
  end
  if m.boss and queen.keep(m,dt) then return true end
  local h=G.hero
  if m.phase==2 and not m.turns and m.target==h and not m.wind and G.time>(m.roofAt or 0) and (m.root or 0)<=0 and m.y>=D.LAND then
    m.lays=true roof.climb(m) return true
  end
end
-- The web of the cone stays on the ground for 25 seconds.
function queen.web(m,t,row)
  local q=m.deed and m.deed.marks[1]
  if not q then return end
  local n=0
  for i=1,9 do
    local x,y=G.kit.point(q,i,9)
    local tx,ty=floor(x),floor(y)
    if n<5 and G.inMark(q,tx+.5,ty+.5) and World.free(tx+.5,ty+.5) and thingAt(tx,ty)==0 and World.floor[ty*D.W+tx]>0 then n=n+1 World.swap(tx,ty,'silk_web',25) end
  end
end
-- The mark of the deed is a strand of her own. The other lines cross the hall, and each one starts at a harp that still has its strings.
function queen.play(m,t,d,row)
  local l={} for _,q in ipairs(strings()) do if strung(q) and (q[1]-m.x)^2+(q[2]-m.y)^2<600 then l[#l+1]=q end end
  local c=m.def
  local cx,cy=cave.silk.hall[1],cave.silk.hall[2]
  for i=1,min(3,#l) do
    local q=table.remove(l,random(#l))
    local x,y=q[1]+.5,q[2]+.5
    local gx,gy=t.x,t.y
    if i>1 then local a=random()*2*pi gx,gy=cx+cos(a)*4,cy+sin(a)*4 end
    local dx,dy=gx-x,gy-y
    local e=sqrt(dx*dx+dy*dy)
    if e>1 then
      local w=G.mark('line',x+dx/e*.8,y+dy/e*.8,{r=min(15.5,2*sqrt((x-cx)^2+(y-cy)^2)-1),half=.42,dx=dx,dy=dy,time=1.3+i*.12,dmg=(c.lo+c.hi)/2*1.2,source=m,kind='silk',hit={root=.5}})
      m.deed.marks[#m.deed.marks+1]=w
      soundAt('harp_note',x,y,1,.7+i*.17)
    end
  end
end
-- A fire runs up the strings of a harp and throws sparks from their upper ends. x, y, t: the place and the age of the fire.
local flames={}
local BLAZE,SPARK=1.5,{up=40,life=.8,fall=-20}
local function blaze(dt)
  for i=#flames,1,-1 do
    local q=flames[i]
    q.t=q.t+dt
    local u=min(1,q.t/.6)
    q.at=q.at+dt*30
    while q.at>=1 do
      q.at=q.at-1
      G.burst(q.x+(random()-.5)*.6,q.y-(random()-.5)*.6,World.z(q.x,q.y)+8+u*100*random(),2,255,150+floor(90*random()),60,.9,SPARK)
    end
    if q.t>BLAZE then table.remove(flames,i) end
  end
end
-- Fire at a harp. The strings are wet until her last phase.
function queen.singe(tx,ty,source)
  local b
  for _,m in ipairs(G.mobs) do if m.mob=='old_spindle' and not m.dead and dist(m,G.hero)<20 then b=m end end
  if not (b and b.dry) then
    if b and G.time>(b.wetT or 0) then b.wetT=G.time+12 G.say('The strings are wet. They only smoke.') end
    G.burst(tx+.5,ty+.5,World.z(tx+.5,ty+.5)+24,8,170,170,180,.8,{up=30,life=1.1,fall=-10})
    return
  end
  World.swap(tx,ty,'silk_harp_burnt',900)
  flames[#flames+1]={x=tx+.5,y=ty+.5,t=0,at=0}
  G.mark('circle',tx+.5,ty+.5,{r=1.1,time=.05,dmg=12,source=G.hero,kind='fire',hit={fire=6}})
  soundAt('harp_snap',tx+.5,ty+.5)
  G.hurt(b,26,G.hero,{pure=true,magic=true})
  if not b.dead and G.time>(b.stingT or 0) then
    b.stingT=G.time+6
    if b.roof then return end
    b.stun=max(b.stun or 0,2) G.word(b,'Stun','65faff') G.sound('spindle_hurt',b)
  end
end
-- Her silk and the ember are certain. The hero gets one ember only. A pack that takes the ember from him sets flags.silk_ember.
function queen.fall(m,mine)
  local h=G.hero
  for _,e in ipairs(G.mobs) do
    if not e.dead and dist(e,m)<18 then
      if e.mob=='egg_sac' then e.burnt=true G.kill(e) elseif e.mob=='spiderling' then e.fear=8 e.flees=G.time+7 end
    end
  end
  if not mine then return end
  local function has(l) for _,it in ipairs(l or {}) do if it.id=='ember_1' then return true end end return false end
  if not has(h.pack) and not has(h.bank) and not h.flags.silk_ember then
    local drops={{'ember_1',1,1}} for _,q in ipairs(m.def.drops) do drops[#drops+1]=q end
    m.def=setmetatable({drops=drops},{__index=m.def})
  end
end

-- The secrets of the cave ----------------------------------------------------------------------------
local secret={}
local function put(q,name) if q and World.name(q[2]*D.W+q[1])~=name then World.set(q[1],q[2],name) end end
-- Show the door, the wall, the rope and the chest as the hero left them. The map does not keep them in a save.
function secret.show()
  local f,s=G.hero.flags,cave.silk
  put({cave.ex,cave.ey},f.silk_door and 'silk_mouth' or 'silk_gate')
  put(s.wall,not f.silk_wall and 'wall_nestcrack' or nil)
  put(s.chest,f.silk_eye and 'silk_chest_open' or 'silk_chest')
  local rope=f.silk_rope or (G.hero.ropes or {})[cave.ropes[1].key]
  put(s.lever,rope and 'silk_lever_down' or 'silk_lever')
  put({cave.ropes[1].x,cave.ropes[1].y},rope and 'rope' or 'silk_hole')
  put({cave.ropes[1].tx,cave.ropes[1].ty},rope and 'shaft_open' or 'shaft')
end
function secret.open(burnt)
  local h,x,y=G.hero,cave.ex+.5,cave.ey+.5
  h.flags.silk_door=true
  secret.show()
  G.burst(x,y,World.z(x,y)+16,26,burnt and 255 or 228,burnt and 160 or 222,burnt and 80 or 240,2,dust)
  soundAt('silk_gate',x,y) G.shake=max(G.shake,.3)
  G.say('The web falls. Below the stump, cold air climbs an old stair.','ffda48')
  G.focus,G.focusT=nil,0
  G.visit()
end
function secret.push()
  local q=cave.silk.wall
  local x,y=q[1]+.5,q[2]+.5
  G.hero.flags.silk_wall=true
  secret.show()
  G.burst(x,y,World.z(x,y)+14,22,150,120,96,2.2) soundAt('fall',x,y) G.shake=max(G.shake,.35)
  G.say('The wall was only webs and dust. A room lies behind it.','ffda48') G.focus,G.focusT=nil,0
end
function secret.rope()
  local h=G.hero
  h.flags.silk_rope=true
  G.hangRope(CAVE,cave.ropes[1].level)
  secret.show()
  local q=cave.silk.lever
  soundAt('silk_lever',q[1]+.5,q[2]+.5)
  G.say('A rope falls down the shaft. It is a short way to Webwood.','ffda48') G.sound('rank') G.focus,G.focusT=nil,0
end
-- The Ninth Eye hurts whoever carries it below ground, and it calls the brood. The light of the day ends that for good.
local function carries()
  local h=G.hero
  for _,it in ipairs(h.pack) do if it.id=='ninth_eye' then return true end end
  for _,it in pairs(h.gear) do if it.id=='ninth_eye' then return true end end
  return false
end
function secret.take()
  local it=G.relic('ninth_eye')
  if not G.add(it) then G.say('Your pack is full.','ff6a7a') G.sound('deny') return end
  local h=G.hero
  h.flags.silk_eye=true
  h.eyeT,h.eyeCall=2,9
  secret.show()
  require'deeds'.got(it)
  G.say('The Eye opens. It burns in your pack. Carry it to the light of the day.','ff6a7a')
  G.sound('eye_open') G.shake=max(G.shake,.4) G.focus,G.focusT=nil,0
end
function secret.eye(dt)
  local h=G.hero
  if not h.flags.silk_eye or h.flags.silk_curse or h.shade then return end
  if h.y<D.LAND then
    if carries() then
      h.flags.silk_curse=true
      G.burst(h.x,h.y,h.z+16,24,255,230,150,2) G.sound('triumph')
      G.say('The light closes the Eye. It serves you now.','ffda48')
    end
    return
  end
  h.eyeT,h.eyeCall=(h.eyeT or 2)-dt,(h.eyeCall or 9)-dt
  if h.eyeT>0 and h.eyeCall>0 or not carries() then return end
  if h.eyeT<=0 then
    h.eyeT=3
    -- It leaves the hero weak, but it does not kill him.
    if h.hp>h.max*.25 then
      G.hurt(h,1+h.max*.02,nil,{pure=true,magic=true,quiet=true,soft=true})
      G.float(h,floor(1.5+h.max*.02),'c89aff') G.burst(h.x,h.y,h.z+18,4,170,90,255,.8,dust)
    end
  end
  if h.eyeCall<=0 then
    h.eyeCall=22
    if levelOf(h) and crowd(h.x,h.y)<9 then
      local a=random()*2*pi
      for k=0,7 do
        local x,y=h.x+cos(a+k*.8)*7,h.y+sin(a+k*.8)*7
        if World.clear(x,y,.3) and World.together(x,y,h.x,h.y) then
          for i=0,1 do local u,v=G.place(x+i,y) G.burst(u,v,World.z(u,v)+4,6,150,120,160,1.2,dust) G.spawn('spiderling',u,v,{target=h,alert=30,hunt=G.time+30}) end
          G.sound('eye_call') G.say('The Eye calls the brood.','c89aff') break
        end
      end
    end
  end
end

-- The traps -------------------------------------------------------------------------------------------
-- A thread on the ground is a snare. Whoever steps on it gets a mark, and a cut takes the snare away.
local bags={}                  -- The bags of bones that fall now: x, y, the time that is left, and the whole time.
function spring(tx,ty)
  local q
  for _,k in ipairs(cave.silk.traps) do if k[1]==tx and k[2]==ty then q=k end end
  if not q then return end
  local x,y=tx+.5,ty+.5
  soundAt('silk_snap',x,y)
  once('silk_snares','A thread on the ground is a snare. Cut it before you step on it.')
  if q[3]=='bag' then
    local w=G.mark('circle',x,y,{r=1.8,time=1.05,dmg=18,kind='slam',hit={push=.8},fn=function()
      World.swap(tx,ty,'bones',120) soundAt('silk_bones',x,y)
    end})
    bags[#bags+1]={x=x,y=y,t=w.time,time=w.time}
  else
    -- A strand under tension cuts along its line.
    local l=sqrt(q[4]*q[4]+q[5]*q[5])
    local dx,dy=q[4]/l,q[5]/l
    G.mark('line',x-dx*l/2,y-dy*l/2,{r=l,half=.55,dx=dx,dy=dy,time=.95,dmg=q[3]=='string' and 34 or 20,kind='silk',hit={push=1,slow=2.5},fn=function() soundAt('harp_snap',x,y,1,1.2) end})
  end
end

-- The moments of the game ----------------------------------------------------------------------------------
function A.game(game,tools)
  G,World,D,X,P,kit=game,require'world',require'defs',require'data',require'world'.places,tools
  kit.point=kit.point or require'marks'.point
  for i,t in ipairs(D.things) do if t.web then web[i]=t.snare and 3 or t.thick and 2 or 1 end end
  for _,d in ipairs(P.dungeons) do if d.name==CAVE then cave=d end end
  if not (cave and cave.silk) then cave=nil return end
  local C=X.creatures
  C.egg_sac.update,C.egg_sac.harm,C.egg_sac.torch=sac.update,sac.harm,sac.torch
  C.venom_sac.update,C.venom_sac.harm,C.venom_sac.torch=swollen.update,swollen.harm,swollen.torch
  for _,id in ipairs{'silk_victim','silk_dead','silk_brood','silk_weaver'} do C[id].update,C[id].harm,C[id].torch=victim.update,victim.harm,victim.torch end
  C.frost_spinner.update,C.frost_spinner.harm=frost.update,frost.harm
  C.night_spinner.update,C.night_spinner.drop=night.update,{high=170,climb=1,pause=1.4,near=5.2,r=1.7,time=1.25,dmg=2,kind='venom',hit={poison=6},rest=1.15}
  C.old_spindle.update=queen.update
  C.old_spindle.drop={high=230,climb=1.3,pause=1,near=18,r=2.7,time=1.7,dmg=2.4,kind='slam',hit={push=1.6,throw=true},rest=2.4,again=3,hang=16,stay=13,heavy=true}
  for _,row in ipairs(C.old_spindle.deeds) do
    if row.id=='web' then row.land=queen.web elseif row.id=='strings' then row.start=queen.play
    -- She does not leap out of her hall.
    elseif row.id=='leap' then row.can=function(m,t) return not m.boss or queen.inside(t) end end
  end
  D.things.silk_harp.fire=queen.singe
  D.things.silk_gate.fire=function() if not G.hero.flags.silk_door then secret.open(true) end end
  G.gates.silk_weaver=function() return G.hero.flags.silk_weaver and true or false end
  G.gates.silk_captive=function() return not G.hero.flags.silk_weaver end

  G.on('new',secret.show) G.on('load',secret.show)
  G.on('swing',swing) G.on('fire',fire)
  G.on('phase',function(m,n) if m.mob=='old_spindle' then queen.phase(m,n) end end)
  G.on('spawn',function(m)
    if m.y<D.LAND then return end
    if m.mob=='night_spinner' and not m.open then roof.start(m) elseif m.mob=='old_spindle' then queen.string() end
  end)
  G.on('kill',function(m,source,mine)
    local id=m.mob
    if id=='egg_sac' then
      soundAt('sac_open',m.x,m.y,1,m.burnt and .8 or 1)
      if m.burnt then G.burst(m.x,m.y,m.z+8,12,255,150,60,1.6) else hatch(m.x,m.y,3) end
    elseif id=='old_spindle' then queen.fall(m,mine)
    elseif id=='night_spinner' or id=='frost_spinner' or id=='widow' then
      -- The young lose their courage when a large spider near them dies.
      for _,e in ipairs(G.mobs) do if e.mob=='spiderling' and not e.dead and dist(e,m)<8 then e.fear=max(e.fear or 0,3.5) end end
    end
  end)
  -- Each third arrow of the Harp Bow ties its target. The three arrows play three notes.
  G.on('shoot',function(s,d)
    if not d.tie then return end
    local h=G.hero
    h.chord=(h.chord or 0)%3+1
    G.sound('harp_note',nil,.8,({1,1.26,1.5})[h.chord])
    if h.chord==3 then s.land=function(m)
      if m.dead or m.boss or m.def.lord or (m.def.size or 2)>4 then m.slow=max(m.slow or 0,2.5) return end
      m.root,m.bind=max(m.root or 0,2),2 G.float(m,'Held','e6dcff')
    end end
  end)
  G.on('visit',function()
    local h=G.hero
    -- The Eye goes back to its chest when it stayed behind in the cave.
    if h.flags.silk_eye and not h.flags.silk_curse and h.y<D.LAND and not carries() then
      local kept for _,it in ipairs(h.bank or {}) do if it.id=='ninth_eye' then kept=true end end
      if not kept then h.flags.silk_eye=nil if h.named then h.named.ninth_eye=nil end secret.show() end
    end
    if (h.ropes or {})[cave.ropes[1].key] and thingAt(cave.ropes[1].x,cave.ropes[1].y)~=D.things.rope.id then secret.show() end
    local l=levelOf(h)
    if l==4 then once('silk_hall','The strings in the dark hum when you breathe.','c8b8e8') end
  end)
  G.on('scene',A.scene)
  local webT=0
  G.on('update',function(dt)
    local h=G.hero
    treadHero(h)
    webT=webT-dt
    if webT<=0 then webT=.1 treadMobs() end
    if h.flags.silk_eye then secret.eye(dt) end
    blaze(dt)
    for i=#bags,1,-1 do bags[i].t=bags[i].t-dt if bags[i].t<=0 then table.remove(bags,i) end end
    -- The young of a dead queen run into the dark.
    if h.y>=D.LAND then for _,m in ipairs(G.mobs) do if m.flees and G.time>m.flees and not m.dead then m.dead=true end end end
  end)
end
function A.deeds(M,tools)
  local labels,work,deny=tools.labels,tools.work,tools.deny
  labels.silk_gate,labels.silk_wall,labels.silk_lever,labels.silk_chest,labels.silk_tip,labels.silk_hole='Cut','Push','Pull','Open','Tip over','Look up'
  local act=M.do_
  -- A blade, an axe or a hatchet in the pack cuts the web of the door.
  function act.silk_gate(f)
    local d=X.items[G.weapon().id]
    local sharp=d.skill=='blades' or d.skill=='spears' or d.style=='axe' or d.chop or (d.fire or 0)>0 or G.count('hatchet')>0 or G.count('axe')>0 or G.count('dagger')>0
    if not sharp then return deny('The web does not tear. You need a blade, an axe or fire.') end
    work(.62,function(a)
      a.n=(a.n or 0)+1
      if G.hero.flags.silk_door then return false end
      soundAt('silk_cut',f.x,f.y,1,.8+a.n*.1) G.burst(f.x,f.y,World.z(f.x,f.y)+16,7,228,222,240,1.4,fall)
      if a.n<4 then return true end
      secret.open() return false
    end)
  end
  function act.silk_wall(f) work(.5,function(a) a.n=(a.n or 0)+1 soundAt('thump',f.x,f.y) G.burst(f.x,f.y,World.z(f.x,f.y)+16,5,150,120,96,1.2) if a.n<2 then return true end secret.push() return false end) end
  function act.silk_lever() secret.rope() end
  function act.silk_chest() secret.take() end
  function act.silk_hole(f)
    if G.hero.climber then G.enter(cave.ropes[1].x,cave.ropes[1].y) return end
    G.say('A shaft goes up into the dark. A rope hangs far above your hands. Something must let it down.')
  end
  -- The coals fly away from the hero.
  function act.silk_tip(f)
    local h=G.hero
    local dx,dy=f.x-h.x,f.y-h.y
    World.swap(f.tx,f.ty,'silk_fire_down',150)
    G.act(h,'heavy',.5,.2)
    G.mark('line',f.x,f.y,{r=4.4,half=1.15,dx=dx,dy=dy,time=.3,dmg=24,source=h,kind='fire',hit={fire=8}})
    G.sound('silk_coals') G.focus,G.focusT=nil,0
  end
  function act.silk_cut(f)
    work(.5,function(a)
      a.n=(a.n or 0)+1
      if f.mob.dead then return false end
      soundAt('silk_cut',f.x,f.y,1,.9+a.n*.12) G.burst(f.x,f.y,f.mob.z+20,4,232,226,244,1,fall)
      if a.n<3 then G.act(f.mob,'flinch',.4) return true end
      victim.free(f.mob) return false
    end)
  end
  G.on('focus',function(h,offer)
    if h.shade then return end
    for _,m in ipairs(G.mobs) do if m.def.torch==victim.torch and not m.dead then local d=dist(m,h) if d<1.8 then offer(d-.2,m.x,m.y,{kind='silk_cut',label='Cut free',mob=m,x=m.x,y=m.y,name=m.name}) end end end
  end)
  -- A person that the hero cut free gives an advice, and one of three asks for the way home.
  M.roles.silk_saved=function(m)
    local h=G.hero
    if not m.npc.asked then
      m.npc.asked=true
      if random()<.4 and #h.quests<6 then G.open('escort',m) return end
      local n=random(30,80)
      h.gold=h.gold+n G.sound('coin') G.say(m.name..' gives you '..n..' gold.','ffda48')
      G.speak(m,'Take this. I will not need it down here.') return
    end
    G.speak(m,advice[random(#advice)])
  end
  M.roles.silk_weaver=function(m)
    local h=G.hero
    if m.y>=D.LAND then G.speak(m,({'I know the way out. Do you?','Bring me her silk. I make you something that no web can hold.','She sleeps under the great loom. She does not sleep much.'})[random(3)]) return end
    if G.count('spindle_silk')>=3 then G.speak(m,'Her silk. Sit down. This takes a moment.') G.open('craft','loom') return end
    G.speak(m,({'Three spools of her silk make a cloak or a bow. I need cloth or boards too.','You find her in The Loom. She comes back. She always comes back.','I weave with wool now. Wool does not look at you.'})[random(3)])
  end
end

-- The picture ------------------------------------------------------------------------------------------------
-- Daylight falls through the roof of the first level. It follows the hour above, and at night the moon is there.
local day,beam,glow={0,0,0},{0,0,0},nil
local ember={255,170,90}
-- At a place with a view, the camera moves until the next danger is in the picture. up is the way in pixels, and below 0 it goes down.
-- The way is full within 2 tiles of the place and ends at the distance r. main.lua adds G.lookUp to the place of the camera.
local gaze,gazeAt,gazeX,gazeY=0,0,0,0
function A.gaze()
  local h=G.hero
  local dt=max(0,min(.1,G.time-gazeAt))
  -- After a jump to another place, the camera starts at the hero again.
  if abs(h.x-gazeX)+abs(h.y-gazeY)>6 and gaze~=0 then gaze,G.lookUp=0,0 end
  gazeAt,gazeX,gazeY=G.time,h.x,h.y
  local want=0
  if h.y>=D.LAND and not h.shade and cave and cave.silk then
    for _,q in ipairs(cave.silk.views) do
      local x,y=h.x-q[1]-.5,h.y-q[2]-.5
      local d=sqrt(x*x+y*y)
      if d<q[3] then local u=min(1,(q[3]-d)/(q[3]-2)) want=q[4]*u*u*(3-2*u) end
    end
    -- In her fight, the camera stays at the hero.
    if want~=0 and G.boss and G.boss.awake then want=0 end
  elseif gaze==0 then return end
  gaze=gaze+(want-gaze)*(1-exp(-2.6*dt))
  if want==0 and abs(gaze)<.3 then gaze=0 end
  G.lookUp=gaze
end
-- The names of the pictures of a flame. A frame makes no new strings.
local fires={}
for i=0,17 do fires[i]={} for k=0,7 do fires[i][k]=(i%3==0 and 'blaze_' or 'flame_')..k end end
-- The Ninth Eye floats above a secret.
local function eye(draw,x,y,lift)
  local h=G.hero
  if (x-h.x)^2+(y-h.y)^2>90 or not World.together(x,y,h.x,h.y) then return end
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.lift,e.alpha,e.depth2=x,y,World.z(x,y),package.loaded.render.sprites.silk_eye,lift+1.5*sin(G.time*3),170+floor(70*sin(G.time*4)),x+y+3
  draw.push(e)
end
function A.scene(scene,draw)
  A.gaze()
  local R=package.loaded.render
  if not (R and cave) then return end
  local h,ids=G.hero,R.sprites
  for _,q in ipairs(bags) do
    local e=draw.temp()
    local u=q.t/q.time
    e.x,e.y,e.z,e.sprite,e.lift,e.shadow,e.depth2=q.x,q.y,World.z(q.x,q.y),ids.silk_bag,max(0,190*(1-(1-min(1,u/.45))^2)),3,q.x+q.y+.3
    if u<.45 then draw.push(e) end
  end
  if h.y<D.LAND then return end
  local l=levelOf(h)
  if not l then return end
  -- The strings glow and fade while the fire climbs them. Each flame lives for half a second.
  for _,q in ipairs(flames) do
    local z=World.z(q.x,q.y)
    if q.t<.8 then
      local e=draw.temp()
      e.x,e.y,e.z,e.sprite,e.tint,e.alpha,e.depth2=q.x,q.y,z,ids.silk_harp,ember,floor(255*(1-q.t/.8)),q.x+q.y+.05
      draw.push(e)
    end
    for i=0,17 do
      local age=q.t-i*.045
      if age>0 and age<.62 then
        local side=((i*7)%5-2)*(1-i*.02)*5.4/32
        local e=draw.temp()
        e.x,e.y,e.z,e.sprite,e.lift,e.scale,e.depth2=q.x+side,q.y-side,z,ids[fires[i][floor(age*14+i*3)%8]],4+i*6.2+age*16,(1.15-i*.02)*sin(min(1,age/.62)*pi*.8+.5),q.x+q.y+.1+i*.001
        draw.push(e)
      end
    end
  end
  -- A thin thread shows where a spinner waits on the roof.
  for _,m in ipairs(G.mobs) do
    if m.under and m.roof=='wait' and m.def.size<5 and draw.visible(m) then
      local e=draw.temp()
      e.x,e.y,e.z,e.sprite,e.alpha,e.depth2=m.x,m.y,m.z,ids.silk_strand,150+floor(60*sin(G.time*1.7+m.x)),m.x+m.y
      draw.push(e)
    end
  end
  if l==1 then
    require'sky'.light(G.clock,G.weather,day)
    local k=(day[1]+day[2]+day[3])/3
    glow=glow or D.things.silk_sun.light
    -- The moon is blue and weak.
    glow[1],glow[2],glow[3]=max(74,255*day[1]*k),max(92,232*day[2]*k),max(140,176*day[3]*(.4+.6*k))
    beam[1],beam[2],beam[3]=min(255,floor(glow[1]*1.05)),min(255,floor(glow[2]*1.05)),min(255,floor(glow[3]*1.15))
    for _,q in ipairs(cave.silk.suns) do
      local x,y=q[1]+.5,q[2]+.5
      local sx,sy=(x-y)*16-scene.camx,(x+y)*8-World.z(x,y)-scene.camy
      if abs(sx)<R.w/2+50 and sy>-R.h/2-24 and sy<R.h/2+190 then
        local e=draw.temp()
        e.x,e.y,e.z,e.sprite,e.tint,e.depth2=x,y,World.z(x,y),ids.silk_beam,beam,x+y+.6
        draw.push(e)
      end
    end
  end
  -- The Ninth Eye sees what others do not see.
  if wears'sees' then
    local s=cave.silk
    if not h.flags.silk_wall then eye(draw,s.wall[1]+.5,s.wall[2]+.5,30) end
    for _,q in ipairs(s.traps) do if web[thingAt(q[1],q[2])]==3 then eye(draw,q[1]+.5,q[2]+.5,8) end end
  end
end

-- Sounds -----------------------------------------------------------------------------------------------------
-- synth.lua explains the numbers. A family without a size is a group of sounds and not a throat.
function A.voices(specs,V)
  local cry,rise={0,0,.06,1,.5,.7,1,0},{0,0,.3,.5,.65,1,.8,.8,1,0}
  local dry={1,1,1.31,.9,1.67,.9,2.21,.8,2.77,.8,3.4,.7,4.3,.6}
  local wood,wire={1,1,2.1,.7,3.6,.5,5.3,.3},{1,1,2.004,.55,3.01,.34,4.03,.2}
  -- Old Spindle sounds like an old loom that breathes: wood creaks, teeth rattle, and a thin tone of strings stays in the air.
  V.spindle={size=5,loud=1.2,step='silk_step',
    call={rate=11025,len=1.6,tail=.3,far=30,{'knock',rate={0,11,.3,34,.55,52,.8,30,1,12},hz={104,150},over=wood,fall=.013,bend=.9,snap=.7,loose=.3,env={0,.3,.15,1,.6,.9,1,0}},
      {'throat',vol=.8,hz={0,170,.2,392,.55,350,1,120},mouth={0,'o',.3,'e',.7,'a',1,'o'},long=1.35,rough=.4,half=.35,breath=.5,flutter={36,.55},drive=2.2,env=cry},
      {'air',vol=.35,hz={0,2400,.4,4700,1,1800},wide=.6,flutter={30,.6},env={0,0,.2,.8,.6,1,1,0}},
      {'throat',at=.3,vol=.3,tones={1,.5,.3,.2},hz={0,622,1,587},shake={5,.012},bright=.3,env={0,0,.3,.6,.6,1,1,0}}},
    hurt={rate=16000,len=.46,{'knock',count=3,rate=22,hz={150,240},over=wood,fall=.016,bend=.8,snap=2,vol=1},{'throat',vol=.9,hz={0,520,.15,760,.5,560,1,240},mouth={0,'e',.4,'a',1,'o'},long=1.3,rough=.45,half=.2,breath=.5,flutter={44,.5},drive=2,env=cry}},
    blow={rate=16000,len=.8,{'knock',rate={0,16,.6,58,.72,70,1,20},hz={120,210},over=wood,fall=.009,snap=1,loose=.3,env={0,.2,.65,1,.75,.6,1,0}},{'throat',vol=.8,hz={0,110,.65,300,.75,210,1,110},mouth={0,'u',.6,'e',1,'o'},long=1.4,rough=.4,half=.3,breath=.6,flutter={32,.5},drive=2,env=rise},
      {'knock',at=.58,len=.12,count=2,rate=30,hz={300,420},over=dry,fall=.006,snap=2.5,vol=1}},
    fall={rate=11025,len=2.1,tail=.35,far=30,{'knock',rate={0,46,.4,26,.8,9,1,4},hz={84,150},tune={0,1.2,1,.6},over=wood,fall=.018,bend=.85,snap=1,env={0,1,.6,.8,1,.3}},{'throat',vol=.9,hz={0,420,.12,520,.5,260,1,64},mouth={0,'e',.4,'a',1,'u'},long=1.45,rough={0,.3,1,.6},half=.35,breath=.6,flutter={{0,34,1,9},{0,.4,1,.8}},drive=2,env=cry},
      {'throat',at=.9,vol=.35,tones={1,.6,.3,.1},hz={0,587,1,208},shake={7,.04},env=cry}}}
  -- Silk, and the things that hang on it.
  V.silk={
    step={size=5,rate=16000,len=.13,loud=.3,{'knock',count=3,rate=34,hz={380,820},over=dry,fall=.005,snap=1.4,loose=.6},{'knock',count=1,vol=.7,hz={120,140},fall=.02,bend=.7}},
    tear={rate=16000,len=.3,loud=.5,{'air',hz={0,1700,.4,4600,1,2300},wide=.7,grit={110,.85},env={0,0,.08,1,.6,.6,1,0}},{'air',vol=.5,hz={0,700,1,420},wide=.6,env=cry}},
    stick={len=.2,loud=.35,{'knock',count=2,rate=13,hz={260,420},bend=1.7,fall=.03},{'air',vol=.6,hz={0,900,1,2600},wide=.7,grit={60,.8},env=cry}},
    snap={rate=16000,len=.34,loud=.7,{'knock',count=1,hz={820,860},bend=.5,fall=.035,over=wire,snap=2.6},{'air',vol=.5,len=.12,hz={0,5200,1,1500},wide=.6,env={0,0,.05,1,1,0}}},
    thread={rate=16000,len=.72,loud=.45,{'air',hz={0,900,.8,4200,1,3000},wide=.35,flutter={{0,24,1,62},.7},env={0,0,.3,.6,.85,1,1,0}},{'throat',vol=.35,tones={1,.4,.2,0},hz={0,240,1,720},env={0,0,.7,1,1,0}}},
    cut={rate=16000,len=.18,loud=.5,{'air',hz={0,3400,.5,5600,1,2600},wide=.5,env={0,0,.2,1,1,0}},{'knock',at=.09,count=1,hz={900,1200},over=dry,fall=.005,snap=2}},
    gate={rate=11025,len=1.5,tail=.4,loud=.9,{'air',len=.7,hz={0,1500,.5,3900,1,1200},wide=.7,grit={70,.85},env=cry},{'air',at=.4,vol=.9,hz={0,260,.4,520,1,180},wide=.6,env={0,0,.35,1,1,0}},{'knock',at=.25,vol=.8,rate={0,18,1,5},hz={120,190},over=wood,fall=.014,snap=.8,env={0,.6,.3,1,1,.2}}},
    lever={len=1.3,tail=.2,loud=.85,{'knock',len=.8,rate={0,20,1,7},hz={300,460},over=dry,fall=.006,snap=1.6,loose=.15},{'air',at=.2,len=.8,vol=.6,hz={0,1500,1,420},wide=.5,flutter={{0,20,1,44},.6},env={0,0,.3,1,1,0}},{'knock',at=1.02,count=1,hz={84,92},bend=.6,fall=.06,snap=1,vol=1.2}},
    coals={rate=16000,len=.9,loud=.85,{'knock',len=.4,rate={0,40,1,14},hz={260,900},over=dry,fall=.008,snap=1.6},{'air',vol=.9,hz={0,420,.2,1500,1,3600},wide=.9,grit={34,.7},env={0,0,.08,1,.4,.6,1,0}}},
    bones={rate=16000,len=.7,loud=.8,{'knock',rate={0,44,.3,30,1,7},hz={480,1500},over=dry,fall=.006,snap=1.8,loose=.8,env={0,1,.4,.8,1,.3}},{'knock',count=2,rate=9,vol=.7,hz={90,120},bend=.6,fall=.05,snap=1}}}
  -- A bag of eggs: a wet beat when it wakes, a flutter before it opens, and the skin that breaks.
  V.sac={
    wake={len=.6,loud=.6,{'knock',count=2,rate=3.6,hz={92,104},bend=.7,fall=.05,loose=.1},{'knock',vol=.5,rate=16,hz={300,620},bend=1.8,fall=.02,loose=.8,env=cry}},
    shake={rate=16000,len=1.2,loud=.6,{'knock',rate={0,14,1,48},hz={420,1100},over=dry,fall=.003,snap=1.4,loose=.5,env={0,.2,.9,1,1,0}},{'air',vol=.5,hz={0,500,1,1500},wide=.5,flutter={{0,11,1,26},.8},env={0,0,.9,1,1,0}}},
    open={rate=16000,len=.7,loud=.75,{'air',len=.3,hz={0,2200,.4,900,1,500},wide=.8,grit={60,.7},env={0,0,.05,1,1,0}},{'knock',vol=.7,rate={0,30,1,12},hz={260,760},bend=1.8,fall=.024,env={0,1,1,.2}},{'knock',at=.18,vol=.6,rate=58,hz={1700,3000},over=dry,fall=.002,snap=1.5,loose=.4,env={0,.4,.4,1,1,0}}},
    burst={len=1,loud=.95,{'knock',count=1,hz={96,104},bend=.45,fall=.08,snap=1.5},{'air',vol=.9,hz={0,1600,.3,700,1,300},wide=.9,env={0,0,.03,1,.3,.6,1,0}},{'knock',at=.1,vol=.6,rate={0,28,1,7},hz={200,680},bend=1.9,fall=.035,loose=.8,env={0,1,1,.3}}}}
  -- The strings of the hall.
  V.harp={
    note={rate=16000,len=1.2,tail=.4,loud=.6,{'throat',tones={1,.6,.35,.2},hz={0,223,.06,220,1,220},bright=.2,env={0,0,.008,1,.1,.6,.4,.24,1,0}},{'knock',len=.06,count=1,vol=.5,hz={700,760},over=dry,fall=.004,snap=1.4}},
    snap={rate=16000,len=.9,tail=.3,loud=.9,{'knock',count=1,hz={330,350},bend=.45,fall=.09,over=wire,snap=2.4},{'air',len=.22,vol=.8,hz={0,5600,1,800},wide=.6,env={0,0,.04,1,1,0}},{'throat',at=.05,vol=.5,tones={1,.5,.2,0},hz={0,440,1,110},shake={9,.07},env=cry}}}
  V.eye={
    open={len=1.7,tail=.5,loud=1,{'throat',tones={1,.7,.4,.2},hz={0,58,.6,98,1,92},shake={3,.04},drive=1.8,env=rise},{'throat',vol=.55,tones={1,.2,.1,0},hz={0,440,.5,494,1,466},shake={6,.02},env=rise},{'air',vol=.45,hz={0,500,.6,2200,1,700},wide=.4,env=rise}},
    call={rate=16000,len=1,tail=.35,loud=.75,{'air',hz={0,900,.2,2700,.4,1100,.65,3100,1,900},wide=.35,flutter={9,.7},env={0,0,.2,1,.7,.8,1,0}},{'knock',vol=.6,rate={0,24,1,56},hz={1400,2700},over=dry,fall=.002,snap=1.5,env={0,0,.3,1,1,0}}}}
end
-- A slow tune in minor for the four levels. A harp plays it, because the weavers tuned their looms.
function A.music(themes)
  themes.silk={like='blight',key='D min',bpm=66,
    parts={harp={'harp',vol=.4,pan=.35,low=50,room=.6,pick='1.5.3.6.|1.6.4.5.'}},
    A={chords='Dm | A | Dm | Gm | Eb | Gm | A | Dm',
      tune='a2.f2 d4 | ^c4 e4 | f2.d2 a4 | g6z2 | g2._e2 B4 | d4 g2b2 | a4 e2^c2 | d6z2',
      second='D,4 F,4 | E,4 A,4 | D,4 A,4 | B,6z2 | _E,4 G,4 | G,4 B,4 | ^C4 A,4 | D,6z2'},
    B={chords='F | C | Bb | A | F | Gm | A | A',
      tune="c'4 a2f2 | g4 e2c2 | f4 d2B2 | e6z2 | a4 c'2a2 | b4 g2d2 | e4 ^c2A2 | a6z2",
      second='F,4 A,4 | E,4 G,4 | D,4 F,4 | ^C,6z2 | F,4 C4 | G,4 B,4 | A,4 E,4 | ^C,6z2'}}
end

-- The scene for the measurements ---------------------------------------------------------------------------------
function A.trial(T)
  T.scene('silk','Old Spindle, 8 spiderlings and 3 egg sacs in The Loom',function()
    T.cave(CAVE,4) T.alone()
    T.creatures('old_spindle',1,{boss=require'data'.creatures.old_spindle.boss}) T.creatures('spiderling',8) T.creatures('egg_sac',3)
    local fight,boss=T.fight()
    for _,m in ipairs(require'game'.mobs) do if m.mob=='old_spindle' then boss=m end end
    -- After 3 seconds she goes to the roof, and her sacs come down.
    return function(t) if t>3 and boss.hp>6.5e5 then boss.hp=6.5e5 end fight(t) end
  end)
end
return A

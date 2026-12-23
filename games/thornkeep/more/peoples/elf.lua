-- The elves of Lindenhall. They are tall and slim, with a long neck and long ears, and they stand calm and straight.
-- The head turns before the body, the steps are long and light, and long hair and wide sleeves follow each movement.
-- These options of a look belong to this plan:
--   rest      how the hands rest: clasp in front of the body, or hang at the sides
--   age       1 to 3 for a child, from the smallest one to the largest one
--   eye       the colour of the eyes
--   harp book flute basket pole   a thing that the elf has. A harp, a book and a flute show only in a movement.
--   leaves    leaves in the hair, or on the crown
return function(M,K)
  local B,W,Rig,Clothes,Arms=K.B,K.W,K.Rig,K.Clothes,K.Arms
  local Z=Rig.Z
  local limb,ball,egg,tri,quad,dot,bond,box=Rig.limb,Rig.ball,Rig.egg,Rig.tri,Rig.quad,Rig.dot,Rig.bond,Rig.box
  local joint,spot,aim,stretch=Rig.joint,Rig.spot,Rig.aim,Rig.stretch
  local sin,cos,pi,max,min,abs,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.floor
  local TAU=2*pi
  local ease,hump,with,loop,on=K.ease,K.hump,K.with,K.loop,K.on
  local HIP,CHEST,HEAD,FOOT,ARM,FORE,HAND,TOOL,GUARD=K.HIP,K.CHEST,K.HEAD,K.FOOT,K.ARM,K.FORE,K.HAND,K.TOOL,K.GUARD
  -- Nodes of their own: the ears, the mouth, and the things in the hands.
  local EAR,LIP=26,28
  local HARP,BOOK,PAGE,FLUTE,BASKET,SPARK=144,145,146,147,148,150
  local ink,gold=K.ink,0xe8c868

  local ages={{.78,.8,.84},{.86,.88,.9},{.95,.95,.96}}
  local function measure(m,o)
    K.measure(m,o,{hip=17,shin=7.1,sh=28.7,arm=6.7,w=o.man and .85 or .79,up=o.age and .3 or 1.35,ahead=.1,age=o.age and ages[o.age]})
  end

  -- Shapes ---------------------------------------------------------------------------
  local function face(s,o,m)
    local hr=2.78*(o.head or .94)
    local skin=o.skin
    local inner=Clothes.mix(skin,0xf0a088,.45)
    s.node=HEAD
    egg(s,-.15,0,.25,hr*.93,hr*.87,hr*1.02,skin)
    -- A narrow chin.
    limb(s,.35,0,-.7,1.35,0,-2.25,hr*.72,.8,skin)
    for d=-1,1,2 do
      local y=d*hr*.4
      dot(s,hr*.84,y*1.05,.75,ink,2,1,1) dot(s,hr*.86,y,.3,o.eye or 0x2f7a5a,1.4,1,2)
      local ear=EAR+(d>0 and 0 or 1)
      bond(s,ear,.3,-d*.4,-.3,ear,-1.6,d*2.5,.7,1.1,.8,skin) bond(s,ear,-1.6,d*2.5,.7,ear,-3.2,d*4.3,2,.8,.1,skin)
      -- The inner side is light and warm, so a dark ear does not look like a horn.
      bond(s,ear,.5,-d*.1,-.05,ear,-1.4,d*2.9,1.15,.6,.25,inner)
    end
    dot(s,hr*.9,0,-1.45,o.lips or 0xa8503f,1.6,2,1)
    s.node=LIP egg(s,0,0,0,.6,.75,.95,0x5a1a24)
    m.hr=hr
  end
  local draw={}
  -- A small harp with a neck like a swan.
  function draw.harp(s,o)
    s.node=HARP
    local c=o.harp==true and 0xd8a860 or o.harp
    limb(s,0,0,-3.6,4.8,0,-2.4,1.3,.95,c) limb(s,0,0,-3.6,-.8,0,3.4,1.15,.8,c)
    limb(s,-.8,0,3.4,2.4,0,5.8,.8,.7,c) limb(s,2.4,0,5.8,5.6,0,4,.7,.6,c) limb(s,5.6,0,4,4.8,0,-2.4,.6,.8,c)
    ball(s,5.9,0,4.5,1,gold)
    for i=1,3 do limb(s,i*1.25-.2,0,-3+i*.3,i*1.4-.6,0,4.6-(i==3 and .1 or i==1 and .6 or 0),.24,.24,0xfff6dc) end
  end
  function draw.book(s,o)
    local c=o.book==true and 0x5a7a9a or o.book
    s.node=BOOK
    for d=-1,1,2 do
      quad(s,{-2.5,0,.1},{2.5,0,.1},{2.5,d*3.7,.9},{-2.5,d*3.7,.9},c,.2) quad(s,{-2.2,0,.6},{2.2,0,.6},{2.2,d*3.3,1.35},{-2.2,d*3.3,1.35},0xf4ecd4,.6)
    end
    s.node=PAGE quad(s,{-2.1,0,0},{2.1,0,0},{2.1,3.2,.3},{-2.1,3.2,.3},0xfffbee,.9)
  end
  function draw.flute(s) s.node=FLUTE limb(s,-1.2,0,0,8.6,0,0,.55,.6,0xe0c890) limb(s,2,0,0,2.4,0,0,.72,.72,0x6a9a5a) limb(s,8.2,0,0,8.8,0,0,.8,.95,gold) end
  function draw.basket(s,o)
    s.node=BASKET
    egg(s,0,0,0,2.7,3.2,2,0xb8864a) egg(s,0,0,1.1,2.9,3.4,.6,0xd8a860) egg(s,0,0,1.4,2.3,2.8,.8,0x5a8a3e)
    local l=type(o.basket)=='table' and o.basket or {0xe87a9a,0xf0d050,0xf4f0e8}
    for i=0,2 do ball(s,cos(i*2.1)*1.4,sin(i*2.1)*1.7,2.1,.85,l[i+1]) end
    for d=-1,1,2 do limb(s,0,d*3.1,1,0,d*1.9,4.6,.5,.5,0x9a6a36) end limb(s,0,-1.9,4.6,0,1.9,4.6,.5,.5,0x9a6a36)
  end
  local function shapes(s,o,m,t)
    -- Below a gown the legs have its colour, so a seat on the ground shows no gap.
    if not o.shins and o.armor and not o.legs then t.legs,t.hip,t.shin=o.armorc,o.armorc,o.armorc end
    K.body(s,o,t,{thigh=2.25,knee=1.5,ankle=1.1,foot=1.05,arms=o.man and 1.42 or 1.28,neck=1.15,hips=o.man and 3.8 or 4.1,waist=o.man and 2.8 or 2.5,chest=o.man and 5.1 or 4.75})
    face(s,o,m)
    Clothes.wear(s,o,t)
    if o.leaves and o.helm~='branchcrown' then
      s.node=HEAD
      for i,q in ipairs{{.6,2.3,2.7,.2},{-1.4,2.7,2,-.5},{-.4,-2.5,2.6,.5}} do
        local x,y,z=q[1],q[2],q[3]
        limb(s,x+1,y*1.05,z+q[4],x-1.6,y*1.2,z+.5,.95,.15,i==2 and Clothes.mix(o.leaves,0xffffff,.25) or o.leaves)
      end
    end
    if o.quiver then s.node=CHEST Arms.quiver(s,o,m.sh-m.hip) end
    if o.weapon then
      Arms.arm(s,o)
      if o.weapon=='bow' then
        -- A leaf of metal is the end of each limb.
        local f=o.fit or gold
        K.bow(s,o,{mid={2.7,8},tip={-2,13},r=1.1},function(d) limb(s,-.2,0,-d*.4,1.1,0,d*1.6,.75,.6,f) limb(s,1.1,0,d*1.6,2.9,0,d*2.9,.6,.12,f) end)
      elseif m.held then K.streak(s,m.held.tip,m.held.streak or 0xd8ffe4) end
    end
    if o.shield then
      -- A shield in the form of a leaf, with a ridge and light veins.
      local c,f=o.shield,o.crest or gold
      local dark=Clothes.mix(c,ink,.25)
      s.node=GUARD
      for d=-1,1,2 do
        quad(s,{.6,0,7.6},{-.4,d*3.9,3},{-.5,d*3.4,-3},{.6,0,-8.4},d>0 and c or dark,0,Rig.SHEEN) tri(s,{.6,0,7.6},{1.5,0,0},{.6,0,-8.4},c)
        limb(s,.7,0,7.8,-.3,d*4,3,.4,.5,f) limb(s,-.3,d*4,3,-.4,d*3.5,-3,.5,.45,f) limb(s,-.4,d*3.5,-3,.7,0,-8.6,.45,.3,f)
      end
      limb(s,1,0,7,1.1,0,-7.6,.5,.35,f)
    end
    if o.pole then s.node=TOOL limb(s,-20,0,0,20,0,0,.72,.72,0xa8804e) limb(s,18.6,0,0,20.4,0,0,1,1.05,gold) m.long=20 m.armed=true end
    for _,name in ipairs{'harp','book','flute','basket'} do if o[name] then draw[name](s,o) end end
    -- A light in the hand for a spell, and a small leaf that the hand lets fall.
    s.node=SPARK ball(s,0,0,0,1.5,0xc8ffd8,true)
    s.node=SPARK+1 tri(s,{0,0,0},{1.6,1,0},{2.6,-.6,.2},0x9ad06a,1,true)
  end

  -- Movements ----------------------------------------------------------------------------
  local clasp={r={-.98,.64,-.1,.1},l={-.93,.68,.12,.1}}
  local hang={r={-1.5,.95,-1.12},l={-1.5,.95,1.12}}
  local feet={fl={1.3,-.35},fr={-1.3,-.35}}
  -- How an elf holds a weapon at rest.
  local carry={
    bow={r={-1.5,.95,-1.12},l={-1.24,.84,1.5,.1},tool={.08,.3,.12}},
    blade={r={-1.36,.92,-1.28},l={-1.46,.95,1.14},tool={-.95,.22,0}},
    shield={r={-1.36,.92,-1.28},l={-.98,.7,.98},tool={-.95,.22,0},shield={.5,.05,0}},
    staff={r={-.74,.82,-1.3,.15},l={-1.5,.95,1.12},tool={1.53,.02,0}},
  }
  local function stance(o)
    local w=o.pole and 'staff' or o.shield and 'shield' or o.weapon and (carry[o.weapon] and o.weapon or 'blade')
    return w and carry[w] or o.basket and {r={-1.5,.95,-1.12},l={-.72,.6,1.02,.2}} or o.rest=='clasp' and clasp or hang,w
  end
  local function base(o) return with(with(feet,stance(o)),{hip=0,lean=-.02,nod=o.age and -.04 or .02}) end
  -- The chest shows its left side to the foe, so the arms reach along the line of the shot.
  local line=1.05
  local function shot(t)
    return with({hip=-1,fore=.6,lean=-.04,turn=-line,yaw=-.62,gaze=.3,cock=-.06,nod=.03,l={.13,.5,3.66,.2},r={2.2,.34,-.26,.85},tool={.02,line,0},fl={5.2,-.5},fr={-4.4,-.3,0}},t)
  end
  local function moves(o,m)
    local hold,kind=stance(o)
    local bow,armed=kind=='bow',kind and kind~='staff'
    local sword=armed and not bow
    local free=not kind and not o.basket
    local T={}
    -- At rest the head looks around, and the body follows late and only a little.
    T.rest={{0,{}},{.16,{gaze=.3}},{.26,{gaze=.42,turn=.1,yaw=.04}},{.42,{gaze=.3,turn=.1,yaw=.04}},{.54,{}},{.68,{gaze=-.26,cock=.05}},{.78,{gaze=-.34,turn=-.08,yaw=-.03,cock=.05}},{.9,{turn=-.03}}}
    -- Long and light steps. The shoulders stay level, and the free arms swing a little.
    T.walk=loop(4,function(s,c)
      local t={hip=.5,lean=.03,nod=-.02,turn=.03*c,fl={0,-.5},fr={0,-.5}}
      if free and o.rest~='clasp' then t.r,t.l={-1.52+.36*c,.95,-1.08},{-1.52-.36*c,.95,1.08}
      elseif bow then t.r,t.l,t.tool={-1.52+.36*c,.95,-1.08},{-1.3-.1*c,.85,1.4,.1},{-.5+.05*c,.26,.12}
      elseif kind=='blade' then t.l={-1.52-.36*c,.95,1.08}
      elseif kind=='staff' then t.r,t.l,t.tool={-.74+.1*c,.82,-1.3,.15},{-1.52-.36*c,.95,1.08},{1.5+.12*c,.02,0} end
      return t
    end)
    T.run=loop(4,function(s,c)
      local t={hip=.4,lean=.24,nod=-.1,turn=.07*c,r={-1.95+.5*c,.82,-1.25,.1},l={-1.95-.5*c,.82,1.25,.1}}
      if bow then t.l,t.tool={-1.5-.14*c,.82,1.55,.2},{-.75,.2,.3}
      elseif kind=='staff' then t.r,t.tool={-1.35+.15*c,.86,-1.25},{.35,.1,0}
      elseif kind then t.r,t.tool={-1.75+.2*c,.86,-1.4,.1},{-2.6,.2,0} if kind=='shield' then t.l={-1-.12*c,.68,1.05} end end
      return t
    end)
    -- With a foe, a guard stands low and shows the side.
    if armed then
      T.alert=bow and {{hip=-1,turn=-.45,yaw=-.3,gaze=.12,l={-.5,.72,2.1,.2},r={-.62,.6,.1,.3},tool={.2,.55,.3},rock=1,fl={3.4,0},fr={-3,0}}}
        or {{hip=-1.4,turn=-.4,yaw=-.25,gaze=.1,r={-.6,.62,-1.2,.3},l=kind=='shield' and {-.42,.74,.9} or {-.7,.6,.8,.3},tool={.55,.5,0},shield={.25,.05,0},fl={3.6,0},fr={-3,0}}}
    end
    -- The light blow. An archer draws the string to the cheek, and after the shot the hand flies open behind him.
    if bow then
      T.blow={{shot{pull=1,rock=1},shot{hip=-.8,fore=1,l={.14,.51,3.7,.2},r={2.3,.42,-.7,.85}},
        shot{hip=-.4,fore=.4,turn=-1.2,yaw=-.7,lean=-.08,gaze=.36,l={.1,.44,3.6,.2},r={2.66,.72,-1.9,.7},tool={-.42,line,.1}}}}
    elseif kind=='blade' or kind=='shield' then
      local guard=kind=='shield' and {-.5,.7,1.1} or nil
      T.blow={
        {{hip=.4,lean=-.1,turn=-.7,yaw=-.35,r={2.2,.72,-1.5,.8},l=guard or {.1,.8,1.2,.2},tool={2.5,.3,0},fl={3.4},fr={-2.6,0,.35}},
         {hip=-2.2,fore=3.4,lean=.24,turn=.35,yaw=.1,r={-.1,.98,-.5,.2},l=guard or {-1.7,.8,1.9},tool={-.1,.1,-.4},fl={-2.4,0,.5},fr={5.8}},
         {hip=-2.6,fore=3,lean=.26,turn=.9,yaw=.3,r={-.8,.86,.8},l=guard or {-1.9,.8,2},tool={-.7,1,-.6},fl={-2.4,0,.5},fr={5.8}}},
        {{hip=-1.4,turn=.8,yaw=.3,r={-.55,.6,.9,.3},l=guard or {-1.2,.7,1.7},tool={-.1,1.9,-1.4},fl={-2.2},fr={2.6}},
         {hip=-1.8,fore=2.4,lean=.12,turn=-.1,r={0,.98,-.6,.2},l=guard or {-1.6,.8,1.9},tool={.05,.1,-1.4},fl={-2.6,0,.4},fr={4.4}},
         {hip=-.8,fore=1.4,lean=-.02,turn=-.9,yaw=-.4,r={.3,.86,-2.1,.3},l=guard or {-1.1,.8,1.6},tool={.5,-1,-1.2},fl={-2.6,0,.4},fr={4.4}}}}
    else
      -- Without a weapon, both palms push the foe away.
      T.blow={{{hip=-.8,lean=-.08,turn=-.3,r={-.6,.42,-.8,.5},l={-.6,.42,.8,.5},tool=kind and {1.5,.02,0},fl={2.6},fr={-2.4}},
        {hip=-1.4,fore=2.4,lean=.16,r={.1,.95,-.5,.3},l={.1,.95,.5,.3},tool=kind and {1.4,.02,0},fl={-2,0,.3},fr={3.6}},{hip=-1,fore=1.6,lean=.1,r={-.1,.8,-.7},l={-.1,.8,.7},tool=kind and {1.5,.02,0},fl={-2,0,.3},fr={3.6}}}}
    end
    -- The knees give in slowly. The elf sinks to the side and lies there as in sleep.
    local down=(m.thigh+1.9-m.hip)/m.leg
    -- At the end the legs are almost straight, so the whole length of the body shows.
    local asleep={hip=down*.2,fore=.6,lean=.12,nod=.08,cock=-.1,turn=.2,roll=1.49,pz=3.6,py=9,r={.9,.8,-.9,.2},l={-.6,.7,.3},tool={-.2,-1.2,0},fl={3.4,-.4,.5},fr={-2.6,-.4,.9},shield={.2,-1,0}}
    T.fall={{0,{}},{.16,{hip=-1.5,lean=-.2,nod=-.35,side=.05,r={-1.2,.7,-1.7,.3},l={-.5,.6,.3,.3},tool={-1.2,-.5,0}}},
      {.42,{hip=down,fore=1,lean=.14,nod=.35,turn=.1,r={-1.5,.9,-1.5},l={-.8,.5,.2,.2},tool={-1.3,-.9,0},fl={-5,0,1.3},fr={-5.6,0,1.35}},.6,1.4},
      {.8,with(asleep,{nod=.1,roll=1.47,pz=3.7})},{.88,with(asleep,{nod=.02,cock=-.16,roll=1.4,pz=4})},{1,asleep,0,0}}
    T.flinch={{.22,{hip=-1.2,fore=-2.4,lean=-.38,turn=.4,side=.1,nod=-.16,gaze=.4,ear=-1,r={-1.9,.86,-2},l={.5,.6,.7,.6},tool=armed and {-.2,-.9,0} or nil,fl={-3.6},fr={0,0,-.2},jaw=.4}},
      {.5,{hip=-1,fore=-1.4,lean=-.1,turn=.2,nod=.2,ear=-.8,r={-1.7,.85,-1.4},l={-.2,.6,.5,.4},fl={-3.6},fr={0}}}}
    -- A short clear call. One hand carries it to the woods, and a guard lifts the blade to the sky.
    local call=sword and {1.28,.94,-1.15,.55} or {.58,.5,-.1,.55}
    T.roar={{.16,{hip=-.8,lean=.06,nod=.16,r=sword and {-.8,.6,-.9,.3} or {-.5,.4,-.3,.3},l=not armed and {-1.6,.9,1.3} or nil,tool=sword and {.9,.1,0} or nil}},
      {.34,{hip=.8,lean=-.16,nod=-.34,jaw=1,ear=1,r=call,l=not armed and {-1.8,.9,1.8} or nil,tool=sword and {1.4,-.08,0} or nil,fl={1.6},fr={-1.6}}},
      {.68,{hip=.9,lean=-.18,nod=-.38,jaw=.9,ear=1,side=.03,r=call,l=not armed and {-1.8,.9,1.9} or nil,tool=sword and {1.45,-.08,0} or nil,fl={1.6},fr={-1.6}}}}
    local kneeling={hip=down,fl={5.4,0},fr={-6,0,1.35}}
    if bow then
      -- The strong shot: one knee on the ground, the bow aslant, and a long draw.
      local low=with(kneeling,{fore=.6,turn=-line,yaw=-.4,gaze=.3,cock=-.06,l={.3,.5,3.66,.2},r={2.1,.36,-.3,.85},tool={.16,line,.35},rock=1})
      T.heavy={up={{.34,with(low,{l={-.3,.5,2.6,.2},r={-.35,.6,1.5,.3},tool={-.3,.8,.5}})},{.62,with(low,{pull=.45,r={1.2,.36,.7,.7}})},{1,with(low,{pull=1})}},
        hit=with(low,{pull=0,rock=0,r={2.4,.5,-1,.85}}),
        back={{0,with(low,{rock=0,r={2.6,.8,-2,.7},tool={-.3,line,.4},lean=-.12})},{.4,with(low,{rock=0,r={2.9,.7,-1.9,.6},tool={-.5,line,.5},lean=-.06})}}}
      -- Three arrows in a fan. The bow lies flat, and the whole body turns with it.
      local flat=shot{hip=-2.6,lean=.1,tool={.05,line,1.35},l={0,.5,3.66,.2},r={2.7,.3,-.5,.6},rock=1,pull=1}
      T.sweep={up={{.4,with(flat,{pull=0,turn=-1.5,yaw=-.9,l={-.5,.55,2.8},r={-.5,.5,1.1,.3}})},{1,with(flat,{turn=-1.5,yaw=-.95})}},hit=with(flat,{pull=0,rock=0,turn=-.9,yaw=-.5}),
        back={{0,with(flat,{pull=0,rock=0,turn=-.35,yaw=-.1,r={2.8,.7,-1.8,.6}})},{.4,with(flat,{pull=0,rock=0,turn=-.1,yaw=0,r={2.2,.7,-1.6,.5}})}}}
    elseif kind=='blade' or kind=='shield' then
      local guard=kind=='shield' and {-.3,.6,1.2} or nil
      T.heavy={up={{.5,{hip=-2.2,lean=.2,turn=-.9,yaw=-.5,r={-1.7,.9,-1.9},l=guard or {-.6,.6,-.4,.3},tool={-2.2,-.6,0},fl={3.4},fr={-3}}},
          {1,{hip=2,lean=-.24,turn=-.5,yaw=-.2,nod=-.12,r={1.75,.98,-.7,.8},l=guard or {1.6,.9,-.1,.8},tool={2.15,.12,0},fl={1,-.4,.7},fr={-1,-.4,.7}}}},
        hit={hip=-4.6,fore=4.6,lean=.62,turn=.3,nod=-.25,r={-.5,.97,-.2},l=guard or {-1.9,.85,2.2},tool={-.6,.05,0},fl={-5.4,0,.8},fr={6.6}},
        back={{0,{hip=-5.2,fore=4.8,lean=.72,turn=.5,nod=-.2,r={-.95,.95,.3},l=guard or {-2,.85,2.3},tool={-.45,.3,0},fl={-5.4,0,.8},fr={6.6}}},{.45,{hip=-4.4,fore=4,lean=.5,turn=.5,r={-1,.9,.4},l=guard or {-1.8,.85,2},tool={-.5,.3,0},fl={-5.4,0,.8},fr={6.6}}}}}
      -- The whole body turns once around, and the blade draws a circle.
      local out={hip=-2.4,lean=.1,r={-.05,.98,-1.7,.3},l=guard or {.1,.9,2.2,.3},tool={-.02,-.4,1.5},fl={2.6,.8},fr={-2.2,.8,.2}}
      T.sweep={up={{.6,with(out,{turn=-1.1,yaw=-.6,r={-.3,.9,-1.9,.3},tool={-.1,-1,1.5}})},{1,with(out,{turn=-1.2,yaw=-.7,r={-.2,.92,-2,.3},tool={-.05,-1,1.5}})}},hit=with(out,{turn=.2}),back={{0,with(out,{turn=.9,yaw=.4,r={-.1,.96,-.6,.3},tool={0,.6,1.5}})},{.4,with(out,{turn=.8,yaw=.3,r={-.3,.9,-.4,.3},tool={.1,.8,1.4}})}}}
    else
      -- Without a blade, the strong blow is a push from the ground, and the wide one is a turn with open sleeves.
      T.heavy={up={{.5,{hip=-3.4,lean=.3,nod=.1,r={-.9,.8,-.5},l={-.9,.8,.5},fl={2,.4},fr={-2,.4}}},{1,{hip=1.4,lean=-.24,nod=-.2,r={1.7,.95,-.8,.7},l={1.7,.95,.8,.7},tool=kind and {1.75,0,0},fl={1,0,.6},fr={-1,0,.6}}}},
        hit={hip=-3.4,fore=3,lean=.5,nod=-.1,r={-.3,.97,-.5},l={-.3,.97,.5},tool=kind and {-.35,0,0},slip=kind and 5,fl={-3.6,0,.5},fr={5}},back={{0,{hip=-3.8,fore=3,lean=.55,r={-.6,.95,-.6},l={-.6,.95,.6},tool=kind and {-.3,0,0},slip=kind and 5,fl={-3.6,0,.5},fr={5}}},{.4,{hip=-2.6,fore=2,lean=.3,r={-.8,.9,-.8},l={-.8,.9,.8},tool=kind and {.5,0,0},fl={-3.6,0,.5},fr={5}}}}}
      T.sweep={up={{1,{hip=-1.8,turn=-1.1,yaw=-.5,r={-.2,.9,-2.2,.3},l={-.3,.8,-.8,.3},tool=kind and {.1,-.9,0},fl={2.4},fr={-2}}}},hit={hip=-2,lean=.1,r={0,.97,-.8,.3},l={0,.97,1.6,.3},tool=kind and {.1,0,0}},
        back={{0,{hip=-1.6,turn=1,yaw=.4,r={-.1,.9,.6,.3},l={-.2,.9,2.4,.3},tool=kind and {.1,.8,0},fl={-2},fr={2.4}}},{.4,{hip=-1,turn=.7,yaw=.2,r={-.6,.9,.2,.2},l={-.7,.9,1.8},tool=kind and {.7,.5,0}}}}}
    end
    -- A leap over the foe: a full turn over the head, with the knees at the chest.
    local tuck={hip=-1,lean=.75,nod=.35,r={-1.2,.75,-.7},l=(not bow) and {-1.2,.75,.7} or nil,fl={5,-.5,.2,8},fr={5,-.5,.2,8}}
    T.leap={up={{.4,{hip=-5,lean=.5,nod=-.3,r={-2.3,.9,-1.4},l=not bow and {-2.3,.9,1.4} or nil,fl={1,-.4,.2},fr={-1,-.4,.2}}},{.62,{hip=1.4,lean=.1,nod=-.2,r={1.6,.95,-.8,.5},l=not bow and {1.6,.95,.8,.5} or nil,tool=armed and not bow and {2,.1,0} or nil,fl={-1.4,-.4,.9,1},fr={-2.4,-.4,.9,1}}},{.84,tuck},{1,with(tuck,{hip=0,lean=.4,fl={3,-.4,.1,4},fr={3,-.4,.1,4}})}},
      hit={hip=-5,fore=1,lean=.36,nod=-.2,r={-.6,.9,-1.4},l=not bow and {-1.4,.9,1.8} or nil,tool=armed and not bow and {-.4,0,0} or nil,fl={2.4,.4},fr={-2.6,.4,.3}},
      back={{0,{hip=-5.4,fore=1,lean=.4,nod=-.15,r={-1.6,.9,-1.8},l=not bow and {-1.7,.9,1.9} or nil,tool=armed and not bow and {-.5,-.4,0} or nil,fl={2.4,.4},fr={-2.6,.4,.3}}},{.45,{hip=-2.4,lean=.14,fl={2.4,.4},fr={-2.6,.4,.3}}}}}
    -- A light leaf flies from the open hand.
    T.throw={up={{.5,{turn=-.6,yaw=-.3,lean=-.1,r={-.4,.6,-1.5,.5},rock=armed and 0 or 1,fl={3},fr={-2.6,0,.2}}},{1,{hip=-.8,turn=-.9,yaw=-.4,lean=-.18,gaze=.2,r={2.2,.7,-1.6,.85},l=not bow and {.1,.9,1,.2} or nil,tool=armed and not bow and {2,.2,0} or nil,rock=1,fl={3.4},fr={-2.8,0,.3}}}},
      hit={hip=-1.4,fore=2,lean=.2,turn=.3,r={.3,.98,-.6,.3},l=not bow and {-1.4,.8,1.7} or nil,tool=armed and not bow and {.4,.1,0} or nil,rock=0,fl={3.4},fr={-2.8,0,.5}},
      back={{0,{hip=-1.6,fore=2,lean=.3,turn=.55,r={-.5,.95,.3},l=not bow and {-1.7,.85,1.8} or nil,fl={3.4},fr={-2.8,0,.6}}},{.5,{hip=-.8,fore=1,lean=.1,turn=.3,fl={3.4},fr={-2.8,0,.3}}}}}
    -- A spell: the hands gather light at the belly, lift it over the head, and let it go.
    local cup={r={-.7,.62,-.22,.2},l={-.7,.62,.22,.2}}
    T.cast={up={{.35,with(cup,{hip=-1.8,lean=.14,nod=.24,rock=.4,tool=kind and {1.5,0,0}})},{1,{hip=1,lean=-.18,nod=-.3,r={1.35,.94,-.5,.6},l={1.35,.94,.5,.6},rock=1.3,tool=kind and {1.5,0,0},fl={.8,0,.5},fr={-.8,0,.5}}}},
      hit={hip=-1.6,fore=2.2,lean=.18,nod=-.05,r={.1,.97,-.5,.3},l={.1,.97,.5,.3},rock=1.6,tool=kind and {1.4,0,0},fl={-2.4,0,.4},fr={3.4}},
      back={{0,{hip=-1.4,fore=2,lean=.14,r={-.1,.92,-1.4,.3},l={-.1,.92,1.4,.3},rock=0,tool=kind and {1.4,0,0},fl={-2.4,0,.4},fr={3.4}}},{.5,{hip=-.6,fore=1,r={-.8,.9,-1.6},l={-.8,.9,1.6},rock=0,tool=kind and {1.5,0,0},fl={-2.4,0,.2},fr={3.4}}}}}
    T.raise={up={{.4,{hip=-.8,nod=.1,r={-.5,.5,-.4,.3}}},{1,{hip=.6,lean=-.12,nod=-.26,r=bow and {-1.6,.9,-1.6} or {1.5,.97,-.9,.5},l=bow and {1.45,.96,1.1,.5} or nil,tool=bow and {1.2,0,0} or kind and {1.5,0,0} or nil,rock=not kind and 1 or 0,fl={.6,0,.3},fr={-.6,0,.3}}}},
      hit={hip=1,lean=-.16,nod=-.32,r=bow and {-1.6,.9,-1.8} or {1.5,.99,-.9,.5},l=bow and {1.45,.98,1.1,.5} or nil,tool=bow and {1.2,0,0} or kind and {1.5,0,0} or nil,rock=not kind and 1.7 or 0,jaw=.7,fl={.6,0,.5},fr={-.6,0,.5}},
      back={{0,{hip=.6,lean=-.1,nod=-.2,r=bow and {-1.6,.9,-1.7} or {1.3,.95,-1.1,.5},l=bow and {1.3,.95,1.1,.5} or nil,tool=bow and {1.1,0,0} or kind and {1.5,0,0} or nil}}}}
    -- The hand goes from the heart to the front, and the head bows.
    local palm=kind and kind~='bow' and 'l' or 'r'
    local function greet(h,t) local d=palm=='l' and -1 or 1 t[palm]={h[1],h[2],h[3]*d,h[4]} return t end
    T.greet={{.24,greet({-.36,.42,-.02,.45},{hip=-.4,lean=.08,nod=.16})},{.42,greet({-.34,.42,.02,.45},{hip=-.8,lean=.24,nod=.34})},{.66,greet({-.16,.92,-.55,.15},{hip=0,fore=.6,lean=.06,nod=-.04,smile=1,ear=.6})},{.84,greet({-.2,.93,-.75,.15},{fore=.6,lean=.04,nod=0,smile=1,ear=.6})}}
    -- Songs and music --------------------------------------------------------------
    local function voice(i) return ({.5,1,.35,.85,.2,1,.7,.3})[i%8+1] end
    T.sing={enter={{1,{lean=-.05,nod=-.1,r={-.36,.44,0,.45},l={-.75,.8,1.5,.1},jaw=.3}}},stay={},quick=40,rate=.5}
    for i=0,15 do
      local a=TAU*i/16
      T.sing.stay[i+1]={i/16,{hip=.3+.4*sin(2*a),left=.9*sin(a),side=.05*sin(a),lean=-.07-.03*cos(2*a),nod=-.16+.1*cos(2*a),cock=.09*sin(a),gaze=.16*sin(a),jaw=voice(i),ear=.5,
        r={-.34,.44,0,.45},l=(bow or kind=='shield') and hold.l or {-.62+.4*sin(a),.86,1.45+.3*sin(a),.15}}}
    end
    if o.harp then
      -- The harp stands on the left arm and leans on the shoulder. The right hand plays, and the left one answers.
      local function pluck(i) return {-.12+.3*((i*3)%4)/3,.6+.12*(i%2),.42-.1*(i%3),.4} end
      T.play={enter={{1,{prop=1,l={-.52,.56,1.05,.2},r=pluck(0)}}},stay={},quick=40,rate=.5}
      for i=0,15 do local a=TAU*i/16
        T.play.stay[i+1]={i/16,{prop=1,hip=.2*sin(2*a),left=.6*sin(a),side=.035*sin(a),lean=-.03,nod=.12+.06*sin(2*a),gaze=.34+.1*sin(a),cock=.1+.06*sin(a),l={-.52,.56,1.05,.2},r=pluck(i)}}
      end
    else
      T.play={enter={{1,{prop=1,r={.2,.6,-.12,.75},l={.24,.52,.5,.6}}}},stay={},quick=40,rate=.5}
      for i=0,15 do local a=TAU*i/16
        T.play.stay[i+1]={i/16,{prop=1,hip=.3*sin(2*a),left=.8*sin(a),side=.05*sin(a),lean=.02+.05*sin(a),nod=.12+.08*sin(a),gaze=-.12,cock=.12+.05*sin(a),r={.2+.03*(i%2),.6,-.12,.75},l={.24-.03*(i%2),.52,.5,.6}}}
      end
    end
    -- A slow dance. The body turns, one arm is high and the other one is wide, and then they change.
    T.dance={enter={{1,{lean=-.04,r={1.2,.93,-1.1,.4},l={-.15,.95,1.7,.2}}}},stay={},quick=48,rate=.5}
    for i=0,15 do
      local a=TAU*i/16
      local g=.5+.5*cos(a)
      local step=max(0,sin(4*a))
      T.dance.stay[i+1]={i/16,{hip=-.4+.9*sin(4*a),left=1.6*sin(2*a),side=.1*sin(2*a),lean=-.05,nod=-.08,cock=.12*sin(2*a),gaze=.2*cos(a),smile=1,ear=.6,
        r={-.2+1.45*g,.95,-1.75+.75*g,.2+.3*g},l={1.25-1.45*g,.95,1-(-.75)*g,.5-.3*g},
        fl={.9*sin(2*a),.2,.3*step,.9*step},fr={-.9*sin(2*a),.2,.3*max(0,-sin(4*a)),.9*max(0,-sin(4*a))}}}
    end
    -- One knee goes down, the hand picks a herb, looks at it and puts it away.
    local pick=with(kneeling,{lean=.52,nod=.3})
    T.gather={{.18,with(pick,{r={-.95,.95,-.3},l={-1,.6,.9}})},{.34,with(pick,{lean=.6,r={-1.05,.99,.1},l={-1,.6,.9}})},{.46,with(kneeling,{lean=.14,nod=.26,gaze=.1,r={-.2,.56,-.1,.35},rock=1,l={-.9,.6,.8}})},
      {.62,with(kneeling,{lean=.12,nod=.3,gaze=.12,r={-.14,.55,-.05,.35},rock=1,l={-.8,.62,.7}})},{.74,with(kneeling,{lean=.18,nod=.3,gaze=.3,r={-.8,.56,.9,.1},rock=0,l={-.76,.62,.8}})},{.86,{hip=-2,lean=.18,r={-1.1,.8,-.6},fl={3},fr={-3,0,.4}}}}
    -- An open book on the left hand. The right hand turns a page.
    local text={prop=1,nod=.34,lean=.04,l={-.5,.6,.36,.15},r={-.62,.62,-.5,.1}}
    T.read={enter={{1,text}},stay={{0,text},{.2,with(text,{gaze=.12})},{.38,with(text,{gaze=-.12})},{.44,with(text,{r={-.42,.68,-.25,.3},gaze=.1})},{.52,with(text,{r={-.36,.72,.42,.35},gaze=.12,palm=1})},{.6,text},{.8,with(text,{gaze=.12,cock=.06})}},quick=24}
    -- An elf sits on the ground with the legs to one side.
    local seat={hip=(3.6-m.hip)/m.leg,fore=-1.6,left=-1,lean=.02,side=.06,nod=.04,fl={6.4,-3.4,1.1,.4},fr={3.6,2.8,1.1,.2},r={-1.2,.96,-1.9},l={-.85,.84,.6}}
    T.sit={enter={{.6,with(seat,{hip=(9-m.hip)/m.leg,lean=.34,r={-1.2,.95,-1.6}})},{1,seat}},stay={{0,seat},{.3,with(seat,{gaze=.4,cock=.08,nod=-.08})},{.5,with(seat,{gaze=.3,cock=.1,nod=-.05})},{.75,with(seat,{gaze=-.2,nod=.08})}},quick=16}
    local bowed=with(kneeling,{lean=.12,nod=.42,r=sword and {-.5,.5,-.1,.2} or kind=='staff' and hold.r or {-.36,.44,0,.4},tool=sword and {-1.55,0,0} or nil,l=bow and {-.7,.7,1.3} or kind=='shield' and {-.9,.7,1} or {-1.05,.86,.9}})
    T.kneel={enter={{1,bowed}},stay={{0,bowed},{.5,with(bowed,{nod=.36,hip=down+.2})}},quick=8}
    -- The head goes first, then the shoulders, and the feet stay.
    T.look={{.14,{gaze=.82}},{.3,{gaze=.7,turn=.5,yaw=.14}},{.44,{gaze=.62,turn=.5,yaw=.14}},{.58,{gaze=-.84,turn=.3,yaw=.06}},{.74,{gaze=-.68,turn=-.46,yaw=-.12}},{.86,{gaze=-.6,turn=-.44,yaw=-.12}}}
    -- A laugh behind the hand.
    local mirth=greet({.3,.42,-.1,.6},{lean=-.08,nod=-.12,jaw=.8,smile=1,ear=1})
    T.laugh={{.16,mirth},{.32,with(mirth,{lean=.1,nod=.14,jaw=1,hip=-.6})},{.48,with(mirth,{lean=-.1,nod=-.18,jaw=.6})},{.64,with(mirth,{lean=.08,nod=.12,jaw=1,hip=-.6})},{.82,with(mirth,{lean=-.04,nod=-.06,jaw=.5})},
      more=function(C,u,g) C[W.side]=C[W.side]+.035*sin(u*64)*hump(u,.06,.16,.8,.95)*g end}
    T.cheer={{.12,{hip=-1.6,lean=.1,nod=.1}},{.28,{hip=1.2,lean=-.12,nod=-.3,jaw=1,smile=1,ear=1,r={1.4,.96,-1.1,.5},l=not bow and {1.4,.96,1.1,.5} or {.9,.8,1.5,.4},tool=kind and {1.4,0,0},fl={0,0,.5,1},fr={0,0,.5,1}}},{.5,{hip=-1,nod=-.1,jaw=.5,r={1,.8,-1.3,.5},l=not bow and {1,.8,1.3,.5} or nil,tool=kind and {1.3,0,0}}},
      {.72,{hip=1.2,lean=-.12,nod=-.3,jaw=1,smile=1,ear=1,r={1.4,.96,-1.1,.5},l=not bow and {1.4,.96,1.1,.5} or {.9,.8,1.5,.4},tool=kind and {1.4,0,0},fl={0,0,.5,1},fr={0,0,.5,1}}}}
    T.shift={{.24,{hip=-.4,left=1.3,side=-.06,cock=.05,fr={0,.2,.25}},0,0},{.76,{hip=-.4,left=1.3,side=-.06,cock=.05,fr={0,.2,.25}},0,0}}
    -- Children do not stand still for long.
    if o.age then
      T.hop={{.14,{hip=-3,lean=.3,nod=-.1,r={-2.2,.85,-1.3},l={-2.2,.85,1.3}}},{.32,{hip=1.6,pz=4.5,nod=-.3,jaw=.8,smile=1,r={1.1,.9,-1.4,.5},l={1.1,.9,1.4,.5},fl={0,0,.5,1.6},fr={0,0,.5,1.6}}},{.48,{hip=-2.6,lean=.2,r={-.6,.9,-1.6},l={-.6,.9,1.6}},1.4,1},
        {.66,{hip=1.6,pz=4.5,nod=-.3,jaw=.8,smile=1,r={1.1,.9,-1.4,.5},l={1.1,.9,1.4,.5},fl={0,0,.5,1.6},fr={0,0,.5,1.6}}},{.84,{hip=-2.4,lean=.2,r={-.8,.9,-1.5},l={-.8,.9,1.5}},1.4,1}}
      -- The hands cover the face, and one eye looks between them.
      local shy={hip=-4.6,lean=.4,nod=.2,r={.62,.34,-.3,.6},l={.62,.34,.3,.6},ear=-.8}
      T.hide={enter={{1,shy}},stay={{0,shy},{.3,with(shy,{hip=-4,gaze=.3,nod=0,r={.3,.4,-.8,.5}})},{.42,with(shy,{hip=-4,gaze=.35,nod=-.05,r={.3,.4,-.8,.5}})},{.56,shy},{.8,with(shy,{gaze=-.2})}},quick=24}
    end
    return T
  end

  -- The bow, the ears and the things in the hands -------------------------------------------
  local function show(n,k) Z[n]=k>.03 and min(1,k*1.4) or 0 end
  local function place(s,p,C,D)
    local m,o=s.m,s.o
    local hr=m.hr
    -- The ears tell the mood. They go up in a laugh and down in fear.
    local up=C[W.ear]*.42
    joint(EAR,HEAD,-.3,hr*.7,.3,-.05*C[W.ear],0,up) joint(EAR+1,HEAD,-.3,-hr*.7,.3,.05*C[W.ear],0,-up)
    local jaw=C[W.jaw]
    spot(LIP,HEAD,hr*.82,0,-1.6-.3*jaw) stretch(LIP,1,1,max(.1,jaw)) Z[LIP]=jaw>.12 and 1 or 0
    local rock=C[W.rock]
    if m.lefty then K.draw(s,p,C) end
    if o.shield then
      local x,y,z=B.where(HAND)
      local a=C[W.sa]
      joint(GUARD,0,x+1.4*cos(a),y+1.4*sin(a),z,a,C[W.sb],C[W.sc])
      B.above(GUARD,8.6*abs(cos(C[W.sb]))*(1-p.fall)+p.fall)
    end
    if o.pole then Z[TOOL]=1 end
    local prop=C[W.prop]
    if o.harp then
      -- On the back at rest, and on the left arm in a song.
      local k=on(p,'play')>0 and prop or 0
      if k>.5 then joint(HARP,CHEST,3.2,3.4*m.w,.6,.5,-.1,.1) else joint(HARP,CHEST,-5.4,.4,-3,pi/2,0,.35) Z[HARP]=.86 end
    elseif o.flute then
      if prop>.2 and p.act=='play' then aim(FLUTE,HEAD,hr*.95,0,-1.6,.42,-.9,-.5) show(FLUTE,prop) else Z[FLUTE]=0 end
    end
    if o.book then
      if prop>.2 and p.act=='read' then
        joint(BOOK,CHEST,6.4,.2,-5.4,0,.62,0) show(BOOK,prop)
        local page=C[W.palm]
        joint(PAGE,BOOK,0,0,1.2,0,0,page*2.6) Z[PAGE]=page>.05 and page<.95 and 1 or 0
      else Z[BOOK],Z[PAGE]=0,0 end
    end
    if o.basket then
      -- It hangs on the left arm and stays level.
      local x,y,z=B.where(FORE)
      local u,v,w=B.where(HAND)
      local sway=.5*sin(TAU*p.step)*p.pace
      joint(BASKET,0,(x+u)*.5+.4*sway,(y+v)*.5+.6,max(2.6,(z+w)*.5-4.8),0,.12*sway,.1*sway)
    end
    -- The light in the hands.
    local x,y,z=0,0,0
    if rock>0 and not m.lefty or m.lefty and p.act=='cast' then
      if p.act=='cast' then
        local a,b,c=B.where(HAND,CHEST) local d,e,f=B.where(HAND+1,CHEST)
        spot(SPARK,CHEST,(a+d)*.5+1.2,(b+e)*.5,(c+f)*.5+1.4) Z[SPARK]=rock*1.1
      elseif p.act=='raise' then spot(SPARK,HAND+1,1.6,0,.6) Z[SPARK]=rock
      else Z[SPARK]=0 end
    else Z[SPARK]=0 end
    if (p.act=='throw' or p.act=='gather') and rock>.3 then spot(SPARK+1,HAND+1,1,0,.8) else Z[SPARK+1]=0 end
  end
  -- Two slow turns in one round of the clock.
  local function whirl(s,p)
    if p.act=='dance' then return TAU*((p.time*.5)%1),p.k or 0 end
    if p.act=='sweep' and s.m.tip then
      local at=p.at or 1
      local u=(p.u-(at<1 and at-.22 or .4))/.5
      return TAU*ease(u),p.k or 0
    end
    return 0,0
  end
  local function flip(s,p)
    if p.act~='leap' then return 0,0,0 end
    local at=(p.at or 1)<1 and not p.free and p.at or .55
    local v=p.u/max(.02,at)
    -- Without a jump of the rules, the body itself goes high enough for the turn.
    return TAU*ease((v-.55)/.4),p.k or 0,(24-12*(p.hop or 0))*s.m.leg
  end
  M.elf=K.plan{
    acts={'flinch','roar','heavy','sweep','throw','leap','cast','raise','greet','sing','play','dance','gather','read','sit','kneel','look','laugh','cheer','shift','hop','hide'},
    beats={dance=true,sing=true,play=true},
    measure=measure,draw=shapes,base=base,moves=moves,place=place,whirl=whirl,flip=flip,falls=1,gait={1.1,24,118,3.4},
    idle=function(o)
      if o.age then return {{'look',2.4},{'hop',1.3},{'laugh',1.8},{'gather',2.8}} end
      return {{'look',3.6},{'shift',3.6,.24,.76},o.weapon and {'look',3} or {'gather',3.4}}
    end}
end

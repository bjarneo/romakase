-- The pictures, the places and the rules test of the daemons of the deep.
local T={}
local pi,floor,abs,min,max,sqrt,sin,cos=math.pi,math.floor,math.abs,math.min,math.max,math.sqrt,math.sin,math.cos

-- Pictures ------------------------------------------------------------------------
function T.art(kit)
  local S,icon,thing,put,keep,rune,hash,mix=kit.S,kit.icon,kit.thing,kit.put,kit.keep,kit.rune,kit.hash,kit.mix
  local limb,ball,egg,tri,quad,dot,box=S.limb,S.ball,S.egg,S.tri,S.quad,S.dot,S.box
  local gold,silver,ink=0xf0b93a,0xdfe8f6,kit.ink
  local gloam,glow,pale=0x7a3ee0,0xb98aff,0xecdcff

  -- A crystal with a sharp point, from a foot to a tip. w is its half width.
  local function shard(s,x,y,z,u,v,q,w,a,b)
    local mx,my,mz=x+(u-x)*.62,y+(v-y)*.62,z+(q-z)*.62
    limb(s,x,y,z,mx,my,mz,w*.75,w,a) limb(s,mx,my,mz,u,v,q,w,.12,b or a) limb(s,x+.5,y,z,u+.4,v,q,w*.34,.1,pale,true)
  end
  icon('gloam_shard',function(s) S.face(s,0) shard(s,0,-3.4,-5,0,-5.4,3.2,2.1,0x3a2068) shard(s,.4,3.2,-5,0,5.6,2,1.9,0x3a2068) shard(s,1.4,0,-6,1.4,.8,8.4,2.9,0x54309a,0x7a4ad0) end)
  -- A curved horn with rings. The root still burns.
  icon('bale_horn',function(s)
    S.face(s,0)
    local x,z=-4.4,-4.2
    for i=0,7 do
      local a=.05+i*.24
      local u,v=x+cos(a)*2.05,z+sin(a)*2.05
      limb(s,0,x,z,0,u,v,3.2-i*.4,3.2-(i+1)*.4,i<1 and 0xff8a2a or i%2==0 and 0x5a4038 or 0x7a5a48,i<1)
      x,z=u,v
    end
    ball(s,.5,-4.9,-4.4,2.1,0xffd070,true)
  end)
  -- A heart of ice in a cage of frost.
  icon('rime_heart',function(s)
    S.face(s,0)
    egg(s,0,-2.3,1.8,2.6,3.1,3.1,0x5ab4ee) egg(s,0,2.3,1.8,2.6,3.1,3.1,0x5ab4ee) limb(s,0,0,.4,0,0,-6,4.1,.5,0x4a9ce0)
    ball(s,2.6,0,0,1.9,0xf0feff,true)
    for i=0,4 do local a=.5+i*1.1 limb(s,1.6,cos(a)*4.4,sin(a)*4.2,1,cos(a)*7.6,sin(a)*7,.8,.12,0xe4faff,true) end
  end)
  -- A ring with a stone, and a pendant on a chain.
  local function ring(name,metal,stone,fn)
    icon(name,function(s)
      S.face(s,math.rad(30))
      for i=0,13 do local a=i*2*pi/14 ball(s,0,cos(a)*4.3,sin(a)*4.3-2,1.25,metal) end
      fn(s)
    end)
  end
  ring('gloam_ring',silver,nil,function(s) shard(s,.8,0,2,.8,0,8.4,1.9,0x54309a,0x7a4ad0) shard(s,.6,-1.6,2,.4,-4,5.6,1.1,0x3a2068) shard(s,.6,1.6,2,.4,4,5.6,1.1,0x3a2068) end)
  ring('bale_ring',0x5a4a50,nil,function(s) ball(s,1,0,3.4,2.3,0xff7a1e,true) limb(s,1.6,0,3.6,1.6,.6,8,1.6,.12,0xffc23a,true) for k=-1,1,2 do limb(s,.4,k*2.4,2.4,.6,k*4.6,6.6,1,.12,0xf1e6c8) end end)
  ring('rime_ring',silver,nil,function(s) egg(s,.8,0,3.8,1.9,2.2,2.4,0x5ab4ee) ball(s,2.2,0,3.8,1.1,0xf0feff,true) for i=0,4 do local a=i*pi/4 limb(s,.8,cos(a)*2,3.8+sin(a)*2,.8,cos(a)*4.6,3.8+sin(a)*4.6,.6,.12,0xe4faff,true) end end)
  local function pendant(name,metal,fn)
    icon(name,function(s)
      S.face(s,0)
      for i=0,11 do local a=-.2+i*(pi+.4)/11 ball(s,0,cos(a)*4.8,sin(a)*4.4+2.2,.72,metal) end
      fn(s)
    end)
  end
  pendant('gloam_charm',silver,function(s) for k=-1,1,2 do limb(s,0,k*2.4,.6,0,k*2.4,-5.4,.55,.55,silver) end limb(s,0,-2.4,.8,0,2.4,.8,.7,.7,silver) limb(s,0,-2.4,-5.6,0,2.4,-5.6,.7,.7,silver) shard(s,.8,0,-5,.8,0,.4,1.5,0x54309a,glow) end)
  pendant('bale_charm',gold,function(s) for k=-1,1,2 do limb(s,0,0,.4,0,k*3.2,-1,1.7,1.4,0x6a4c3c) limb(s,0,k*3.2,-1,0,k*4.4,-5.4,1.4,.15,0xf1e6c8) end ball(s,1.6,0,.2,1.6,0xff6a1e,true) end)
  pendant('rime_charm',silver,function(s) for i=0,5 do local a=i*pi/3+pi/6 limb(s,.6,0,-2.4,.6,cos(a)*4.4,sin(a)*4.4-2.4,.95,.3,0x9ae4ff,true) end egg(s,1,0,-2.4,1.5,2.1,2.1,0x5ab4ee) ball(s,2.2,0,-2.4,1,0xffffff,true) end)

  -- Signs beside the bars: the torch, the gloom of a seer and a body that burns.
  icon('torch_sign',function(s) S.face(s,0) limb(s,0,-2.4,-8,0,.4,0,1.2,1.5,0x9a6a3c) limb(s,0,.2,-.6,0,.8,1.6,2.4,2.8,0x5a4038) ball(s,.8,1.2,3.4,3.2,0xff8a1e,true) limb(s,1,1.2,3.4,1,2.2,9,2.7,.2,0xff8a1e,true) limb(s,2,1.2,3.2,2,1.6,6.6,1.8,.15,0xffe27a,true) end)
  icon('gloom',function(s) S.face(s,0) egg(s,-1,0,0,1,7.6,4.6,0x2c1450) egg(s,0,0,0,1.2,5.8,3.2,0x8a5ae0) ball(s,1.4,0,0,2.5,0x1a0a30) ball(s,2.8,.8,.9,.9,pale,true) limb(s,3,-6.4,-6,3,6.4,6,.85,.85,0xffd0e0,true) end)
  icon('burning',function(s) S.face(s,0) ball(s,0,0,-3,4.4,0xf0501e,true) limb(s,0,-2,-2,0,-3.6,4.6,2.8,.2,0xf0501e,true) limb(s,0,1.6,-2,0,3.6,6,2.8,.2,0xf0501e,true) limb(s,.6,0,-2,.6,-.2,8.4,3.2,.2,0xff8a1e,true) limb(s,1.6,.2,-3.6,1.6,.4,3.2,2.4,.2,0xffe27a,true) end)

  -- Two eyes in the dark.
  local s=S.new(20,14,10,7) s.density=2
  for y=0,13 do for x=0,19 do
    local v=0
    for k=-1,1,2 do
      -- The eyes slant down to the middle.
      local a,b=x+.5-10-k*4.4,y+.5-7+k*(x+.5-10-k*4.4)*.32
      v=max(v,1-sqrt((a/3.6)^2+(b/2.3)^2))
    end
    if v>0 then put(s,x,y,v>.62 and 0xffffff or v>.36 and pale or v>.16 and 0xc89aff or 0x7a3ee0,v>.24 and 255 or v>.1 and 190 or 90) end
  end end
  keep('gloam_eyes',s,true)

  -- The chain of a great daemon: a link that is hot, and the hook at its end.
  -- Each has 8 pictures, one for each 22.5 degrees on the screen, because the chain can point to all sides.
  for d=0,7 do
    local ux,uy=cos(d*pi/8),sin(d*pi/8)
    s=S.new(34,34,17,17) S.clear(s) s.k=2 s.density=2 S.face(s,0)
    -- The wide side of a link: two bars and two round ends.
    for e=-1,1,2 do limb(s,0,-ux*2.6-uy*e*2.1,-uy*2.6+ux*e*2.1,0,ux*2.6-uy*e*2.1,uy*2.6+ux*e*2.1,1.05,1.05,e>0 and 0xffb040 or 0xff7a1e,true) end
    for e=-1,1,2 do for k=0,4 do local a=-pi/2+k*pi/4 local x,y=cos(a)*2.1*e,sin(a)*2.1 ball(s,.1,ux*(2.6*e+x)-uy*y,uy*(2.6*e+x)+ux*y,1.05,k==2 and 0xffe070 or 0xff9a30,true) end end
    S.outline(s,ink) keep('bale_link_'..d,s)
    s=S.new(34,34,17,17) S.clear(s) s.k=2 s.density=2 S.face(s,0)
    limb(s,0,-ux*4.4,-uy*4.4,0,ux*4.4,uy*4.4,1.3,1.3,0xff7a1e,true) limb(s,1,-ux*3.4-uy*.4,-uy*3.4+ux*.4,1,ux*3.4-uy*.4,uy*3.4+ux*.4,.55,.55,0xffe070,true)
    S.outline(s,ink) keep('bale_edge_'..d,s)
    -- A streak of the wind that a pair of wings makes.
    s=S.new(60,60,30,30) S.clear(s) s.k=2 s.density=2 S.face(s,0)
    limb(s,0,-ux*12,-uy*12,0,ux*9,uy*9,.12,.62,0xe8e0d2,true)
    keep('gale_'..d,s)
  end
  s=S.new(34,34,17,17) S.clear(s) s.k=2 s.density=2 S.face(s,0)
  ball(s,0,0,0,2.4,0x5a464a)
  for i=0,3 do local a=i*pi/2+pi/4 limb(s,0,0,0,.4,cos(a)*4,sin(a)*4,1.5,1.2,0x5a464a) limb(s,.4,cos(a)*4,sin(a)*4,1,cos(a+.5)*6.4,sin(a+.5)*6.4,1.2,.12,0xffa040,true) end
  ball(s,2.2,0,0,1.5,0xffd070,true)
  S.outline(s,ink) keep('bale_hook',s)

  -- The crack of a Gloam Tide, flat on the ground. Five arms go out from a dark mouth, and small ones leave them.
  local W2,H2=288,152
  local crack,light=S.new(W2,H2,W2/2,H2/2),S.new(W2,H2,W2/2,H2/2)
  S.clear(crack) S.clear(light) crack.density,light.density=2,2
  local lines={}
  local function arm(x,y,a,l,w,depth)
    local n=max(3,floor(l*5))
    for i=1,n do
      local turn=(hash(#lines,depth*7+3,911)-.5)*1.5
      local u,v=x+cos(a+turn)*l/n,y+sin(a+turn)*l/n
      local w2=w*(1-i/n)^.8
      lines[#lines+1]={x,y,u,v,w*(1-(i-1)/n)^.8,w2}
      if depth<2 and i>1 and i<n and hash(#lines,depth,913)<.42 then arm(u,v,a+(hash(#lines,depth,917)<.5 and -1 or 1)*(.7+hash(#lines,depth,919)*.5),l*(1-i/n)*.75,w2*.8,depth+1) end
      x,y=u,v
    end
  end
  for i=0,4 do local a=i*2*pi/5+.35+(hash(i,1,907)-.5)*.5 arm(cos(a)*.12,sin(a)*.12,a,1.55+hash(i,2,907)*.6,.34,0) end
  -- How deep each pixel lies inside the crack, in tiles. A number below 0 is solid ground.
  local field={}
  for py=0,H2-1 do for px=0,W2-1 do
    -- The place on the ground plan, in tiles.
    local sx,sy=(px+.5-W2/2)/2,(py+.5-H2/2)/2
    local x,y=sx/32+sy/16,sy/16-sx/32
    local best=.42-sqrt(x*x+y*y)+(hash(floor(x*9),floor(y*9),921)-.5)*.06
    for i=1,#lines do
      local q=lines[i]
      local dx,dy=q[3]-q[1],q[4]-q[2]
      local u=max(0,min(1,((x-q[1])*dx+(y-q[2])*dy)/(dx*dx+dy*dy)))
      local d=sqrt((x-q[1]-dx*u)^2+(y-q[2]-dy*u)^2)
      best=max(best,q[5]+(q[6]-q[5])*u-d)
    end
    field[py*W2+px]=best+(hash(px,py,923)-.5)*.018
  end end
  -- Soft noise: the light in the deep has currents.
  local function soft(x,y,seed)
    local a,b=floor(x),floor(y)
    local u,v=x-a,y-b
    u,v=u*u*(3-2*u),v*v*(3-2*v)
    local p,q=hash(a,b,seed)+(hash(a+1,b,seed)-hash(a,b,seed))*u,hash(a,b+1,seed)+(hash(a+1,b+1,seed)-hash(a,b+1,seed))*u
    return p+(q-p)*v
  end
  local WALL=13
  for py=0,H2-1 do for px=0,W2-1 do
    local best=field[py*W2+px]
    if best>-.075 then
      if best<=-.028 then put(crack,px,py,hash(px,py,925)<.5 and 0x2a2036 or 0x3a2c4a,best<-.05 and 120 or 210)
      elseif best<=0 then
        -- The rim. The near side catches the light from below.
        local near=py>=2 and field[(py-2)*W2+px]>0
        put(crack,px,py,near and mix(0x9c78d8,0xd0b0ff,hash(floor(px/3),py,927)) or mix(0x5a4a72,0x8a72a8,hash(floor(px/3),floor(py/2),927)),255)
      else
        -- The viewer sees the far wall of the hole below the far rim. Its layers get brighter towards the light in the deep.
        local up=1
        while up<=WALL and py-up>=0 and field[(py-up)*W2+px]>0 do up=up+1 end
        if up<=WALL then
          local k=up/WALL
          local c=mix(mix(0x3c2c54,0x2a1c40,hash(floor(px/4),floor(py/3),933)),0x6a34c0,k*k)
          put(crack,px,py,(up+floor(hash(floor(px/9),1,935)*3))%5==0 and mix(c,0x1a1028,.5) or c,255)
        else
          local v=soft(px/9,py/6,937)*.6+soft(px/4,py/3,939)*.4+min(1,best/.3)*.55
          local c=v<.62 and mix(0x3a1090,0x7034e4,v/.62) or v<.95 and mix(0x7034e4,0xb888ff,(v-.62)/.33) or mix(0xb888ff,0xf4e8ff,min(1,(v-.95)/.3))
          put(crack,px,py,c,255)
          -- The second picture lies over the first one and comes and goes.
          put(light,px,py,v>.8 and 0xfff4ff or 0xd0a4ff,floor(min(1,v*.8)*200))
        end
      end
    end
  end end
  -- Splinters of gloamglass stand around the mouth.
  crack.k=2 S.face(crack,kit.ISO)
  for i=0,8 do
    local a=i*2*pi/9+hash(i,3,931)*.5
    local d=9+hash(i,4,931)*13
    local x,y,l=cos(a)*d,sin(a)*d,5+hash(i,5,931)*7
    limb(crack,x,y,0,x*1.16,y*1.16,l,1.7,.15,i%2==0 and 0x54309a or 0x3a2068) limb(crack,x+.6,y+.6,1,x*1.16+.4,y*1.16+.4,l-.6,.5,.1,glow,true)
  end
  keep('gloam_crack',crack) keep('gloam_glow',light)
end

-- The world -------------------------------------------------------------------------
-- Five side rooms in old caves, the hall of Grimbrand, the walkers of the night and the packs of the hounds.
function T.world(kit)
  local places,at,put,free,rnd,floor,max=kit.places,kit.at,kit.put,kit.free,kit.rnd,math.floor,math.max
  local W,LAND=kit.D.W,kit.D.LAND
  -- Dig a room and return it with a function that finds its tiles: a runs from the middle to the door, and b runs to the side.
  -- Things stay out of the middle, so each room keeps an open floor for the fight.
  local function room(o)
    local r=kit.room(o)
    local dx,dy=r.door[1]-r.x,r.door[2]-r.y
    local sx,sy=0,0
    if math.abs(dx)>r.rx then sx=dx>0 and 1 or -1 else sy=dy>0 and 1 or -1 end
    local function tile(a,b) return r.x+sx*a-sy*b,r.y+sy*a+sx*b end
    -- Put a thing on the first free tile between the wished place and the middle.
    local function set(a,b,name)
      for k=0,2 do
        local x,y=tile(a-(a>0 and k or a<0 and -k or 0),b-(b>0 and k or b<0 and -k or 0))
        if free(x,y) and kit.things[at(x,y)]==0 then put(x,y,name) return x,y end
      end
    end
    local function chest(a,b,tier)
      for k=0,2 do
        local x,y=tile(a+k,b)
        if free(x,y) and kit.things[at(x,y)]==0 then kit.chest(x,y,tier) return x,y end
      end
    end
    return r,set,chest
  end

  -- The hounds of the Ember Stair sleep on hay, and Gloamlings feed them.
  local r,set,chest=room{cave='The Ember Stair',rx=5,ry=5,name='The Ember Stair, the kennels'}
  for _,q in ipairs{{-4,-2,'hay'},{-2,-4,'hay'},{-2,4,'hay'},{-3,2,'bones'},{0,-4,'bones'},{1,4,'bones'},{3,-3,'brazier'},{3,3,'brazier'},{-3,-3,'crate'}} do set(q[1],q[2],q[3]) end
  chest(-4,1,4)
  kit.spawn('cinder_hound',r.x,r.y,4,{t=600,r=4}) kit.spawn('gloamling',r.x,r.y,3,{t=600,r=5})
  -- The new lord of the stair. He takes the place of Ember Fang after its fall.
  for _,d in ipairs(places.dungeons) do if d.name=='The Ember Stair' then local v=d.levels[#d.levels] kit.spawn('grimbrand',v.bx,v.by,1,{lord=true,t=1800,r=1,on='ember_fallen'}) end end

  -- A room below Thornkeep without one light. Its braziers are cold, and the hero can light them.
  r,set,chest=room{cave='Thornkeep',rx=6,ry=6,long=12,name='Thornkeep, the lightless room'}
  for _,q in ipairs{{4,4,'brazier_out'},{4,-4,'brazier_out'},{-4,4,'brazier_out'},{-4,-4,'brazier_out'},{-5,2,'sarcophagus'},{-5,-2,'sarcophagus'},{-3,5,'candles_out'},{0,5,'candles_out'},{0,-5,'bones'},{2,-5,'rubble'}} do set(q[1],q[2],q[3]) end
  chest(-5,0,5)
  kit.spawn('gloam_daemon',r.x,r.y,2,{t=900,r=5}) kit.spawn('gloam_seer',r.x,r.y,1,{t=900,r=2}) kit.spawn('gloamling',r.x,r.y,2,{t=900,r=5})

  -- The nest of the Balewing. It needs room for its wings, and only the second level of Dragon's Cradle has that much rock. Its own fire lights the
  -- cold braziers. A small room beside the hall of the dragon belongs to its hounds.
  r,set,chest=room{cave="Dragon's Cradle",level=2,rx=6,ry=6,long=12,name="Dragon's Cradle, the bale nest"}
  for _,q in ipairs{{4,4,'brazier_out'},{4,-4,'brazier_out'},{-4,4,'brazier_out'},{-4,-4,'brazier_out'},{-5,2,'ember_rock'},{-5,-2,'ember_rock'},{0,5,'ember_rock'},{0,-5,'ember_rock'},{-2,5,'bones'},{2,-5,'bones'},{-3,0,'bones'},{2,4,'bones'}} do set(q[1],q[2],q[3]) end
  chest(-5,1,5) chest(-5,-1,5)
  -- The two deep ores belong to the armoury. Without that pack, the world has no such rocks.
  local function ore(a,b,name) if kit.D.things[name] then set(a,b,name) end end
  ore(3,5,'nightiron_rock') ore(-3,-5,'nightiron_rock')
  kit.spawn('balewing',r.x,r.y,1,{lord=true,t=1800,r=1})
  r,set,chest=room{cave="Dragon's Cradle",rx=4,ry=4,long=12,name="Dragon's Cradle, the ash cellar"}
  for _,q in ipairs{{2,3,'brazier'},{-3,2,'bones'},{-2,-3,'bones'},{2,-3,'hay'},{-3,-2,'rubble'}} do set(q[1],q[2],q[3]) end
  chest(-3,0,5)
  kit.spawn('cinder_hound',r.x,r.y,4,{t=900,r=3})

  -- A cold hearth in the Rime Vault. A flame in it helps, because the fiend melts.
  r,set,chest=room{cave='Rime Vault',rx=5,ry=5,name='Rime Vault, the cold hearth'}
  for _,q in ipairs{{-2,0,'brazier_out'},{-4,2,'icespike'},{-4,-2,'icespike'},{2,4,'icespike'},{3,-3,'frost_rock'},{-1,-4,'frost_rock'},{-3,3,'bones'},{1,-4,'bones'},{-1,4,'icespike'}} do set(q[1],q[2],q[3]) end
  ore(2,-3,'skysilver_rock')
  chest(-4,0,4)
  kit.spawn('rime_fiend',r.x,r.y,1,{t=900,r=2})

  -- Find places on the land of a region, far from towns, doors and arches, and at least so many tiles from each other.
  local function scatter(region,count,least,fn)
    local list,found={},0
    for y=5,LAND-6 do for x=5,W-6 do local i=at(x,y) if kit.rid[i]==region and kit.build[i]==0 and kit.floors[i]==0 then list[#list+1]=i end end end
    local taken={}
    local function far(l,x,y,r,u,v) for _,q in ipairs(l) do local a,b=q[u],q[v] if a and (a-x)^2+(b-y)^2<r*r then return false end end return true end
    for _=1,6000 do
      if found>=count then break end
      local i=list[rnd(#list)]
      local x,y=i%W,floor(i/W)
      local ok=far(taken,x,y,least,1,2) and far(places.towns,x,y,36,'x','y') and far(places.arches,x,y,14,'x','y') and far(places.dungeons,x,y,12,'ex','ey') and far(places.spawns,x,y,5,'x','y') and far(places.people,x,y,12,'x','y')
      for b=-2,2 do for a=-2,2 do if ok and not free(x+a,y+b) then ok=false end end end
      if ok then found=found+1 taken[found]={x,y} fn(x,y,found) end
    end
    -- Other packs can take a part of the room.
    assert(found>=count-4,('Only %d of %d places in region %d.'):format(found,count,region))
  end
  -- Region 6 is The Blight and region 5 is the Ash Wall. The gloom walks only at night.
  scatter(6,16,15,function(x,y,k)
    local n=k%3
    if n==0 then kit.spawn('gloamling',x,y,4,{t=300,r=4,on='night'})
    elseif n==1 then kit.spawn('gloam_daemon',x,y,1,{t=420,r=3,on='night'})
    else kit.spawn('gloam_seer',x,y,1,{t=420,r=2,on='night'}) kit.spawn('gloamling',x+1,y,2,{t=420,r=4,on='night'}) end
  end)
  scatter(5,10,17,function(x,y,k)
    if k%2==0 then kit.spawn('gloamling',x,y,4,{t=300,r=4,on='night'}) else kit.spawn('gloam_daemon',x,y,1,{t=420,r=3,on='night'}) end
  end)
  scatter(5,9,20,function(x,y,k) kit.spawn('cinder_hound',x,y,3+k%3,{t=260,r=4}) end)
end

-- The limits ------------------------------------------------------------------------
function T.limits(kit)
  local cast,G=require 'cast',kit.G
  -- An older figure stands in while the pack daemons is absent. The new figures have the normal limits.
  for name,like in pairs(require('more.gloam').stands) do if cast[name].o==cast[like].o then kit.limits[name]=180 end end
  -- What the last wave of a tide shows at once: a Balewing with its heat, two arcs of fire on the ground, the steam of a blow of frost,
  -- a hero who burns, the crack and the eyes in the dark.
  local list
  kit.dense[#kit.dense+1]=function(scene,x,y)
    if not list then
      kit.strong() kit.clean()
      local h=kit.hero()
      h.x,h.y=372.5,360.5 G.clock=0
      local B,made=require 'bale',{}
      G.openTide(false,h.x+3,h.y)
      local q=G.tide
      q.s,q.t,q.wave='fight',3,3
      local m=G.spawn('balewing',h.x-1.5,h.y-1,{target=h}) m.phase,m.hot,m.coolT,m.steam=3,1,2,true
      for i=1,2 do G.spawn('gloamling',h.x+i,h.y-2,{shown=.3}) end
      for i=0,9 do local s=B.scorch(m,h.x+math.cos(i)*2,h.y+math.sin(i)*2,.85,3) if s then s.t,s.strength=-1,1 end end
      h.burnT=2
      local draw={push=function(e) made[#made+1]=e end,temp=function() return {} end,lamp=function() end,visible=function() return true end}
      for _,name in ipairs{'light','shades','bale','tide'} do require(name).scene({},draw) end
      list={}
      for i,e in ipairs(made) do list[i]={sprite=e.sprite,scale=e.scale,dx=e.x-h.x,dy=e.y-h.y} scene.list[#scene.list+1]=list[i] end
      scene.count=#scene.list
      print(('the last wave of a tide adds %d quads'):format(#list))
      kit.clean() G.tide=nil G.veil=nil
    end
    -- A Balewing comes out of a crack only in a region of danger 4 or more. In a cave it is a lord.
    local far=y<kit.D.LAND and G.danger(x,y)<4 and 1e4 or 0
    for _,e in ipairs(list) do e.x,e.y=x+e.dx-far,y+e.dy e.z=far==0 and kit.World.z(e.x,e.y) or 0 e.depth=e.x+e.y end
  end
end

-- The rules ---------------------------------------------------------------------------
function T.test(kit)
  local G,M,X,D,P,World,check,run,new,strong,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.new,kit.strong,kit.clean
  local Marks,Sky=require 'marks',require 'sky'
  local L,S,B,Tide=require 'light',require 'shades',require 'bale',require 'tide'
  local abs,max,min,floor,sqrt,cos,sin,pi=math.abs,math.max,math.min,math.floor,math.sqrt,math.cos,math.sin,math.pi
  local W,LAND=D.W,D.LAND
  local FX,FY=372.5,360.5                        -- Open ground on Gull Shore.
  local h=G.hero
  -- An empty field at an hour, under a clear sky. The hero is healthy and holds no light.
  local function field(hour,x,y)
    h=G.hero
    clean()
    G.tide,G.veil,G.flash,G.traces,G.sparks=nil,nil,0,{},{}
    h.x,h.y=x or FX,y or FY h.z=World.z(h.x,h.y)
    h.gloom,h.burnT,h.lamp,h.slow,h.roll,h.rollX,h.boat,h.mount,h.casting,h.shade,h.swingT,h.pullT,h.root,h.stun=nil,nil,0,0,0,nil,nil,nil,nil,nil,nil,nil,0,0
    h.hp=h.max
    G.clock=floor(G.clock/1440)*1440+(hour or 0)*60
    Sky.load(G.weather,{kind='clear',t=1e6,land=G.weather.land})
    return h
  end
  local function foe(id,dx,dy,o)
    local m=G.spawn(id,h.x+dx,h.y+dy,{target=h,alert=1e9})
    m.x,m.y=h.x+dx,h.y+dy m.z=World.z(m.x,m.y)
    for k,v in pairs(o or {}) do m[k]=v end
    return m
  end
  -- A creature that only stands there.
  local function still(id,dx,dy,o) local m=foe(id,dx,dy,o) m.max,m.hp,m.cool,m.ability,m.slipT,m.flyT,m.drinkT=1e6,1e6,1e9,1e9,1e9,1e9,1e9 m.def=setmetatable({speed=0},{__index=m.def}) return m end
  local function bag(id) h=G.hero for _,it in ipairs(h.pack) do if it.id==id then return it end end end
  local function empty() h=G.hero h.gear.shield=nil for i=#h.pack,1,-1 do if h.pack[i].id=='torch' then table.remove(h.pack,i) end end G.recalc() end
  local function torch() empty() M.equip(G.item('torch',1)) return h.gear.shield end
  local function hold(id) h=G.hero h.gear.weapon=G.item(id,1) G.recalc() end

  -- Light ---------------------------------------------------------------------
  new() strong() hold 'longsword'
  field(12) empty()
  check('noon is strong light',G.lightAt(FX,FY)>=G.STRONG)
  field(0)
  check('a field at midnight is dark',G.lightAt(FX+1,FY)<.2,G.lightAt(FX+1,FY))
  check('the small glow of the hero is no light',G.lightAt(h.x,h.y)<.2)
  h.nightT=100 check('a night potion gives no light',G.lightAt(h.x,h.y)<.2) h.nightT=nil
  torch()
  check('a torch lights the ground',G.lightAt(h.x+1.5,h.y+1.5)>=G.LIT and G.lightAt(h.x+.8,h.y)>=G.STRONG)
  check('the light of a torch has an end',G.lightAt(h.x+7,h.y+7)<.2 and G.lightAt(h.x+7,h.y-7)<.2)
  h.gear.shield.out=true check('a cold torch gives no light',G.lightAt(h.x+1,h.y)<.2)
  empty() h.lamp=10 check('the Lantern spell gives light',G.lightAt(h.x+1.5,h.y+1.5)>=G.LIT) h.lamp=0
  hold 'balebrand' check('Balebrand gives light',G.lightAt(h.x+h.fx,h.y+h.fy)>=G.LIT and G.flame()) hold 'longsword'
  check('a plain sword gives no light',G.lightAt(h.x+h.fx,h.y+h.fy)<.2 and not G.flame())
  -- A lamp, and a lamp that is out.
  local lx,ly=floor(FX)+4,floor(FY)
  World.set(lx,ly,'lamp')
  check('a lamp lights the ground beside it',G.lightAt(lx+1.5,ly+1.5)>=G.LIT and G.lightAt(lx-.5,ly+.5)>=G.LIT,G.lightAt(lx+1.5,ly+1.5))
  check('the light of a lamp has an end',G.lightAt(lx+6,ly+6)<.3)
  check('a lamp goes out',G.snuff(lx+.5,ly+.5,2,240)==1 and World.name(ly*W+lx)=='lamp_out' and G.lightAt(lx+1.5,ly+1.5)<.2)
  check('a cold lamp cannot go out',G.snuff(lx+.5,ly+.5,2,240)==0)
  local told
  G.on('kindle',function(x,y) told={x,y} end)
  check('a cold lamp burns again',G.kindle(lx,ly) and World.name(ly*W+lx)=='lamp' and told[1]==lx and told[2]==ly)
  check('a lamp that burns cannot burn twice',not G.kindle(lx,ly))
  G.snuff(lx+.5,ly+.5,2,3) G.hero.x=FX-20 run(5) h.x=FX
  check('a lamp lights itself after a time',World.name(ly*W+lx)=='lamp',World.name(ly*W+lx))
  World.set(lx,ly,nil)
  -- In a cave the hour does not count.
  local v=P.dungeons[7].levels[3]
  field(12,v.ux+1.5,v.uy+1.5)
  local n,dark=0,0
  for y=v.uy-20,v.uy+20 do for x=v.ux-20,v.ux+20 do if World.together(x+.5,y+.5,h.x,h.y) and World.free(x+.5,y+.5) then n=n+1 if G.lightAt(x+.5,y+.5)<.3 then dark=dark+1 end end end end
  check('a cave has dark places at noon',n>200 and dark>n*.4 and dark<n,dark..' of '..n)

  -- The torch -------------------------------------------------------------------
  field(0) empty()
  local sells for _,id in ipairs(X.shops.goods.sell) do if id=='torch' then sells=true end end
  h.honour=0 check('the general store sells torches for 8 gold',sells and M.price(G.item('torch'))==8,M.price(G.item('torch')))
  h.gear.shield=G.item('kite',1) G.recalc()
  G.give('torch',3)
  M.equip(bag 'torch')
  local it=h.gear.shield
  check('the hand takes one torch of three',it.id=='torch' and it.n==1 and G.count('torch')==2 and it.burn==L.BURN and not it.out)
  check('the shield goes into the pack',bag 'kite' and bag 'kite'.aside)
  run(20)
  check('the torch burns down',abs(it.burn-(L.BURN-20))<.2,it.burn)
  h.quick='torch' M.quick()
  check('the hero puts the torch away and takes the shield back',h.gear.shield.id=='kite' and bag 'torch' and G.count('torch')==3)
  M.quick()
  check('the torch that did burn comes first',h.gear.shield.id=='torch' and abs(h.gear.shield.burn-(L.BURN-20))<.3)
  h.gear.shield.burn=.5 run(1)
  check('the next torch burns at once',h.gear.shield.id=='torch' and h.gear.shield.burn>L.BURN-2 and G.count('torch')==1)
  h.gear.shield.burn=.5 run(1) h.gear.shield.burn=.5 run(1)
  check('after the last torch the shield comes back',h.gear.shield and h.gear.shield.id=='kite' and G.count('torch')==0,h.gear.shield and h.gear.shield.id)
  h.gear.shield=nil hold 'greatsword'
  G.give('torch',1) M.equip(bag 'torch')
  check('a torch needs a hand',h.gear.weapon==nil and bag 'greatsword')
  M.quick()
  check('the great sword comes back',h.gear.weapon and h.gear.weapon.id=='greatsword' and not h.gear.shield)
  -- The menu takes a torch off in the same way.
  M.equip(bag 'torch') M.unequip 'shield'
  check('the menu gives the great sword back too',h.gear.weapon and h.gear.weapon.id=='greatsword' and G.count('torch')==1 and not bag 'torch'.burn)
  hold 'longsword' empty()
  -- A full pack loses nothing.
  h.pack={} h.gear.shield=G.item('kite',1)
  for i=1,G.SLOTS-1 do h.pack[i]=G.item('dagger',1) end
  G.add(G.item('torch',2)) check('a full pack',#h.pack==G.SLOTS)
  M.quick() run(3) M.quick()
  check('a full pack keeps each torch and the shield',h.gear.shield.id=='kite' and G.count('torch')==2 and G.count('dagger')==G.SLOTS-1,G.count('torch'))
  h.pack={} empty()
  -- A name that no file declares is nil in the game, and the picture scripts can hide that. This list holds each global name of the job.
  do
    local util,known=require 'jit.util',{} for w in ('ipairs pairs require math table string tonumber tostring setmetatable package type assert pcall next'):gmatch '%S+' do known[w]=true end
    local gget=0 while not require('jit.bc').line(function() return ipairs end,gget+1):find 'GGET' do gget=gget+1 end
    local code=util.funcbc(function() return ipairs end,gget+1)%256
    local function names(f,file)
      local pc=0
      while true do
        local ins=util.funcbc(f,pc) if not ins then break end
        if pc>0 and ins%256==code then local name=util.funck(f,-floor(ins/65536)-1) check('the name '..name..' in '..file,known[name]) end
        pc=pc+1
      end
      local n=-1
      while true do local k=util.funck(f,n) if k==nil then break end if type(k)=='proto' then names(k,file) end n=n-1 end
    end
    for _,file in ipairs{'light','bale','shades','tide','cries','more/gloam'} do names(assert(loadfile('games/thornkeep/'..file..'.lua')),file) end
  end
  -- The lines of an item compare it with the worn one. A torch has no armour, so each pair of things for one hand must have lines.
  do
    local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
    local old=love love=stub
    local U=require 'ui'
    local list={} for id,d in pairs(X.items) do if d.slot then list[#list+1]=id end end table.sort(list)
    local gear,pairs=h.gear,0
    for _,worn in ipairs(list) do for _,id in ipairs(list) do if X.items[id].slot==X.items[worn].slot then
      h.gear={[X.items[worn].slot]=G.item(worn,1)}
      local ok,lines=pcall(U.itemLines,G.item(id,1))
      check('the lines of '..id..' beside '..worn,ok and #lines>0,lines) pairs=pairs+1
    end end end
    check('the torch and the shields',pairs>200,pairs)
    h.gear=gear love=old
  end
  -- Each torch burns for 4 minutes, and rain does not change that.
  it=torch() local t=0 while h.gear.shield and t<300 do run(1) t=t+1 end
  check('a torch burns for 4 minutes',abs(t-240)<=1,t)
  -- Sparks light a torch that is out. A lamp gives its fire at once.
  it=torch() check('the torch goes out',G.douse() and it.out and not G.torch() and not G.douse())
  h.quick='torch' M.quick() run(2) check('sparks light the torch',not it.out and G.torch()==it)
  h.quick='bandage' empty()

  -- The hero lights cold things ---------------------------------------------------
  field(0) empty()
  World.set(lx,ly,'lamp_out')
  h.x,h.y=lx+.5,ly+1.6 h.fx,h.fy=0,-1
  run(.3)
  check('the hero sees the cold lamp',G.focus and G.focus.kind=='kindle',G.focus and G.focus.kind)
  local before=World.name(ly*W+lx)
  M.do_.kindle(G.focus) run(2)
  check('a lamp needs a flame',World.name(ly*W+lx)==before)
  torch() run(.3) M.do_.kindle(G.focus) run(2)
  check('a torch lights a lamp',World.name(ly*W+lx)=='lamp' and (h.flags.gloam_lit or 0)>0)
  World.set(lx,ly,nil) empty()
  World.set(lx,ly,'brazier_out') run(.3)
  M.do_.kindle(G.focus) run(3)
  check('the hero blows on the coals of a brazier',World.name(ly*W+lx)=='brazier')
  World.set(lx,ly,nil)
  -- Fire on the ground lights a brazier too.
  World.set(lx,ly,'brazier_out')
  G.mark('circle',lx+.5,ly+.5,{r=1.5,time=.6,dmg=0,source=h,kind='fire'}) run(1)
  check('a blow of fire lights a brazier',World.name(ly*W+lx)=='brazier') World.set(lx,ly,nil)

  -- A Gloam Daemon in the dark and in the light -----------------------------------
  new() strong() hold 'longsword'
  field(0) empty()
  local function blow(m) local hp=m.hp G.hurt(m,20,h,{pure=true}) return hp-m.hp end
  local m=still('gloam_daemon',3,0)
  run(1)
  local plain=blow(m)
  check('a hero without a light deals the normal damage in the dark',abs(plain-20)<1e-6,plain)
  check('a daemon in the dark is almost invisible',not m.inlight and m.alpha and m.alpha<60 or G.time<(m.seenT or 0))
  run(2) check('a blow shows it only for a moment',m.alpha and m.alpha<60,m.alpha)
  World.set(floor(m.x)+1,floor(m.y)+1,'lamp') run(1)
  check('a lamp shows the daemon',m.inlight and m.alpha==nil,m.alpha)
  local lit=blow(m)
  check('a Gloam Daemon beside a lamp takes 1.4 times the damage',abs(lit/plain-1.4)<1e-6,lit/plain)
  World.set(floor(m.x)+1,floor(m.y)+1,nil)
  run(2) check('it hides again in the dark',not m.inlight and m.alpha and m.alpha<90)
  -- The same with real blows of a sword, with equal random numbers.
  local function duel(light)
    field(0) empty()
    if light then torch() end
    local m=still('gloam_daemon',1.2,0) h.fx,h.fy=1,0
    run(1)
    m.max,m.hp=1e5,1e5
    local hp=m.hp
    math.randomseed(5)
    for _=1,160 do h.cool,h.swingT,h.stam=0,nil,h.maxStam G.attack() run(1.2) end
    return hp-m.hp
  end
  local a,b=duel(false),duel(true)
  check('blows hurt in the dark',a>60,a)
  check('blows hurt more in the light of a torch',b>a*1.1,b/a)
  -- Silver hurts each daemon more than plain iron.
  local iron,silver=X.metal.iron,X.metal.silver
  field(12)
  for _,id in ipairs{'balewing','grimbrand','gloam_daemon','gloamling','gloam_seer','rime_fiend','cinder_hound','daemon','imp'} do
    check(id..' is a daemon',X.creatures[id].daemon)
    local m=still(id,3,0) m.hot=0
    local hp=m.hp G.hurt(m,10,nil,{pure=true,holy=silver.holy,soft=true}) local x=hp-m.hp
    hp=m.hp G.hurt(m,10,nil,{pure=true,soft=true}) local y=hp-m.hp
    check('silver hurts '..id..' more',silver.holy and x>y*1.15,x/y)
    clean()
  end
  check('iron is not silver',not iron.holy)

  -- Steps through the dark ----------------------------------------------------------
  new() strong() hold 'longsword'
  local steps,bad=0,0
  for round=1,6 do
    field(0) empty()
    if round%2==0 then torch() end
    h.max,h.hp=1e6,1e6
    local m=foe('gloam_daemon',5,round-3) m.max,m.hp=1e6,1e6
    local was,fx,fy
    for _=1,30*30 do
      G.update(1/30,0,0)
      local q=m.slip
      if q and q.s=='out' and was~='out' then fx,fy=m.x,m.y if G.lightAt(m.x,m.y)>=G.LIT then bad=bad+1 end end
      if was=='gone' and q and q.s=='in' then
        steps=steps+1
        if G.lightAt(m.x,m.y)>=G.LIT or not World.free(m.x,m.y) or not World.together(m.x,m.y,fx,fy) then bad=bad+1 end
      end
      was=q and q.s
    end
  end
  check('a Gloam Daemon steps through the dark',steps>=9,steps)
  check('it steps only between dark places',bad==0,bad)
  field(12) m=foe('gloam_daemon',5,0) h.max,h.hp=1e6,1e6
  for _=1,30*20 do G.update(1/30,0,0) check('it cannot step by day',not m.slip) end
  -- It comes out behind the hero.
  local behind,all=0,0
  for k=0,15 do
    field(0) empty()
    local a=k*pi/8
    h.fx,h.fy=cos(a),sin(a)
    local m=still('gloam_daemon',4*cos(a),4*sin(a))
    local x,y=S.place(m,h,1.9,3.1,true)
    if x then all=all+1 if (x-h.x)*h.fx+(y-h.y)*h.fy<0 then behind=behind+1 end end
  end
  check('it comes out behind the hero',all>=14 and behind>=all-1,behind..' of '..all)

  -- Gloamlings --------------------------------------------------------------------------
  field(0) torch()
  m=foe('gloamling',.9,.3) m.max,m.hp=1e6,1e6
  local d0=G.dist(m,h) run(1.6)
  check('a Gloamling runs from a strong light',G.dist(m,h)>d0+1.2,G.dist(m,h))
  field(0) empty()
  m=foe('gloamling',2.5,0) run(2.5)
  check('a Gloamling comes near in the dark',G.dist(m,h)<2.2,G.dist(m,h))
  -- A pack goes around a torch, and one after the other dares to leap.
  field(0) torch() h.max,h.hp=1e6,1e6
  for i=0,3 do local m=foe('gloamling',4*cos(i),4*sin(i)) m.max,m.hp=1e6,1e6 end
  local dares,both,most=0,{},0
  for _=1,30*30 do
    h.gear.shield.burn=200
    G.update(1/30,0,0)
    local n=0 for _,m in ipairs(G.mobs) do if m.deed then n=n+1 if not both[m.deed] then both[m.deed]=true dares=dares+1 end end end
    most=max(most,n)
  end
  check('a pack around a torch leaps from time to time',dares>=8 and dares<=20 and most<=2,dares..' '..most)
  -- By day it finds no dark place, so it turns around and fights.
  -- The way of its flight comes from chance, and a tree can stop it. One of four tries goes far.
  local leaps,away,deed
  for _=1,4 do
    field(12) h.max,h.hp=1e6,1e6
    m=foe('gloamling',2.5,0) m.max,m.hp=1e6,1e6
    leaps,away,deed=0,0,nil
    for _=1,30*40 do G.clock=12*60 G.update(1/30,0,0) away=max(away,G.dist(m,h)) if m.deed and m.deed~=deed then deed,leaps=m.deed,leaps+1 end end
    if away>5 and leaps>=3 then break end
  end
  check('a Gloamling runs from the sun, and then it fights',away>5 and leaps>=3,('%.1f tiles, %d leaps'):format(away,leaps))

  -- The Gloam Seer --------------------------------------------------------------------------
  field(0) it=torch()
  World.set(lx,ly,'lamp') World.set(lx+7,ly,'lamp')
  h.x,h.y=lx-2.5,ly+.5
  m=still('gloam_seer',-1.5,0)
  local far=G.dist({x=lx+7.5,y=ly+.5},m)
  check('the far lamp is more than 5 tiles away',far>5.5)
  local own={255,200,100,120}
  local row for _,r in ipairs(m.def.deeds) do if r.id=='snuff' then row=r end end
  G.startDeed(m,row,h,G.dist(m,h)) run(row.time+.2)
  check('the seer puts out the torch',it.out and not G.torch())
  check('the seer puts out the lamp near it',World.name(ly*W+lx)=='lamp_out',World.name(ly*W+lx))
  check('the lamp far away burns on',World.name(ly*W+lx+7)=='lamp')
  check('the light of the hero has half its size',G.glow(h,own)[4]==60 and h.gloom>5.5 and h.gloom<=6,h.gloom)
  h.quick='torch' M.quick() run(2) check('no spark lives in the gloom',it.out) h.quick='bandage'
  run(3) check('the gloom lasts for 5 seconds',h.gloom>0) run(1) check('the gloom ends after 6 seconds',h.gloom<=0 and G.glow(h,own)==own,h.gloom)
  World.set(lx,ly,nil) World.set(lx+7,ly,nil)
  -- A roll at the right moment saves the torch.
  it=torch() m.deed=nil
  G.startDeed(m,row,h,G.dist(m,h)) run(row.time-.1) h.roll=.4 run(.2)
  check('a roll saves the torch',not it.out)
  h.roll=0
  -- It calls two Gloamlings.
  clean() m=still('gloam_seer',-3,0)
  local call for _,r in ipairs(m.def.deeds) do if r.call then call=r end end
  G.startDeed(m,call,h,3) run(call.time+.5)
  n=0 for _,q in ipairs(G.mobs) do if q.def.id=='gloamling' then n=n+1 end end
  check('the seer calls two Gloamlings',n==2,n)

  -- The Rime Fiend and the Cinder Hound ---------------------------------------------------------
  field(12) empty()
  m=still('rime_fiend',1.4,0) run(.5)
  check('the cold of a Rime Fiend slows the hero',(h.slow or 0)>0)
  h.slow=0 torch() run(.5) check('a flame keeps the cold away',(h.slow or 0)<=0,h.slow)
  empty() h.x=h.x-4 h.slow=0 run(.5) check('the cold ends after 2 tiles',(h.slow or 0)<=0)
  local function burnt(o) local q=still('rime_fiend',4,0) local hp=q.hp G.hurt(q,10,h,o) hp=hp-q.hp clean() return hp end
  local fire,cold,none=burnt{pure=true,fire=10},burnt{pure=true,cold=10},burnt{pure=true}
  check('fire hurts a Rime Fiend most',fire>none+10 and fire>cold*1.5,fire..' '..cold..' '..none)
  field(12)
  m=still('cinder_hound',1,0)
  G.ignite(h,3) local hp=h.hp run(3.2)
  check('a burning hero loses health for 3 seconds',h.burnT==nil and hp-h.hp>5 and hp-h.hp<14,hp-h.hp)
  -- A rider cannot roll, so the word does not ask for it.
  for _,rides in ipairs{false,true} do
    h.mount=rides and 1 or nil h.burnT=nil G.floats={} G.ignite(h,3)
    check('the word of the fire',(G.floats[1].s:find 'Roll' and true or false)==not rides,G.floats[1].s)
  end
  h.mount,h.burnT=nil,nil
  G.ignite(h,3) h.fx,h.fy=0,1 h.cool,h.rollT,h.stam=0,nil,h.maxStam
  if G.roll then G.roll() else h.roll,h.rollX,h.rollY=.4,0,1 end
  run(.2) check('a roll puts the fire out',h.burnT==nil,h.burnT)
  local pounce for _,r in ipairs(m.def.deeds) do if r.id=='pounce' then pounce=r end end
  check('the bite of a hound burns',pounce.hit.ignite and pounce.near<3 and pounce.far>=3)

  -- A hero who leaves the marks ---------------------------------------------------------------------
  -- He reacts after .25 seconds and walks. He leaves the mark that strikes first, and he does not wait in the next one longer than he must.
  local function live(seconds,done)
    local seen,hurt={},0
    h.max,h.hp=1e6,1e6
    local x,y=nil,nil
    for i=1,seconds*30 do
      local best
      for _,q in ipairs(G.zones) do
        if not q.mine and not q.out then
          seen[q]=(seen[q] or 0)+1/30
          if seen[q]>=.25 and Marks.edge(q,h.x,h.y)<.12 and (not best or q.t<best.t) then best=q end
        end
      end
      local ix,iy=0,0
      if best then
        if not x or best~=x.q or i%4==0 then
          -- The nearest place out of this mark and out of each mark that strikes in the same moment.
          x={q=best}
          for r=.2,7,.2 do for k=0,31 do
            local a,b=h.x+cos(k*pi/16)*r,h.y+sin(k*pi/16)*r
            local ok=World.way(h.x,h.y,a,b,.25)
            if ok then for _,q in ipairs(G.zones) do if not q.mine and not q.out and q.t<best.t+.35 and Marks.edge(q,a,b)<.16 then ok=false break end end end
            if ok then x.x,x.y=a,b break end
          end if x.x then break end end
        end
        if x.x then local dx,dy=x.x-h.x,x.y-h.y if dx*dx+dy*dy>.003 then ix,iy=(dx-dy)*16,(dx+dy)*8 end end
      end
      local hp=h.hp
      G.update(1/30,ix,iy)
      if h.hp<hp-.5 then hurt=hurt+hp-h.hp end
      h.hp,h.stam=1e6,h.maxStam
      if done and done() then return hurt,i/30 end
    end
    return hurt,seconds
  end

  -- The flight of the Balewing ------------------------------------------------------------------------
  new() strong() hold 'longsword'
  for k=0,5 do for phase=2,3 do
    field(12)
    local m=foe('balewing',3*cos(k),3*sin(k)) m.max,m.hp,m.phase=1e6,1e6,phase m.ability,m.cool=1e9,1e9
    B.takeOff(m)
    local high,marks=0,0
    local hurt,t=live(14,function() high=max(high,m.air or 0) m.ability,m.cool,m.coolT=1e9,1e9,9 for _,q in ipairs(G.zones) do if not q.seen then q.seen=true marks=marks+1 end end return not m.flight end)
    check('the Balewing flies',high>40 and t<14 and marks>=4,('%.0f high, %d marks, %.1f seconds'):format(high,marks,t))
    check('the hero can leave each mark of a flight',hurt==0,hurt)
    check('it lands on free ground',World.free(m.x,m.y) and World.clear(m.x,m.y,m.r) and not m.air)
  end end
  -- In a cave it never lands in a gap between two pillars, where its large body cannot leave.
  local gaps=0
  for _,q in ipairs{{7,3},{1,3},{8,3},{5,3}} do
    local v=P.dungeons[q[1]].levels[q[2]]
    local bx,by=floor(v.bx or v.ux),floor(v.by or v.uy)
    local x0,y0=G.place(bx+.5,by+.5,.7)
    if World.clear(x0,y0,.7) then
      m=still('balewing',0,0)
      for y=by-12,by+12 do for x=bx-12,bx+12 do
        local px,py=x+.5,y+.5
        if World.clear(px,py,m.r) and World.together(px,py,x0,y0) then
          local function ways(ax,ay) local n=0 for k=0,7 do if World.way(ax,ay,ax+cos(k*pi/4)*1.6,ay+sin(k*pi/4)*1.6,m.r) then n=n+1 end end return n end
          m.x,m.y=x0,y0
          if ways(px,py)==0 then
            gaps=gaps+1
            local tx,ty=B.landing(m,{x=px,y=py})
            check('it does not land in a gap',tx==x0 and ty==y0 or ways(tx,ty)>=3 and sqrt((tx-px)^2+(ty-py)^2)<3.4,x..' '..y)
          end
        end
      end end
    end
  end
  check('the caves have gaps for this check',gaps>0,gaps)
  -- Frost brings it down. Small arrows need more time.
  field(12) m=foe('balewing',3,0) m.ability=1e9 B.takeOff(m) run(2.5)
  check('it is in the air',m.flight and m.air>40)
  G.hurt(m,1,h,{cold=1,magic=true}) check('a little frost is not enough',m.flight.s~='fall')
  G.hurt(m,10,h,{cold=8,magic=true}) check('frost brings it down',m.flight.s=='fall')
  run(1) check('it lies on the ground for a moment',not m.flight and not m.air and m.stun>1,m.stun)
  field(12) m=foe('balewing',3,0) m.ability=1e9 B.takeOff(m) run(2.5)
  G.hurt(m,m.max*.06,h,{pure=true}) check('one blow is not enough',m.flight.s~='fall') G.hurt(m,m.max*.06,h,{pure=true}) check('many arrows bring it down',m.flight.s=='fall')
  -- In a flight the daemon stays on the far side of the hero, so the player sees it below the bar of the lord.
  do
    field(12) m=foe('balewing',2,2) m.ability=1e9 m.cool=1e9 h.max,h.hp=1e6,1e6 B.takeOff(m)
    local above,all=0,0
    for _=1,130 do
      run(.05) if not m.flight then break end
      if m.flight.s=='round' then all=all+1 if m.x+m.y<h.x+h.y then above=above+1 end end
    end
    check('the round flight is behind the hero',all>20 and above>all*.6,above..' of '..all)
    -- A tall body in front of the hero gets thin.
    local R=require 'render'
    local tall,small={x=h.x+1.2,y=h.y+1.2,z=h.z,look={tall=90,wide=60}},{x=h.x+.4,y=h.y+.4,z=h.z,look={tall=30,wide=12}}
    local list={tall,small}
    for _=1,30 do R.thin(h,list,1/60) end
    check('a tall body in front of the hero gets thin',tall.thin and tall.thin<.8 and tall.thin>.6 and not small.thin,tall.thin)
    tall.x,tall.y=h.x-1.2,h.y-1.2
    for _=1,30 do R.thin(h,list,1/60) end
    check('a tall body behind the hero is full',not tall.thin)
  end
  -- Heat.
  field(12) empty()
  m=still('balewing',1.2,0) h.max,h.hp=1e6,1e6
  run(.8) hp=h.hp check('the heat needs a second to grow',hp==1e6,hp)
  run(2.2) check('the heat hurts beside the Balewing',h.hp<hp-8 and h.hp>hp-30,hp-h.hp)
  h.x=h.x-1.2 run(.6) hp=h.hp run(2) check('the heat ends after 1.55 tiles',hp-h.hp<=0,hp-h.hp)
  h.x=h.x+1.2 G.hurt(m,5,h,{cold=6,magic=true}) hp=h.hp run(2.5) check('frost cools it',h.hp>=hp and m.coolT,hp-h.hp)
  h.gear.charm=G.item('bale_charm',1) G.recalc() run(3) hp=h.hp run(2) check('the Horn Charm keeps the heat away',h.hp>=hp) h.gear.charm=nil G.recalc()
  local function chilled(o) local q=still('balewing',4,0) local hp=q.hp G.hurt(q,10,h,o) hp=hp-q.hp clean() return hp end
  fire,cold,none=chilled{pure=true,fire=10},chilled{pure=true,cold=10},chilled{pure=true}
  check('frost hurts a Balewing most',cold>fire*1.5 and cold>none+10,cold..' '..fire..' '..none)

  -- The parts of the fight.
  field(12)
  m=foe('balewing',4,0) h.max,h.hp=1e6,1e6
  local speed,time=m.def.speed,m.def.time
  local flew,last,late,scorched
  local function part(k,seconds) m.hp=m.max*k-1 for _=1,seconds*30 do G.update(1/30,0,0) h.hp=1e6 if m.flight then flew=true end if m.last then last=true end for _,q in ipairs(G.zones) do if q.scorch then scorched=true end end end end
  run(4) check('it fights on the ground first',not m.flight and (m.phase or 1)==1)
  part(.75,9) check('the second part has a flight',m.phase==2 and flew)
  check('no fire stays before the third part',not scorched)
  part(.5,14) check('the third part is faster and leaves fire',m.phase==3 and m.def.speed>speed*1.15 and m.def.time<time*.85 and scorched)
  part(.25,8) check('the last part starts with the last fire',m.phase==4 and last)
  -- The last fire: from each distance, the hero finds the way through the three waves.
  for _,l in ipairs{.9,1.6,2.4,3.2,4.4,5.6,7} do for k=0,3 do
    field(12)
    local a=k*pi/2+.3
    m=foe('balewing',l*cos(a),l*sin(a)) m.max,m.hp=1e6,1e6 m.coolT=99
    B.lastFire(m)
    local hurt,t=live(8,function() m.coolT=99 return not m.last end)
    check(('the hero can leave the waves from %.1f tiles'):format(l),hurt==0 and t<6,hurt)
  end end
  -- Burning ground: the hero can always walk out of it, and it goes out.
  field(12)
  m=still('balewing',2.2,0) m.phase=3 kit.fury=nil
  G.traces={} m.fx,m.fy=-1,0
  B.fury(m) B.rift(m)
  n=#G.zones check('fire stays on the ground',n>=9,n)
  local hurt=live(6,function() m.coolT=9 end) check('the hero can leave the burning ground',hurt==0 and #G.zones==0,hurt)
  h.max,h.hp=1e6,1e6 m.fx,m.fy=-1,0 h.x=FX
  local q=B.scorch(m,h.x,h.y,.9,3) run(.5) check('the ground waits before it burns',h.hp==1e6) run(2) check('the burning ground hurts',h.hp<1e6-5 and h.hp>1e6-80,1e6-h.hp)

  -- The chain ---------------------------------------------------------------------------------------------
  -- It never pulls the hero into a wall, water or lava, and never through a wall. The test starts beside walls, pools and shores.
  local chain for _,r in ipairs(X.creatures.balewing.deeds) do if r.id=='chain' then chain=r end end
  local pulls,moved,wet=0,0,0
  local places={{P.pier[1],P.pier[2]}}
  for _,c in ipairs{5,6,7,8} do for _,v in ipairs(P.dungeons[c].levels) do places[#places+1]={v.ux,v.uy} if v.bx then places[#places+1]={v.bx,v.by} end end end
  math.randomseed(3)
  for _,at in ipairs(places) do
    local tries,good=0,0
    while tries<400 and good<8 do
      tries=tries+1
      local hx,hy=at[1]+math.random()*36-18,at[2]+math.random()*36-18
      local a,l=math.random()*2*pi,3+math.random()*4
      local mx,my=hx+cos(a)*l,hy+sin(a)*l
      local close=false
      if World.free(hx,hy) and World.clear(mx,my,.7) and World.together(hx,hy,mx,my) and World.sight(mx,my,hx,hy) and World.together(hx,hy,at[1],at[2]) then
        for k=0,7 do if not World.free(hx+cos(k*pi/4)*1.6,hy+sin(k*pi/4)*1.6) then close=true end end
      end
      if close then
        good=good+1
        field(12,hx,hy) h.max,h.hp=1e6,1e6
        local m=foe('balewing',mx-hx,my-hy) m.x,m.y=mx,my m.coolT=99
        G.startDeed(m,chain,h,G.dist(m,h))
        local ox,oy,moves=h.x,h.y,0
        for i=1,(chain.time+1)*30 do
          m.coolT,m.poundT=99,nil
          G.update(1/30,0,0)
          if i<chain.time*30-2 then h.x,h.y=hx,hy end
          if not World.free(h.x,h.y) or World.wet and World.wet(h.x,h.y) then wet=wet+1 end
          moves=max(moves,sqrt((h.x-hx)^2+(h.y-hy)^2))
        end
        pulls=pulls+1
        if moves>1 then moved=moved+1 end
        check('the chain pulls no hero through a wall',World.together(h.x,h.y,hx,hy) and G.dist(m,h)<l+1.6,G.dist(m,h))
      end
    end
  end
  check('the chain pulls the hero',pulls>=60 and moved>pulls*.5,moved..' of '..pulls)
  check('the chain moves the hero only over free ground',wet==0,wet)
  -- The pound follows, and the hero can leave it.
  field(12)
  m=foe('balewing',-4.5,0) m.ability=1e9
  G.startDeed(m,chain,h,4.5) for _=1,(chain.time+.1)*30 do G.update(1/30,0,0) m.coolT=9 end
  hurt=live(3.5,function() m.coolT,m.ability=9,1e9 if m.deed and m.deed.row.id=='pound' then told='pound' end end)
  check('a second blow follows the chain',told=='pound') check('the hero can run from the second blow',hurt==0,hurt)

  -- Grimbrand ---------------------------------------------------------------------------------------------------
  new() strong() hold 'longsword'
  local lair for _,s in ipairs(P.spawns) do if s.k=='grimbrand' then lair=s end end
  check('Grimbrand has a hall',lair and lair.lord and lair.on=='ember_fallen')
  h=G.hero
  check('he does not come before the fall of Ember Fang',not G.gates.ember_fallen())
  h.lords={ember_fang=true} run(2) check('he does not come before the hero has the seal',not h.flags.gloam_stair)
  h.seals[5]=true run(2)
  check('he does not come at once',h.flags.gloam_stair and not G.gates.ember_fallen())
  h.play=h.play+G.DAYTIME/2+5
  check('he comes after half a day of play',G.gates.ember_fallen())
  field(12) run(2.5) check('smoke over the stair tells it once',h.flags.gloam_told)
  local function visit() clean() for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end G.travel(lair.x+.5,lair.y+10.5,true) for _=1,3 do G.populate(true) end for _,m in ipairs(G.mobs) do if m.def.id=='grimbrand' then return m end end end
  m=visit()
  check('Grimbrand stands in his hall',m,#G.mobs)
  for _,q in ipairs(G.mobs) do check('Ember Fang does not come back',q.def.id~='ember_fang') end
  for i=#G.mobs,1,-1 do if G.mobs[i]~=m then G.drop(G.mobs[i]) table.remove(G.mobs,i) end end
  h.max,h.hp=1e6,1e6
  h.x,h.y=G.place(m.x+2,m.y+2) m.target,m.alert=h,1e9 m.coolT=1e9
  G.update(1/30,0,0)
  check('his hall has braziers',m.hall and #m.hall>=3 and #m.hall<=5,m.hall and #m.hall)
  local function cold() local n=0 for _,q in ipairs(m.hall) do for _,b in ipairs(q) do if World.name(b.y*W+b.x)=='brazier_out' then n=n+1 end end end return n end
  m.deed,m.wind,m.pose=nil,nil,nil B.drinkFire(m)
  for _=1,3.2*30 do G.update(1/30,0,0) h.hp=1e6 end
  check('he drinks each fire of the hall',m.orbs==#m.hall and cold()>=#m.hall,m.orbs)
  local function taken() m.weakT,m.flight=nil,nil local hp=m.hp G.hurt(m,10,h,{pure=true}) return hp-m.hp end
  local full,orbs=taken(),m.orbs
  check('each fire protects him',abs(full-10*(1-B.ORB*orbs))<1e-6,full)
  for i,q in ipairs(m.hall) do
    G.kindle(q[1].x,q[1].y)
    check('a brazier takes one fire back',m.orbs==orbs-i,m.orbs)
    if m.orbs>0 then check('he is weaker',abs(taken()-10*(1-B.ORB*m.orbs))<1e-6) end
  end
  check('without fires he kneels',m.weakT and m.weakT>3 and m.poseId~=nil)
  local hp1=m.hp G.hurt(m,10,h,{pure=true}) check('a weak daemon takes 1.4 times the damage',abs(hp1-m.hp-14)<1e-6,hp1-m.hp)
  for _=1,30 do G.update(1/30,0,0) h.hp=1e6 end
  check('the flame jumps to the whole group',cold()==0,cold())
  m.deed,m.wind,m.pose,m.weakT=nil,nil,nil,nil B.drinkFire(m) for _=1,3.2*30 do G.update(1/30,0,0) h.hp=1e6 end
  check('he drinks again',m.orbs>0)
  local gold=#G.bodies
  G.kill(m,h) for _=1,3*30 do G.update(1/30,0,0) end
  check('the fires go home at his death',cold()==0,cold())
  local loot={} for _,b in ipairs(G.bodies) do for _,q in ipairs(b.items or {}) do loot[q.id]=(loot[q.id] or 0)+q.n if q.id=='balebrand' then check('the marks of Balebrand',q.marks and q.marks.fire==8) end end end
  check('his first fall gives a horn and his sword',loot.bale_horn and loot.balebrand)
  check('he stays away',not visit())
  h.play=h.play+G.DAYTIME*2.9 check('he stays away for almost 3 days',not visit())
  h.play=h.play+G.DAYTIME*.2 check('he returns after 3 days of play',visit())
  -- An old realm with the seal finds him at once.
  new() h=G.hero h.seals[5]=true h.lords=nil h.flags.gloam_stair=nil M.unpack(M.parse(M.pack())) h=G.hero
  check('an old realm finds him at once',G.gates.ember_fallen()) check('he is alone in an old realm',h.lords.ember_fang)
  kit.clean() run(3) check('the smoke waits after a load',not h.flags.gloam_told) run(8) check('the smoke comes after a load',h.flags.gloam_told)

  -- The Gloam Tide --------------------------------------------------------------------------------------------------
  new() strong() hold 'longsword'
  local said
  G.on('tide',function(what,q) said=said or {} said[#said+1]=what end)
  -- Open ground of the Ash Wall and of Copper Pass.
  local function ground(region)
    math.randomseed(17)
    for _=1,40000 do
      local x,y=math.random(60,W-60)+.5,math.random(60,LAND-60)+.5
      local at=World.at(x,y)
      if World.region[at]==region and World.build[at]==0 and World.clear(x,y,1) then
        local near,all=0,0
        for k=0,15 do for l=2,12,2 do
          if World.clear(x+cos(k*pi/8)*l,y+sin(k*pi/8)*l,.4) then all=all+1 if l<6 then near=near+1 end end
        end end
        if near==32 and all>=80 then return x,y end
      end
    end
  end
  local gx,gy=ground(5) check('open ground at the Ash Wall',gx)
  local sx,sy=ground(2) check('open ground in Copper Pass',sx)
  local function tide(small,x,y) field(23,x,y) h.max,h.hp=1e6,1e6 said={} local q=G.openTide(small) check('a crack opens',q and G.tide==q and G.dist(q,h)>7 and G.dist(q,h)<12.5 and World.free(q.x,q.y)) return q end
  local function wave() local n={} for _,m in ipairs(G.mobs) do if m.tide and not m.dead then n[m.def.id]=(n[m.def.id] or 0)+1 end end return n end
  local function hours(seconds) for _=1,seconds*30 do G.update(1/30,0,0) h.hp=1e6 end end
  local function slay() for _,m in ipairs(G.mobs) do if m.tide and not m.dead then G.kill(m,h) end end end
  for round=1,4 do
    q=tide(false,gx,gy) if round%2==0 then q.lord='balewing' else q.lord=nil end
    check('no second crack',G.openTide(false)==nil)
    hours(Tide.OMEN+.3) local w=wave() check('the first wave',q.wave==1 and w.gloamling==4)
    slay() hours(Tide.PAUSE+.6) w=wave() check('the second wave',q.wave==2 and w.gloam_daemon>=1,w.gloam_daemon)
    slay() hours(Tide.PAUSE+.6) w=wave() check('the last wave has a lord',q.wave==3 and (round%2==0 and w.balewing==1 or w.gloam_seer==1))
    check('the sky is violet',G.veil and G.veil[4]>.3)
    local fame=h.fame
    -- The last creature falls into the crack.
    for _,m in ipairs(G.mobs) do if m.tide and m.wide>0 then m.x,m.y=q.x,q.y end end
    slay() hours(.3)
    check('the tide ends after 3 waves',G.tide==nil and said[#said]=='won' and h.fame>fame)
    local box for _,b in ipairs(G.bodies) do if b.name=='Chest of the gloom' then box=b end end
    check('a closed crack leaves a chest',box and #box.items>=4 and World.free(box.x,box.y) and G.dist(box,q)<6)
    for _,b in ipairs(G.bodies) do if (b.wide or 0)>0 then local dx,dy=box.x-b.x,box.y-b.y check('no large corpse hides the chest',dx+dy>=2.4 or abs(dx-dy)>=7,('%.1f %.1f'):format(dx,dy)) end end
    local shards for _,i in ipairs(box.items) do if i.id=='gloam_shard' then shards=true end end check('the chest has shards',shards)
    hours(4) check('the sky is clear again',G.veil==nil)
  end
  -- A small tide.
  q=tide(nil,sx,sy) check('a small tide in Copper Pass',q.small)
  for i=1,3 do hours(Tide.OMEN+.6) local w=wave() check('only Gloamlings come',(w.gloamling or 0)>=3 and not w.gloam_daemon and not w.balewing and not w.gloam_seer) slay() end
  hours(.3) check('the small tide ends',G.tide==nil and said[#said]=='won')
  -- At sunrise.
  q=tide(false,gx,gy) hours(Tide.OMEN+.3) check('a wave stands',next(wave())) G.clock=G.clock-G.clock%1440+1440+7*60 local bodies=#G.bodies hours(.3)
  check('the tide ends at sunrise',G.tide==nil and said[#said]=='dawn' and not next(wave()) and #G.bodies==bodies)
  -- Far away.
  q=tide(false,gx,gy) hours(Tide.OMEN+.3) h.x,h.y=G.place(q.x,q.y+44) hours(.3)
  check('the tide ends when the hero goes 40 tiles away',G.tide==nil and said[#said]=='left' and not next(wave()))
  -- The land forgets a creature that is far away. A wave that ends in this way is no victory.
  for _,all in ipairs{true,false} do
    q=tide(true,sx,sy) for _=1,2 do hours(Tide.OMEN+.6) slay() end hours(Tide.PAUSE+.6)
    for k,m in ipairs(q.pack) do if all or k>1 then G.kill(m,h) else m.x=m.x+60 end end
    G.populate() hours(.5) check('a creature that is lost is not dead',G.tide==nil and said[#said]==(all and 'won' or 'left'),said[#said])
  end
  -- By itself: at most one tide each night, only at night, and only in regions of danger 2 or more.
  local function nights(count,x,y)
    local n,bad,per=0,0,{}
    math.randomseed(23)
    for i=1,count do
      field(20,x,y) G.nightT=0 G.clock=i*1440+20*60 h.max,h.hp=1e6,1e6 h.flags.gloam_night=nil
      local open=0
      for _=1,360*4 do
        -- A quarter of a second in each step: one night lasts 6 minutes.
        said={}
        G.update(.05,0,0) G.time=G.time+.2 G.clock=G.clock+.3 h.hp=1e6 G.quiet=9
        for _,w in ipairs(said) do if w=='open' then open=open+1 if not G.night() then bad=bad+1 end end end
        if G.tide then for _,m in ipairs(G.mobs) do if m.tide then m.dead,m.gone=true,true end end end
      end
      if open>1 then bad=bad+1 end
      if open>0 then n=n+1 end
    end
    return n,bad
  end
  local n1,bad1=nights(12,gx,gy)
  check('tides come in many nights at the Ash Wall',n1>=3 and n1<=11,n1) check('at most one tide in each night',bad1==0,bad1)
  local n2=nights(4,FX,FY) check('no tide on Gull Shore',n2==0,n2)
  field(23,P.dungeons[7].levels[1].ux+1.5,P.dungeons[7].levels[1].uy+1.5) h.flags.gloam_night=nil hours(4) check('no tide under the ground',G.tide==nil)
  -- What walks at night burns away by day.
  field(23,gx,gy) m=G.spawn('gloam_daemon',gx+8,gy,{spawner={k='gloam_daemon',on='night',n=1,alive=1,t=600}}) hours(1) check('it walks at night',not m.dead) G.clock=G.clock-G.clock%1440+1440+9*60 hours(20) check('the sun burns it away',m.dead)
  local night,packs=0,0 for _,s in ipairs(P.spawns) do local c=X.creatures[s.k] if c.gloam and s.y<LAND then check('the gloom walks only at night',s.on=='night') night=night+1 end if s.k=='cinder_hound' and s.y<LAND then check('hounds come in packs',s.n>=3 and s.n<=5) packs=packs+1 end end
  check('the night has walkers',night>=15 and packs>=5,night..' '..packs)

  -- Things -------------------------------------------------------------------------------------------------------------
  for _,id in ipairs{'gloam_shard','bale_horn','rime_heart'} do
    check('a material '..id,X.items[id] and X.items[id].stack)
    for _,g in ipairs(X.groups.gem) do check('no gem',g~=id) end
    local uses,slots=0,{}
    for _,r in ipairs(X.recipes) do for _,q in ipairs(r.parts) do if q[1]==id then local d=X.items[r.id] if d.kind=='jewel' then uses=uses+1 slots[d.slot]=true check('a jewel with a fixed mark',d.fixed and next(d.fixed)) end end end end
    check('a ring and a charm of '..id,uses>=2 and slots.ring and slots.charm)
  end
  field(12)
  for _,id in ipairs{'gloam_ring','gloam_charm','bale_ring','bale_charm','rime_ring','rime_charm'} do
    local r for _,q in ipairs(X.recipes) do if q.id==id then r=q end end
    h.skills.smithing=200 for _,q in ipairs(r.parts) do G.give(q[1],q[2]) end
    M.make(r) run(3)
    local got=bag(id)
    check('the smith makes '..id,got) for k,v in pairs(X.items[id].fixed) do check('the mark of '..id,got.marks and got.marks[k]==v) end
    check('no other mark in the name',G.itemName(got)==X.items[id].name)
    h.pack={}
  end
  -- The older creatures have a deed with the wings.
  for id,act in pairs{daemon=true,imp=true,gargoyle=true,harpy=true} do local n=0 for _,r in ipairs(X.creatures[id].deeds) do if r.id=='gale' or r.id=='gust' or r.id=='plunge' or r.id=='dart' then n=n+1 end end check('a deed with wings for '..id,n>=1) end

  -- Saves -----------------------------------------------------------------------------------------------------------------
  new() field(12) h=G.hero
  it=torch() run(30) h.flags.gloam_night,h.flags.gloam_tides=5,2
  G.give('torch',2)
  M.unpack(M.parse(M.pack())) h=G.hero
  check('a save keeps the torch',h.gear.shield.id=='torch' and abs(h.gear.shield.burn-210)<1.5 and G.count('torch')==2,h.gear.shield.burn)
  check('a save keeps the nights',h.flags.gloam_night==5 and h.flags.gloam_tides==2)
  -- The hints and the numbers share one table. No hint has the name of a number, also when the hero has read all of them.
  do
    local names={}
    for _,file in ipairs{'light','bale','shades','tide'} do
      local f=assert(io.open('games/thornkeep/'..file..'.lua')) local text=f:read '*a' f:close()
      for id in text:gmatch "teach%('(%w+)'" do names[#names+1]=id end
    end
    check('the hints of the pack',#names>=11,#names)
    h.flags={}
    for _,id in ipairs(names) do S.teach(id,'A hint.') end
    for k,v in pairs(h.flags) do check('a hint has a name of its own',v==true and k:sub(1,11)=='gloam_hint_',k) end
    for _,page in ipairs(X.book) do if page.id=='daemons' then for _,r in ipairs(page.rows) do check('the page of a hero with all hints',r.have(h)==false,r.id) end end end
  end
  -- A damaged save has wrong flags.
  for _,wrong in ipairs{'x',true,0/0} do
    for _,k in ipairs{'lit','tides','night','stair','kill_gloamling'} do h.flags['gloam_'..k]=wrong end
    M.unpack(M.parse(M.pack())) h=G.hero
    for k,v in pairs(h.flags) do if k:sub(1,6)=='gloam_' and k:sub(1,11)~='gloam_hint_' and k~='gloam_told' then check('a flag is a number',type(v)=='number' and v==v,k) end end
    run(1.5)
  end
  h.x,h.y=FX,FY
  for _,wrong in ipairs{'x',-5,1e9,0/0,true} do
    h.gear.shield.burn=wrong
    local ok,s=pcall(function() return M.parse(M.pack()) end)
    if ok and s then M.unpack(s) h=G.hero end
    it=h.gear.shield
    check('a wrong torch burns',it and (it.burn==nil or type(it.burn)=='number' and it.burn>=1 and it.burn<=L.BURN),it and tostring(it.burn))
    run(1) if not h.gear.shield then torch() end
  end

  -- The story needs none of these creatures ------------------------------------------------------------------------------------
  local pack={} for id,c in pairs(X.creatures) do if ({balewing=1,grimbrand=1,gloam_daemon=1,gloamling=1,gloam_seer=1,rime_fiend=1,cinder_hound=1})[id] then pack[id]=true check('no lord of the story',not c.lord) end end
  for _,l in ipairs(X.lords) do check('an old lord',not pack[l.id]) end
  for i=1,6 do check('six seals',X.lords[i]) end
  field(12) for k=1,200 do G.clock=k*G.DAY G.jobs={} for t=1,8 do for _,q in ipairs(M.jobs(t)) do check('no job asks for a daemon of the deep',not pack[q.k or q.kindof or q.mob or 0]) end end if k>30 then break end end

  -- Words -----------------------------------------------------------------------------------------------------------------------
  local Pack=require 'more.gloam'
  check('rumours',#Pack.rumours>=8)
  for _,s in ipairs(Pack.rumours) do check('a short rumour',#s<=110,s) end
  for who,l in pairs(Pack.talk) do check('talk of '..who,#l>=2) for _,s in ipairs(l) do check('short talk',#s<=90,s) end end
end
return T

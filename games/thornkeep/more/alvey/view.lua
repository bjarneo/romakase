-- The pictures of Alvey that no tile can hold: the great linden, the houses, the rails of the bridges, the swans and the white boat.
-- The file also draws the lights of the night. more/alvey.lua loads it when the game has a renderer.
-- All tables stay for the whole game, so a frame makes no garbage.
return function(A,G,R)
  local D,P,World,Sky=require 'defs',require 'places',require 'world',require 'sky'
  local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
  local W=D.W
  local ids,S=R.sprites,R.S
  local sprite,rect,patch,lean,gust,smoke=R.sprite,R.rect,R.patch,R.lean,R.gust,R.smoke
  local place=P.alvey
  local V={}
  local WHITE=242                        -- The usual tint of a thing.
  local HALO=S[ids.alvey_glow].ox        -- The radius of the soft light in its picture.
  -- The state of this frame. night runs from 0 to 1 with the lamps, sun is the light of the day, and calm falls with the clouds.
  local now,dt,night,sun,calm,hour=0,0,0,1,1,12
  local camx,camy,hw,hh,hero,inside=0,0,0,0
  local function hash(a,b) local v=sin(a*127.1+b*311.7)*43758.5453 return v-floor(v) end
  -- True when a picture around the foot x,y,z is on the screen. w is half its width, and up and down are its heights.
  local function seen(x,y,z,w,up,down)
    local sx,sy=(x-y)*16-camx,(x+y)*8-z-camy
    return sx+w>-hw and sx-w<hw and sy+down>-hh and sy-up<hh
  end
  -- Move a picture out of the way when it hides the hero.
  local function fade(e,want) local a=e.alpha e.alpha=a+max(-dt*620,min(dt*620,want-a)) end
  -- The place of the hero from the foot of a picture, in pixels. y goes up.
  local function heroFrom(e) return (hero.x-hero.y-e.x+e.y)*16,(e.x+e.y-hero.x-hero.y)*8+(hero.z or 0)-e.z+14 end

  -- The great linden ---------------------------------------------------------------
  -- The lanterns hang from the parts of the crown: x, height and the number of the part.
  local hung={{-84,43,7},{-69,36,7},{-53,39,7},{-37,48,7},{-19,47,7},{84,42,8},{69,34,8},{54,38,8},{39,47,8},{21,48,8},{-99,50,3},{99,48,5},{1,58,6},{-49,76,6},{12,86,6},{50,78,5},{-15,103,4},{33,99,4},{-74,84,3},{74,86,2}}
  local tree={x=place.tree.x,y=place.tree.y,alpha=255,low=30}
  local crown={}
  local function base(e) return floor((e.x-e.y)*16)+R.gx,floor((e.x+e.y)*8-e.z)+R.gy end
  tree.paint=function(e) local x,y=base(e) sprite(ids.great_linden,x,y,WHITE,WHITE,WHITE,e.alpha) end
  -- The great linden blooms when a pack writes G.bloom, a number from 0 to 1. Each part of the crown has places for 5 bunches of flowers.
  local blooms={}
  for i,list in ipairs(A.tree.clumps) do
    local l={}
    for k=1,5 do
      local c=list[floor(hash(i*3,k)*#list)+1]
      local a,r=hash(i*5,k)*2*pi,sqrt(hash(i*7,k))*.8
      l[k]={c[1]+cos(a)*c[3]*r,c[2]+sin(a)*c[4]*r,hash(i*9,k)<.7 and 'root_bloom_2' or 'root_bloom_1'}
    end
    blooms[i]=l
  end
  local function paintCrown(e)
    local x,y=base(e)
    local g=gust(e.x+e.seed,e.y)
    local dx,dy=sin(now*.9+e.seed*2)*.45+g*.5,sin(now*.7+e.seed)*.35
    sprite(e.id,x+dx,y+dy,WHITE,WHITE,WHITE,e.alpha) lean(g*1.5)
    local l=G.bloom and blooms[e.part]
    if l then for k=1,floor(#l*G.bloom) do local q=l[k] sprite(ids[q[3]] or 0,x+dx+q[1],y+dy-q[2],255,255,255,e.alpha) end end
    for k=1,#e.lamps do
      local q=e.lamps[k]
      q.sx,q.sy,q.at=x+q[1]+dx+sin(now*1.3+q[1])*.6+g*.8,y-q[2]+dy,now
      sprite(ids.crown_lantern,q.sx,q.sy,255,250,240,e.alpha)
    end
  end
  for i,list in ipairs(A.tree.clumps) do
    local e={x=tree.x,y=tree.y,depth2=tree.x+tree.y+.5+i*.12,alpha=255,low=0,part=i,id=ids['great_crown_'..i],seed=i*1.7,list=list,lamps={},paint=paintCrown}
    for _,q in ipairs(hung) do if q[3]==i then q.e=e e.lamps[#e.lamps+1]=q end end
    crown[i]=e
  end
  -- Small lights between the leaves.
  local sparks={}
  for i=1,64 do
    local list=A.tree.clumps[i%8+1]
    local c=list[floor(hash(i,1)*#list)+1]
    local a,r=hash(i,2)*2*pi,sqrt(hash(i,3))*.86
    sparks[i]={c[1]+cos(a)*c[3]*r,c[2]+sin(a)*c[4]*r,hash(i,4)*6.28,.5+hash(i,5)*.9,e=crown[i%8+1]}
  end
  local stairs={{-30,-33},{-7,-10},{31,-4}}
  local function linden(draw)
    if not seen(tree.x,tree.y,tree.z,124,140,34) then return false end
    local hx,hy=999,999
    if hero and hero.x+hero.y<tree.x+tree.y then hx,hy=heroFrom(tree) end
    fade(tree,abs(hx)<32 and hy>-10 and hy<74 and 110 or 255)
    draw.push(tree)
    for i=1,8 do
      local e=crown[i]
      local over=false
      for k=1,#e.list do local c=e.list[k] if abs(hx-c[1])<c[3]+9 and abs(hy-c[2])<c[4]+17 then over=true end end
      fade(e,over and 96 or 255)
      draw.push(e)
    end
    if night>0 then
      -- The lanterns light the leaves from below.
      for i=1,3 do local q=tree.lights[i] draw.lamp(q.x,q.y,q.z,q.l) end
    end
    return true
  end

  -- The houses ---------------------------------------------------------------------
  local chimneys={inn={25,-91},smith={27,-96},home_a={12,-78}}
  local houses={}
  local function paintHouse(e)
    local x,y=base(e)
    sprite(e.id,x,y,WHITE,WHITE,WHITE,e.alpha)
    local c=e.chimney
    if c and e.alpha>200 then smoke(x+c[1],y+c[2],e.x*3+e.y,5,30,214,62) end
    -- The lanterns of the porch are pictures of the house, so only their light moves.
    e.at,e.sx,e.sy=now,x,y
  end
  local function village(draw)
    for i=1,#houses do
      local e=houses[i]
      if seen(e.x,e.y,e.z,e.wide,e.high,e.low) then
        if inside==e.b then
          e.alpha=max(0,e.alpha-dt*900)
          -- The room is as warm as its windows.
          if night>0 then draw.lamp(e.x,e.y,e.z+20,e.room) end
        else
          local want=255
          if hero and inside==0 and hero.x+hero.y<e.x+e.y then
            local hx,hy=heroFrom(e)
            if abs(hx)<e.wide*.8 and hy>0 and hy<e.high-6 then want=120 end
          end
          if e.alpha<100 then e.alpha=255 end
          fade(e,want)
        end
        if e.alpha>0 then draw.push(e) end
      end
    end
  end

  -- The bridges, the pool and the water of the lake ----------------------------------
  local rails={}
  local function paintRail(e) local x,y=base(e) sprite(e.id,x,y,WHITE,WHITE,WHITE,255) end
  local pool={x=place.pool.x,y=place.pool.y,depth2=place.pool.x+place.pool.y-.6,low=20}
  pool.paint=function(e) local x,y=base(e) sprite(ids.star_pool,x,y,WHITE,WHITE,WHITE,255) end
  -- The lake shows the crown upside down. One entry holds the tiles of one diagonal, so the lilies and the bridges stay above the picture.
  local mirror={}
  local corner=require 'ffi'.new('float[16]')
  local MIRROR=S[ids.great_mirror]
  local function paintMirror(e)
    local x0,y0=(tree.x-tree.y)*16+R.gx,(tree.x+tree.y)*8-tree.z+R.gy
    local list=e.list
    local shade=250-90*night
    for k=1,#list do
      local q=list[k]
      for c=0,3 do
        local px,py=q[c*2+1],q[c*2+2]
        corner[c*4],corner[c*4+1]=x0+px,y0+py
        corner[c*4+2]=max(1,min(MIRROR.w-1,MIRROR.ox+px+sin(now*1.7+py*.35)*2.4))
        corner[c*4+3]=max(1,min(MIRROR.h-1,MIRROR.oy-(py-8)+sin(now*1.3+px*.21+py*.4)*1.3))
      end
      patch(ids.great_mirror,corner,shade,shade,shade,84)
    end
  end
  local ripples={}                       -- The places on the lake that sparkle.
  -- In the evening the elves set small lanterns of leaves on the water. They drift around their places until the morning.
  local floats={}
  local function paintFloat(e)
    e.sx,e.sy,e.at=(e.x-e.y)*16+R.gx,(e.x+e.y)*8-e.z+R.gy+sin(now*1.5+e.seed)*.6,now
    sprite(ids.lake_lantern,e.sx,e.sy,255,250,240,255*min(1,night*2))
  end
  local swans={
    {cx=57.4,cy=57.6,rx=1.2,ry=1.3,w=.16,t=0},{cx=58.3,cy=49.4,rx=1.9,ry=1.5,w=-.13,t=2},{cx=50.4,cy=58.9,rx=1.5,ry=1.3,w=.14,t=4},{cx=49.8,cy=58.5,rx=1.5,ry=1.3,w=.14,t=3.1}}
  local function paintSwan(e)
    local x,y=(e.x-e.y)*16+R.gx,(e.x+e.y)*8-e.z+R.gy
    sprite(e.id,x,y+sin(now*1.6+e.t)*.5,WHITE,WHITE,WHITE,255,e.flip)
  end
  for _,e in ipairs(swans) do e.paint,e.low,e.x,e.y=paintSwan,6,e.cx,e.cy end
  local function lake(draw)
    local c=place.lake
    if not seen(c.x,c.y,tree.z,250,170,140) then return false end
    for i=1,#rails do local e=rails[i] if seen(e.x,e.y,e.z,18,30,16) then draw.push(e) end end
    if seen(pool.x,pool.y,pool.z,44,20,24) then draw.push(pool) if night>0 then draw.lamp(pool.x,pool.y,pool.z+6,pool.l) end end
    for i=1,#mirror do local e=mirror[i] if seen(e.x,e.y,e.z,e.wide,16,16) then draw.push(e) end end
    if night>0 then for i=1,#floats do
      local e=floats[i]
      e.x,e.y=e.u+sin(now*.17+e.seed)*.42+sin(now*.41+e.seed*3)*.14,e.v+cos(now*.13+e.seed*2)*.42
      if seen(e.x,e.y,e.z,8,12,6) then draw.push(e) end
    end end
    for i=1,#swans do
      local e=swans[i]
      -- A swan swims in a slow circle and rests now and then.
      local a=now*e.w+e.t+sin(now*.11+e.t)*1.2
      local x,y=e.cx+cos(a)*e.rx,e.cy+sin(a)*e.ry
      local vx,vy=-sin(a)*e.rx*e.w,cos(a)*e.ry*e.w
      e.x,e.y=x,y
      local right,down=vx-vy,vx+vy
      if abs(right)>.03 then e.flip=right<0 end
      e.id=down>0 and ids.swan_1 or ids.swan_2
      if seen(x,y,e.z,16,30,6) then draw.push(e) end
    end
    return true
  end

  -- The white boat -------------------------------------------------------------------
  -- trip is the state of a crossing, which the rules keep. The boat of a pier is away while the hero sails in it.
  local piers={{q=place.pier},{q=place.north}}
  local function paintBoat(e)
    local x,y=(e.x-e.y)*16+R.gx,(e.x+e.y)*8-e.z+R.gy+sin(now*1.3+e.x)*.8
    sprite(ids.whiteboat,x,y,WHITE,WHITE,WHITE,255)
    e.sx,e.sy,e.at=x+32,y-10,now
  end
  for _,e in ipairs(piers) do e.x,e.y,e.low,e.paint=e.q.bx+.5,e.q.by+.5,14,paintBoat end
  -- The near side of the hull covers the feet of the hero. The scene has no entry for a hero in a boat, so this one reads the rules.
  local near={low=12,paint=function(e) sprite(e.id,(e.x-e.y)*16+R.ox,(e.x+e.y)*8-e.z-sin(G.time*2)+R.oy,WHITE,WHITE,WHITE,255) end}
  -- The water breaks behind the stern.
  local wake={low=12,paint=function(e)
    local x,y=(e.x-e.y)*16+R.ox,(e.x+e.y)*8-e.z+R.oy
    for i=0,11 do
      local t=(now*.8+i*.083)%1
      local far=14+t*46
      for side=-1,1,2 do rect(x-e.dx*far*.9+side*(4+t*12)*abs(e.dy)*1.2,y-e.dy*far*.9+side*(2+t*6)*abs(e.dx),5-t*3,.5,206,232,250,150*(1-t)*e.power) end
    end
  end}
  local function boats(draw)
    local trip=V.trip
    -- A stranger does not see the boat of the isle behind the mist.
    for i=A.guest(G.hero) and 1 or 2,2 do
      local e=piers[i]
      -- The white boat makes room for a large ship that lies at the pier.
      if seen(e.x,e.y,e.z,40,70,14) and not (trip and (trip.from==e.q or trip.to==e.q)) and World.clear(e.x-1.4,e.y,.2,true) and World.clear(e.x+1.4,e.y,.2,true) then
        draw.push(e)
        if night>0 then draw.lamp(e.x+1.6,e.y,e.z+12,e.l) end
      end
    end
    if trip and G.hero.boat then
      local h=G.hero
      near.id=ids[h.hull..'_near']
      near.x,near.y,near.z,near.depth2=h.x,h.y,h.z,h.x+h.y+.03
      draw.push(near)
      wake.x,wake.y,wake.z,wake.depth2,wake.power=h.x,h.y,h.z,h.x+h.y-1.2,min(1,trip.speed/2)
      wake.dx,wake.dy=trip.dx-trip.dy,(trip.dx+trip.dy)*.5
      draw.push(wake)
      if night>0 then draw.lamp(h.x+trip.dx*2,h.y+trip.dy*2,h.z+12,piers[1].l) end
    end
  end

  -- The wall of mist -----------------------------------------------------------------
  -- A stranger sees no isle, only soft clouds that stand on the sea. One cloud covers 4 by 4 tiles.
  local bank={}
  local CLOUD=S[ids.alvey_cloud]
  local function paintBank(e)
    local x,y=base(e)
    local dx,dy=sin(now*.21+e.seed)*9,cos(now*.17+e.seed*2)*3
    local rx,ry=76+6*sin(now*.3+e.seed),50+3*sin(now*.23+e.seed*3)
    x,y=x+dx,y+dy-10
    corner[0],corner[1],corner[2],corner[3]=x-rx,y-ry,0,0
    corner[4],corner[5],corner[6],corner[7]=x+rx,y-ry,CLOUD.w,0
    corner[8],corner[9],corner[10],corner[11]=x+rx,y+ry,CLOUD.w,CLOUD.h
    corner[12],corner[13],corner[14],corner[15]=x-rx,y+ry,0,CLOUD.h
    patch(ids.alvey_cloud,corner,206,218,232,e.power)
  end
  for y=6,102,4 do for x=6,102,4 do
    local d=sqrt((x-52)^2+(y-52)^2)
    if d<52 and d>20 then bank[#bank+1]={x=x,y=y,z=14,depth2=x+y+7,seed=hash(x,y)*6.28,power=min(255,(52-d)*60),low=60,paint=paintBank} end
  end end
  local function wall(draw) for i=1,#bank do local e=bank[i] if seen(e.x,e.y,e.z,84,70,60) then draw.push(e) end end end

  -- Butterflies --------------------------------------------------------------------
  local isle={[place.region]=true,[place.wood]=true,[100+place.town]=true}
  local region,terrain,floors,things,build=World.region,World.terrain,World.floor,World.thing,World.build
  local water=D.t.water
  local flies,used={},0
  local colours={{255,214,92},{150,190,255},{255,170,206},{255,255,250}}
  local function paintFly(e)
    local x,y=(e.x-e.y)*16+R.ox,(e.x+e.y)*8-e.z+R.oy
    local w=.6+1.5*abs(sin(now*11+e.seed))
    local c=e.c
    rect(x-w,y-1,w,2,c[1],c[2],c[3],240) rect(x,y-1,w,2,c[1]*.86,c[2]*.86,c[3]*.86,240) rect(x-.25,y-1,.5,2.5,50,36,40,255)
  end
  for i=1,12 do flies[i]={paint=paintFly,low=0} end
  local function meadow(draw,x,y)
    if hour<7 or hour>18.5 or calm<.6 then return end
    used=0
    for j=floor((y-11)/5),floor((y+11)/5) do for i=floor((x-11)/5),floor((x+11)/5) do
      local h=hash(i,j*3+1)
      if h<.42 and used<12 then
        local t=now*.35+h*40
        local u,v=i*5+2.5+sin(t)*1.7+sin(t*2.7)*.5,j*5+2.5+cos(t*.8)*1.7+sin(t*3.1)*.4
        local at=floor(v)*W+floor(u)
        if at>0 and at<W*D.LAND and region[at]~=place.wood and isle[region[at]] and build[at]==0 and terrain[at]~=water then
          local z=World.z(u,v)+9+sin(now*3+h*9)*3
          if seen(u,v,z,3,4,4) then used=used+1 local e=flies[used] e.x,e.y,e.z,e.seed,e.c=u,v,z,h*90,colours[floor(h*997)%4+1] draw.push(e) end
        end
      end
    end end
  end

  -- The lights that the dark does not dim ----------------------------------------------
  local tints={warm={255,168,84},lantern={255,212,128},green={150,232,120},blue={116,170,255},forge={255,118,40},star={196,216,255},rune={150,196,255},moon={150,176,236},sun={255,214,140},fly={214,255,120}}
  local halo=ids.alvey_glow
  local function light(x,y,r,c,a) if a>1 then sprite(halo,x,y,c[1],c[2],c[3],min(255,a),false,r/HALO) end end
  -- A soft light that lies on the ground or on the water.
  local function flat(x,y,rx,ry,c,a)
    if a<=1 then return end
    corner[0],corner[1],corner[2],corner[3]=x-rx,y-ry,0,0
    corner[4],corner[5],corner[6],corner[7]=x+rx,y-ry,S[halo].w,0
    corner[8],corner[9],corner[10],corner[11]=x+rx,y+ry,S[halo].w,S[halo].h
    corner[12],corner[13],corner[14],corner[15]=x-rx,y+ry,0,S[halo].h
    patch(halo,corner,c[1],c[2],c[3],min(255,a))
  end
  -- The things of the map tell where they stand on the screen.
  local marks,marked={},0
  for i=1,48 do marks[i]={} end
  local function note(kind) return function(x,y,seed) if marked<48 then marked=marked+1 local q=marks[marked] q.kind,q.x,q.y,q.seed=kind,x,y,seed end end end
  for _,name in ipairs{'bellflower','whitestone','fairyring','drownedbell','hollowdoor'} do R.stirs[name]=note(name) end
  local shows={}
  function shows.bellflower(q)
    if night<=0 then return end
    local a=night*(.9+.1*sin(now*1.7+q.seed))
    for side=1,floor(q.seed/3)%2+1 do
      local x,y=q.x+(side==1 and 10 or -10),q.y-(side==1 and 28 or 21)
      light(x,y,15,tints.lantern,74*a) light(x,y+1,5,tints.lantern,170*a)
    end
  end
  function shows.whitestone(q)
    -- The stones shine at sunrise and in the night.
    local dawn=max(0,1-abs(hour-6.4)/1.8)
    local a=max(night*(.5+.5*sin(now*.8+q.seed)),dawn)
    light(q.x,q.y-16,18,dawn>.1 and tints.sun or tints.rune,70*a) light(q.x,q.y-16,6,dawn>.1 and tints.sun or tints.rune,110*a)
  end
  function shows.fairyring(q)
    flat(q.x,q.y-2,30,15,tints.rune,(30+60*night)*(.8+.2*sin(now*1.1)))
    for i=0,7 do
      local t=(now*.3+i*.618)%1
      local a=i*.785+now*.2
      rect(q.x+cos(a)*18,q.y+sin(a)*9-t*20,.5,1,190,226,255,(90+165*night)*sin(pi*t))
    end
  end
  function shows.drownedbell(q)
    local r=V.rung and now-V.rung or 99
    if r<6 then
      local a=(1-r/6)
      light(q.x,q.y-14,24,tints.green,120*a*(.7+.3*sin(now*14)))
      for i=0,2 do local t=r*.5-i*.28 if t>0 and t<1 then flat(q.x,q.y+2,16+46*t,7+21*t,tints.rune,70*(1-t)*a) end end
    end
    light(q.x,q.y-12,16,tints.green,34*night*(.7+.3*sin(now*.9)))
  end
  function shows.hollowdoor(q)
    local a=.5+.5*sin(now*.7)
    light(q.x,q.y-19,22,tints.lantern,(16+54*night)*(.6+.4*a)) light(q.x,q.y-19,9,tints.warm,(14+60*night)*(.5+.5*a))
  end

  local shafts={}                        -- The trees with a ray of light between their branches.
  local function glade()
    -- The rays are strong when the sun is low. The moon has a weak ray too.
    local low=max(0,1-abs(hour-7)/2.6)+max(0,1-abs(hour-17.6)/2.2)
    local power=(22+104*min(1,low))*calm*min(1,sun*1.6)
    local c=tints.sun
    if night>.5 then power,c=22*calm*night,tints.moon end
    if power<4 then return end
    local side=hour<12 and -1 or 1
    local count=0
    for i=1,#shafts do
      local q=shafts[i]
      if count<6 and seen(q[1],q[2],q[3],40,130,10) then
        count=count+1
        local x,y=(q[1]-q[2])*16+R.ox,(q[1]+q[2])*8-q[3]+R.oy
        local a=power*(.7+.3*sin(now*.4+i*2.1))
        sprite(ids.alvey_beam,x,y,c[1],c[2],c[3],a,false,.8+.3*hash(i,3)) lean(side*46)
        flat(x,y-2,20,8,c,a*1.1)
      end
    end
  end
  -- A low sun fills the air with its colour. The light comes from the left in the morning and from the right in the evening.
  local dawns,dusks={255,168,96},{255,132,84}
  local function lowSun(x0,y0)
    local a,b=max(0,1-abs(hour-6.7)/1.7)*calm,max(0,1-abs(hour-18.7)/1.5)*calm
    if a>0 then light(R.w*.12,-R.h*.05,R.w*.95,dawns,78*a) if x0 then flat(x0,y0+42,190,84,dawns,46*a) end end
    if b>0 then light(R.w*.9,-R.h*.05,R.w*.95,dusks,66*b) if x0 then flat(x0,y0+42,190,84,dusks,40*b) end end
  end
  local function village2()
    for i=1,#houses do
      local e=houses[i]
      if e.at==now and e.lights then
        local power=e.alpha/255
        for k=1,#e.lights do
          local q=e.lights[k]
          local c,size,p=tints[q[4]],q[3],power*night
          if q[4]=='forge' then p=power*(.35+.65*night)*(.82+.18*sin(now*9+k*2)*sin(now*5.3+k)) elseif q[4]=='star' then p=p*(.7+.3*sin(now*1.2)) else p=p*(.93+.07*sin(now*2.1+k*1.9+i)) end
          light(e.sx+q[1],e.sy+q[2],size*2.7+2,c,66*p) light(e.sx+q[1],e.sy+q[2],size*1.15,c,(q[4]=='lantern' and 190 or 105)*p)
        end
      end
    end
  end
  local function crownLights(x0,y0)
    if night<=0 then return end
    light(x0,y0-74,92,tints.lantern,30*night)
    for i=1,#hung do
      local q=hung[i]
      if q.at==now then
        local a=night*q.e.alpha/255*(.9+.1*sin(now*1.9+i*2.3))
        light(q.sx,q.sy-1,17,tints.lantern,84*a) light(q.sx,q.sy-1,5.5,tints.lantern,200*a)
        -- The lake shows the lantern as strokes that move.
        if q.wet then for k=-1,2 do local s=sin(now*2.2+k*1.7+i) rect(q.sx+s*1.6-2.2,y0+q[2]+5+k*2.5,4.4+s,.5,255,206,120,(150-34*abs(k-.5))*a) end end
      end
    end
    for i=1,#sparks do
      local q=sparks[i]
      local a=sin(now*q[4]+q[3]) a=a>0 and a*a*night*q.e.alpha or 0
      if a>20 then rect(x0+q[1],y0-q[2],1,1,255,232,160,a) if i%3==0 then light(x0+q[1]+.5,y0-q[2]+.5,4,tints.lantern,a*.4) end end
    end
    for i=1,3 do local q=stairs[i] light(x0+q[1],y0+q[2],13,tints.lantern,76*night) light(x0+q[1],y0+q[2],4,tints.lantern,170*night) end
  end
  -- The flowers on the arches of the bridges open at night and shine.
  local function railLights()
    if night<=0 then return end
    for i=1,#rails do
      local e=rails[i]
      if e.glow and seen(e.x,e.y,e.z,18,30,16) then
        local x,y=(e.x-e.y)*16+R.gx,(e.x+e.y)*8-e.z+R.gy-e.glow
        local a=night*(.8+.2*sin(now*1.1+i*2.7))
        light(x,y,11,tints.lantern,84*a) rect(x-1,y-1,2,2,255,240,196,230*a)
      end
    end
  end
  local function floatLights()
    if night<=0 then return end
    for i=1,#floats do
      local e=floats[i]
      if e.at==now then
        local a=night*(.88+.12*sin(now*3.1+e.seed*5)*sin(now*1.7+e.seed))
        light(e.sx,e.sy-4,20,tints.warm,92*a) light(e.sx,e.sy-4,6,tints.lantern,190*a)
        -- The water below it shows the light as strokes that move.
        for k=0,2 do local s=sin(now*2.4+k*1.9+e.seed) rect(e.sx+s*1.3-2+k*.3,e.sy+3+k*2.5,4+s-k*.6,.5,255,206,120,(170-44*k)*a) end
      end
    end
  end
  local function starPool()
    local x,y=(pool.x-pool.y)*16+R.ox,(pool.x+pool.y)*8-pool.z+R.oy
    local a=.32+.68*night
    -- A visit of the hero makes the pool bright for a moment.
    local r=V.blessed and max(0,1-(now-V.blessed)/3) or 0
    flat(x,y,52,24,tints.blue,(74+20*sin(now*.9))*a+120*r) flat(x,y-1,26,11,tints.star,(70+30*sin(now*1.3))*a+120*r)
    if night>0 or r>0 then sprite(ids.alvey_beam,x,y+4,96,160,255,min(255,(104+16*sin(now*.8))*night+150*r),false,1.15) sprite(ids.alvey_beam,x,y+2,170,214,255,min(255,46*night+90*r),false,.55) end
    for i=0,15 do
      local t=(now*.13+i*.618)%1
      local d=(1-t*.45)*30*sqrt(hash(i,7))
      local b=i*2.4+t*1.6
      rect(x+cos(b)*d,y+sin(b)*d*.45-t*66,i%3==0 and 1 or .5,i%3==0 and 1 or .5,200,226,255,255*sin(pi*t)*(a+r))
    end
  end
  local function shine()
    -- Points of light on the lake: the sun by day, and the moon and the lanterns by night.
    local c=night>.4 and tints.moon or tints.star
    local power=night>.4 and 190*night*(.4+.6*calm) or 130*sun*calm
    for i=1,#ripples do
      local q=ripples[i]
      local a=sin(now*q[4]+q[5])
      if a>.55 then
        local x,y=(q[1]-q[2])*16+R.ox,(q[1]+q[2])*8-q[3]+R.oy
        if x>-6 and y>0 and x<R.w+6 and y<R.h then a=(a-.55)*2.2 rect(x-1.5-2*a,y,3+4*a,.5,c[1],c[2],c[3],power*a) end
      end
    end
  end
  local function fireflies(x,y)
    if night<.35 then return end
    local n=0
    for j=floor((y-13)/3),floor((y+11)/3) do for i=floor((x-13)/3),floor((x+11)/3) do
      local h=hash(i*1.3+5,j)
      if h<.5 and n<26 then
        local t=now*.33+h*50
        local u,v=i*3+1.5+sin(t)*1.6,j*3+1.5+sin(t*1.31+h*7)*1.6
        local at=floor(v)*W+floor(u)
        if at>0 and at<W*D.LAND and isle[region[at]] and build[at]==0 then
          local a=sin(now*1.4+h*61) a=a>0 and a*a*night or 0
          if a>.06 then
            local sx,sy=(u-v)*16+R.ox,(u+v)*8-World.z(u,v)-9-sin(t*1.7)*6+R.oy
            if sx>-4 and sx<R.w+4 and sy>-4 and sy<R.h+4 then n=n+1 light(sx,sy,6,tints.fly,110*a) rect(sx-.5,sy-.5,1,1,236,255,170,255*a) end
          end
        end
      end
    end end
  end
  -- A song shows as small signs that rise from the singer. The number 0 is the hero with the harp.
  local function songs()
    for i=0,#G.mobs do
      local m=i==0 and G.hero or G.mobs[i]
      if m and m.song and (build[World.at(m.x,m.y)]==0 or build[World.at(m.x,m.y)]==inside) and seen(m.x,m.y,m.z,20,70,4) then
        local x,y=(m.x-m.y)*16+R.ox,(m.x+m.y)*8-m.z+R.oy-34
        for k=0,1 do
          local t=(now*.34+k*.5+i*.13)%1
          local a=sin(pi*t)*(110+120*night)
          local u,v=x+sin(t*5+k*2+i)*5+(k*2-1)*3,y-t*24
          rect(u,v,1.5,1.5,255,226,150,a) rect(u+1.5,v-3.5,.5,4.5,255,226,150,a) rect(u+1.5,v-3.5,1.5,1,255,226,150,a)
        end
      end
    end
  end
  local far=true
  local function glows(scene,ox,oy)
    if far then return end
    if inside==0 then glade() lowSun(seen(place.lake.x,place.lake.y,tree.z,250,170,140) and (tree.x-tree.y)*16+R.gx or nil,(tree.x+tree.y)*8-tree.z+R.gy) end
    if seen(place.lake.x,place.lake.y,tree.z,250,170,140) then
      shine() floatLights() railLights()
      if seen(pool.x,pool.y,pool.z,56,130,30) then starPool() end
      if tree.shown then crownLights((tree.x-tree.y)*16+R.gx,(tree.x+tree.y)*8-tree.z+R.gy) end
    end
    village2()
    for i=1,marked do local q=marks[i] shows[q.kind](q) end
    for i=1,2 do local e=piers[i] if e.at==now and night>0 then light(e.sx,e.sy,14,tints.lantern,90*night) light(e.sx,e.sy,5,tints.lantern,190*night) end end
    fireflies(scene.x,scene.y)
    songs()
  end

  -- The first frame reads the map ------------------------------------------------------
  local ready=false
  local function prepare()
    ready=true
    tree.z=World.z(place.tree.x,tree.y+5.5)
    for _,e in ipairs(crown) do e.z=tree.z end
    -- Three lamps in the crown and on its sides. The numbers are pixels from the foot of the tree.
    tree.lights={}
    for i,q in ipairs{{-52,60,74},{52,60,74},{0,92,84}} do tree.lights[i]={x=tree.x+q[1]/32,y=tree.y-q[1]/32,z=tree.z+q[2],l={255,206,128,q[3]}} end
    pool.z=World.z(pool.x+1.6,pool.y+.5)
    pool.l={120,180,255,96}
    for b,r in ipairs(P.buildings) do if r.skin and ids['leafhouse_'..r.skin] then
      local s=S[ids['leafhouse_'..r.skin]]
      houses[#houses+1]={b=b,x=r.cx,y=r.cy,z=World.z(r.cx,r.cy),id=ids['leafhouse_'..r.skin],alpha=255,wide=s.w/2,high=s.oy,low=s.h-s.oy,lights=A.lights[r.skin],chimney=chimneys[r.skin],room={255,190,112,s.w>250 and 128 or 100},paint=paintHouse}
    end end
    for _,q in ipairs(place.rails) do for i=1,5 do
      local x,y=q.a=='x' and q.x+i-.5 or q.x,q.a=='x' and q.y or q.y+i-.5
      -- The deck gives the height, and it lies at the inner side of the rail.
      local inner=q.front and -.05 or .05
      rails[#rails+1]={glow=i%2==1 and 2+17*sin((i-.5)/5*pi)^.8,x=x,y=y,z=q.a=='x' and World.z(x,y+inner) or World.z(x+inner,y),depth2=x+y+(q.front and .6 or -.6),low=12,id=ids['rootrail_'..q.a..'_'..i],paint=paintRail}
    end end
    -- The water of the lake.
    local rows={}
    local c=place.lake
    for y=floor(c.y-11),floor(c.y+11) do for x=floor(c.x-11),floor(c.x+11) do
      local i=y*W+x
      if terrain[i]==water and floors[i]==0 then
        if (x+.5-c.x)^2+(y+.5-c.y)^2<c.r*c.r then ripples[#ripples+1]={x+hash(x,y),y+hash(y,x),World.z(x+.5,y+.5),.7+hash(x+3,y)*.8,hash(x,y+9)*6.28} end
        local q,inside={},false
        for k,o in ipairs{{0,0},{1,0},{1,1},{0,1}} do
          local px,py=(x+o[1]-y-o[2]-tree.x+tree.y)*16,(x+o[1]+y+o[2]-tree.x-tree.y)*8-World.height[i]*D.HEIGHT+tree.z
          q[k*2-1],q[k*2]=px,py
          if abs(px)<108 and py>8 and py<142 then inside=true end
        end
        if inside then local o=x+y rows[o]=rows[o] or {} rows[o][#rows[o]+1]=q end
      end
    end end
    for o,list in pairs(rows) do mirror[#mirror+1]={x=(o+1)/2,y=(o+1)/2,z=tree.z,depth2=o,wide=120,low=0,list=list,paint=paintMirror} end
    table.sort(mirror,function(a,b) return a.depth2<b.depth2 end)
    for _,q in ipairs(hung) do
      local u,v=q[1]/16,(tree.x+tree.y)+(q[2]+5)/8
      local at=floor((v-u)/2)*W+floor((v+u)/2)
      q.wet=terrain[at]==water and floors[at]==0
    end
    for _,e in ipairs(swans) do e.z=World.z(e.cx,e.cy) end
    -- A lantern needs open water around it, a place of its own, and a place in front of the great linden.
    for k=1,900 do
      local u,v=c.x+(hash(k,3)-.5)*18,c.y+(hash(k,4)-.5)*18
      local i=floor(v)*W+floor(u)
      local ok=#floats<16 and u+v>97 and (u-c.x)^2+(v-c.y)^2<8.3^2
      for b=-1,1 do for a=-1,1 do local j=i+b*W+a if terrain[j]~=water or floors[j]>0 or a==0 and b==0 and things[j]>0 then ok=false end end end
      for _,e in ipairs(floats) do if (e.u-u)^2+(e.v-v)^2<2.2 then ok=false end end
      if ok then floats[#floats+1]={x=u,y=v,u=u,v=v,z=World.z(u,v),seed=hash(k,5)*6.28,low=4,paint=paintFloat} end
    end
    for _,e in ipairs(piers) do e.z=World.z(e.x,e.y) e.l={255,214,132,52} end
    local kind=D.things.linden.id
    -- Four rays fall through the crown of the great linden.
    for i,q in ipairs{{56.6,50.6},{58.4,57.2},{49.6,58.2},{61.4,61}} do shafts[i]={q[1],q[2],World.z(q[1],q[2])} end
    for y=16,90 do for x=16,90 do local i=y*W+x if things[i]==kind and region[i]~=place.wood and hash(x,y*1.7)<.22 then shafts[#shafts+1]={x+1.4,y+1.4,World.z(x+1.4,y+1.4)} end end end
  end

  function V.scene(scene,draw)
    local h=G.hero
    marked=0
    -- The pictures belong to the isle, its sea and the pier of Frostmark.
    far=not A.near(h)
    if far then return end
    if not ready then prepare() end
    dt=min(.1,max(0,scene.time-now))
    now,night=scene.time,max(0,scene.lampPower or 0)/.95
    camx,camy,hw,hh=scene.camx,scene.camy,R.w/2+4,R.h/2+4
    hero,inside=scene.hero,scene.inside or 0
    hour=Sky.solar(G.clock)
    sun=1-night
    calm=max(0,1-(G.weather.grey or 0)*1.4)
    tree.shown=linden(draw)
    lake(draw) boats(draw) village(draw)
    if not A.guest(h) then wall(draw) end
    if inside==0 then meadow(draw,h.x,h.y) end
    scene.glows[#scene.glows+1]=glows
    -- The view looks up from the hero when he stands at the lake, so that the whole crown shows.
    -- When he stands still for a moment, it rises to the top. The first visit starts with a long look at the crown.
    local k=inside==0 and not h.boat and max(0,min(1,(16-sqrt((h.x-54)^2+(h.y-56)^2))/11)) or 0
    k=k*k*(3-2*k)
    local still=k>0 and h.x==V.hx and h.y==V.hy and (h.cool or 0)<=0
    V.hx,V.hy=h.x,h.y
    V.idle=still and (V.idle or 0)+dt or 0
    V.up=(V.up or 0)+max(-dt*2.2,min(dt*.3,(V.idle>1.6 and 1 or 0)-(V.up or 0)))
    local up=V.up*V.up*(3-2*V.up)
    G.lookUp=k*(60+30*up)
    if V.vista then
      V.vista=V.vista+dt
      local t=V.vista/6.5
      if t>=1 or k==0 then V.vista=nil else local s=min(1,t*3.4,(1-t)*3.4) G.lookUp=G.lookUp+96*s*s*(3-2*s) end
    end
  end
  -- The rules test adds the pictures of the town to its search for dense views.
  V.houses,V.prepare=houses,prepare
  return V
end

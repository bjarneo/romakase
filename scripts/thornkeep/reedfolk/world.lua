-- The village of the Ashkai on the Drum Isle, the course of the race, the hunting grounds and the banks of the crocodiles.
-- southland/places.lua makes the first small isle with its trail. This file makes it wider and builds the village. Coordinates are tiles.
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
return function(kit)
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local at,rnd,hash,fbm,put,wet=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout,build=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout,kit.build
  local B=require('more.southland').big
  local cx,cy=702,352
  local P={village={cx+.5,cy+.5,19},race={},hunts={},banks={},herons={}}
  places.reedfolk=P
  local WIDE,TALL=20,17
  local HIGH=12
  local function put2(x,y,name) put(x,y,name) keepout[at(x,y)]=2 end
  local function set(l) for i=1,#l,3 do put2(cx+l[i],cy+l[i+1],l[i+2]) end end

  -- The isle ------------------------------------------------------------------------------
  -- A dry middle of packed earth, a ring of bog, and mud at the shore. The bridge of the trail keeps its tiles.
  for y=cy-TALL-5,cy+TALL+5 do for x=cx-WIDE-5,cx+WIDE+5 do
    local i=at(x,y)
    if floors[i]==0 and terrain[i]~=T.water then
      local d=1-sqrt(((x-cx)/WIDE)^2+((y-cy)/TALL)^2)+(fbm(x/5,y/5,3101)-.5)*.2
      if d>0 then
        hf[i]=min(HIGH,floor(9+d*22))
        terrain[i]=d<.07 and T.mud or d>.34+(fbm(x/3,y/3,3102)-.5)*.3 and T.dirt or T.bog
        things[i],keepout[i]=0,1
      -- The old trail comes in from the west and stays dry.
      elseif d>-.26 and keepout[i]<2 and (x>cx-WIDE*.6 or abs(y-cy)>5 or wet(i) or kit.wetTile(x,y)) then hf[i],terrain[i],things[i]=8,T.murk,0 keepout[i]=1 end
    end
  end end
  kit.settle(cx-WIDE-6,cy-TALL-6,cx+WIDE+7,cy+TALL+7)
  kit.late('The Drum Isle',cx-WIDE-4,cy-TALL-4,cx+WIDE+4,cy+TALL+4)

  -- Huts -----------------------------------------------------------------------------------
  local function hut(x,y,w,h,o)
    x,y=cx+x,cy+y
    for v=y-1,y+h do for u=x-1,x+w do local i=at(u,v) hf[i],things[i]=HIGH,0 end end
    local b=kit.building(x,y,w,h,{wall='reedwall',roof='reed',floor='stiltmat',kind=o.kind or 'home',side=o.side or 'y'})
    b.tint=o.tint
    for i,n in ipairs(o.back or {}) do if n~='' and i<w-1 then put(x+i,y+1,n) end end
    for _,q in ipairs(o.set or {}) do put(x+q[1],y+q[2],q[3]) end
    things[at(b.dx-(b.dx==b.x1 and 1 or 0),b.dy-(b.dy==b.y1 and 1 or 0))]=0
    things[at(b.ox,b.oy)]=0
    if o.sign then put2(b.ox+(b.dx==b.x1 and 0 or 1),b.oy+(b.dx==b.x1 and 1 or 0),o.sign) end
    kit.settle(b.x0-1,b.y0-1,b.x1+2,b.y1+2)
    return b
  end
  -- The guest hut with its beds, the hut of the carver, the hut of the hunters, and the hut of the two elders.
  local guest=hut(-13,-8,8,6,{side='x',tint={1,.95,.82},back={'reedmat','','reedmat','','shelf','creel'},set={{1,4,'reedmat'},{3,4,'candles'}}})
  local mask=hut(7,-12,7,6,{side='y',tint={.94,.86,.78},back={'bench','shelf','','logs','crate'},set={{1,4,'paintbowls'}},sign='sign_mask'})
  hut(-12,5,7,6,{side='x',tint={.86,.95,.8},back={'shelf','','reedmat','','barrel'},set={{1,4,'creel'}}})
  hut(-5,-15,7,6,{side='y',tint={.8,.9,1},back={'reedmat','','reedmat','','herbrack'},set={{1,4,'candles'}}})
  P.guest={guest.ox+.5,guest.oy+.5} P.mask={mask.ox+.5,mask.oy+.5}
  P.beds={guest.x0,guest.y0,guest.x1,guest.y1}

  -- The middle: the fire, the pot, the drums, the posts and the story wall --------------------
  for y=cy-5,cy+5 do for x=cx-6,cx+6 do
    local i=at(x,y)
    if build[i]==0 and (x-cx)^2+(y-cy)^2<30 then hf[i]=HIGH terrain[i]=T.dirt things[i]=0 keepout[i]=2 end
  end end
  set{0,0,'campfire',5,3,'feastpot',-2,-5,'reeddrum',0,-5,'reeddrum',2,-5,'reeddrum',-5,-1,'logs',-4,4,'logs',4,-3,'logs'}
  P.fire,P.pot,P.drums={cx+.5,cy+.5},{cx+5,cy+3},{cx+.5,cy-4.5}
  do
    -- The story wall stands behind the drums, between the huts of the elders and of the carver.
    local b,x,y=B.storywall,cx-3,cy-8
    local f=b.foot
    for v=y-1,y+2 do for u=x-1,x+f[3]+1 do local i=at(u,v) if build[i]==0 then hf[i],things[i],terrain[i]=HIGH,0,T.dirt keepout[i]=2 end end end
    for u=f[1],f[3] do put2(x+u,y,'blocker') end
    places.props[#places.props+1]={s='storywall',x=x,y=y,id='reed_wall'}
    P.wall={x+3,y+1.5}
  end
  -- The way in from the west goes between two pairs of posts.
  for k=0,24 do
    local u=k/24
    local x,y=floor(cx-20+u*11+.5),floor(cy+3.4-u*2.6+.5)
    for v=y-1,y do local i=at(x,v) if build[i]==0 and floors[i]==0 then hf[i]=max(hf[i],9) terrain[i],things[i]=T.dirt,0 keepout[i]=2 end end
  end
  set{-17,-2,'carvedpost',-17,2,'carvedpost',-13,2,'carvedpost',-6,-7,'carvedpost',6,-6,'carvedpost',7,2,'carvedpost',-15,-3,'mirelamp',-9,3,'mirelamp',6,-4,'mirelamp',2,8,'mirelamp',10,-4,'mirelamp',-2,11,'mirelamp'}
  P.gate={cx-15.5,cy+.5}
  -- The work of the day: masks and paint at the carver, fish at the south shore, a boat at the west shore.
  set{9,-4,'maskrack',12,-4,'paintbowls',-3,8,'fishrack',0,9,'fishrack',4,8,'netpole',-5,9,'creel',7,8,'creel',7,5,'herbrack',-14,10,'reedskiff',-15,6,'logs',-3,13,'boat',3,13,'boat',13,-6,'crate',14,-4,'logs'}
  P.paint={cx+12,cy-4}
  -- The pen of the ridge lizards, with a gate to the fire.
  local px,py,pw,ph=cx+10,cy+1,6,7
  for v=py,py+ph do for u=px,px+pw do local i=at(u,v) hf[i],things[i],terrain[i],keepout[i]=HIGH,0,T.bog,2 end end
  for u=px,px+pw do put(u,py,'fence_x') put(u,py+ph,'fence_x') end
  for v=py+1,py+ph-1 do if v~=py+3 and v~=py+4 then put(px,v,'fence_y') end put(px+pw,v,'fence_y') end
  put2(px+5,py+1,'trough') put2(px+1,py+ph-1,'hay')
  P.pen={px+3.5,py+4,px+1,py+1,px+pw,py+ph}
  P.penGate={px-.5,py+4}

  -- People and warriors --------------------------------------------------------------------------
  local function person(role,look,x,y,o) kit.person(role,look,cx+x,cy+y,o) end
  person('ashkai_elder','ashkai_elder_2',-1,-7,{name='Oreth',title='who keeps the story wall',roam=0})
  person('ashkai_elder','ashkai_elder',3,2,{name='Maruk',title='the oldest at the fire',roam=0})
  person('ashkai_singer','ashkai_singer',0,-3,{name='Ivva',title='the first singer',roam=2})
  person('ashkai_carver','ashkai_carver',10,-5,{name='Dorro',title='the carver of masks',roam=0})
  person('ashkai_cook','ashkai_cook',6,4,{name='Mesha',title='who guards the pot',roam=0})
  person('ashkai_keeper','ashkai_rider_foot',9,4,{name='Haskel',title='the keeper of the lizards',roam=0})
  person('ashkai_huntmaster','ashkai_huntress',-7,1,{name='Tavren',title='who leads the hunt',roam=2})
  person('ashkai_boats','reed_man',-12,11,{name='Nalo',title='the boat builder',roam=0})
  person('ashkai_child','ashkai_child',2,5,{name='Lio',title='who runs',roam=6})
  person('ashkai_child','ashkai_child_2',-2,3,{name='Senna',title='who asks questions',roam=6})
  person('ashkai_child','ashkai_child_3',-4,6,{name='Bram',title='who wants to hunt',roam=6})
  -- The warriors of the village. The same ones greet a friend and stop a stranger.
  local function guard(id,x,y,n,o) o=o or {} kit.spawn(id,cx+x,cy+y,n or 1,{t=o.t or 260,r=o.r or 1,on=o.on}) end
  guard('ashkai_hunter',-14,1) guard('ashkai_huntress',-13,-1) guard('ashkai_singer_mob',-9,-1) guard('ashkai_scout',-11,-10) guard('ashkai_huntress',3,11) guard('ashkai_scout',15,-1)
  guard('ashkai_rider_mob',-6,7) guard('ridge_lizard',13,5,2,{r=2})

  -- Plants at the shore, where a scout can hide.
  for y=cy-TALL,cy+TALL do for x=cx-WIDE,cx+WIDE do
    local i=at(x,y)
    if keepout[i]==1 and floors[i]==0 and build[i]==0 and things[i]==0 and not wet(i) and not kit.wetTile(x,y) and abs(y-cy)>2 then
      local r,edge=hash(x,y,3103),((x-cx)/WIDE)^2+((y-cy)/TALL)^2
      if edge>.55 and r<.34 then put(x,y,r<.24 and 'reeds' or r<.28 and 'mangrove' or r<.31 and 'lanternbloom' or 'fern')
      elseif edge>.2 and r<.09 then put(x,y,r<.05 and 'tallgrass' or 'fern') end
    end
  end end
  for y=cy-TALL-3,cy+TALL+3 do for x=cx-WIDE-3,cx+WIDE+3 do local i=at(x,y) if keepout[i]==0 then keepout[i]=1 end end end
  for _,q in ipairs(places.southland) do if q.key=='reed_village' then q.name,q.r,q.text='The Drum Isle',17,'Reed huts stand around a fire. Carved posts look at you, and a drum stops.' end end

  -- The course of the race ------------------------------------------------------------------------------
  -- It leaves the pen, goes around the eastern mire and comes back at the south shore. Only a ridge lizard walks through this water.
  local course={{717,362},{730,352},{728,338},{716,329},{706,325},{694,327},{686,332},{674,341},{670,354},{675,368},{684,378},{697,381},{710,384},{722,378},{727,367},{714,366}}
  local function open(u,v)
    local i=at(u,v)
    if floors[i]>0 or build[i]>0 then return end
    if terrain[i]~=T.water and terrain[i]~=T.murk then hf[i]=min(max(hf[i],9),HIGH) end
    if keepout[i]<2 then things[i]=0 keepout[i]=1 end
  end
  local n=#course
  for k=1,n do
    local a,b=course[k],course[k%n+1]
    local l=sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)
    for s=0,l,.5 do
      local x,y=a[1]+(b[1]-a[1])*s/l,a[2]+(b[2]-a[2])*s/l
      for v=-3,3 do for u=-3,3 do if u*u+v*v<11 then open(floor(x+u),floor(y+v)) end end end
    end
  end
  -- The distance from a point to the closest part of the course.
  local function aside(x,y)
    local best=1e9
    for k=1,n do
      local a,b=course[k],course[k%n+1]
      local dx,dy=b[1]-a[1],b[2]-a[2]
      local u=max(0,min(1,((x-a[1])*dx+(y-a[2])*dy)/(dx*dx+dy*dy)))
      best=min(best,sqrt((x-a[1]-dx*u)^2+(y-a[2]-dy*u)^2))
    end
    return best
  end
  -- Two posts stand at each gate, across the way. No post stands on another part of the course.
  for k,q in ipairs(course) do
    local a,b=course[(k-2)%n+1],course[k%n+1]
    local dx,dy=b[1]-a[1],b[2]-a[2]
    local l=sqrt(dx*dx+dy*dy)
    local gate={q[1]+.5,q[2]+.5}
    for d=-1,1,2 do
      for far=4.2,6.2,.5 do
        local x,y=floor(q[1]-dy/l*far*d+.5),floor(q[2]+dx/l*far*d+.5)
        local i=at(x,y)
        if floors[i]==0 and build[i]==0 and keepout[i]<2 and aside(x,y)>2.8 then put2(x,y,'racepost') break end
      end
    end
    P.race[k]=gate
  end

  -- The hunting grounds ---------------------------------------------------------------------------------------
  -- Each hunt has three signs on the way and the place of the beast. The signs lie on dry tiles that a hero can reach on foot.
  local function dry(x,y,r)
    local best,bx,by=1e9
    for v=y-r,y+r do for u=x-r,x+r do
      local i=at(u,v)
      local d=(u-x)^2+(v-y)^2
      if d<best and things[i]==0 and floors[i]==0 and build[i]==0 and not wet(i) and not kit.wetTile(u,v) and not kit.steep(u,v) then best,bx,by=d,u,v end
    end end
    if not bx then error(('No dry tile at %d,%d'):format(x,y)) end
    return bx,by
  end
  -- The net thieves sleep on a low bank in the water. A tongue of mud leads to it from the last sign.
  do
    local x0,y0=660,385
    for y=y0-10,y0+6 do for x=x0-7,x0+7 do
      local i=at(x,y)
      local d=1-sqrt(((x-x0)/5.6)^2+((y-y0)/4.4)^2)+(fbm(x/3,y/3,3105)-.5)*.3
      local way=y<y0 and abs(x-x0-sin(y*.7)*.8)<1.6
      if (d>0 or way) and wet(i) and floors[i]==0 and build[i]==0 and keepout[i]<2 then hf[i],terrain[i],things[i],keepout[i]=9,d>.3 and T.bog or T.mud,0,1 end
    end end
    kit.settle(x0-9,y0-12,x0+9,y0+8)
    kit.late('The camp of the net thieves',x0-9,y0-12,x0+9,y0+8)
    for _,q in ipairs{{0,0,'campfire'},{-3,-1,'crate'},{-2,2,'netpole'},{2,-2,'logs'},{3,1,'creel'},{-4,1,'tallgrass'},{1,3,'reeds'}} do put2(x0+q[1],y0+q[2],q[3]) end
  end
  local function hunt(key,signs,lair)
    local q={key=key,signs={}}
    for i,s in ipairs(signs) do local x,y=dry(s[1],s[2],5) keepout[at(x,y)]=2 q.signs[i]={x+.5,y+.5} end
    q.x,q.y=lair[1]+.5,lair[2]+.5
    P.hunts[#P.hunts+1]=q
  end
  hunt('croc',{{676,356},{668,362},{674,371}},{679,372})
  hunt('frog',{{665,350},{663,338},{667,331}},{670,330})
  hunt('poachers',{{676,356},{668,366},{662,376}},{660,385})

  -- Crocodiles below the banks, frogs between the reeds, and herons where the water is safe -------------------------
  -- A place in the water needs open water around it.
  local function pool(x,y,r)
    local best,bx,by=1e9
    for v=y-r,y+r do for u=x-r,x+r do
      local d=(u-x)^2+(v-y)^2
      if d<best then
        local ok=true
        for b=-1,1 do for a=-1,1 do local i=at(u+a,v+b) if terrain[i]~=T.murk or floors[i]>0 or things[i]>0 then ok=false end end end
        if ok then best,bx,by=d,u,v end
      end
    end end
    return bx,by
  end
  for _,q in ipairs{{655,356},{663,364},{644,341},{672,345},{652,378},{686,375},{724,372},{716,392},{640,385},{733,344}} do
    local x,y=pool(q[1],q[2],8)
    if x then
      kit.spawn('crocodile',x,y,1,{t=320,r=0}) P.banks[#P.banks+1]={x+.5,y+.5}
    end
  end
  for _,q in ipairs{{668,334},{660,330},{690,392},{722,386},{648,372},{735,352}} do local x,y=dry(q[1],q[2],8) kit.spawn('giant_frog',x,y,1,{t=280,r=1}) end
  for _,q in ipairs{{659,343},{684,328},{699,388},{728,380},{654,392},{712,324},{690,370}} do
    local x,y=dry(q[1],q[2],8)
    kit.spawn('marsh_heron',x,y,1,{t=240,r=1}) P.herons[#P.herons+1]={x+.5,y+.5}
  end
  -- A wild ridge lizard rests on the dry land in the south, and another one in the north.
  for _,q in ipairs{{725,396},{655,322}} do local x,y=dry(q[1],q[2],8) kit.spawn('ridge_lizard',x,y,1,{t=400,r=2}) end
  -- The nest of the old crocodile lies on the bank beside its pool.
  do local x,y=dry(677,370,5) put2(x,y,'crocnest') P.nest={x+.5,y+.5} end
  -- Two hunters fish at the trail, and orcs or pirates come there too, so a traveller can see them fight.
  do local x,y=dry(660,354,6) kit.spawn('ashkai_hunter',x,y,1,{t=300,r=2}) kit.spawn('ashkai_huntress',x+1,y,1,{t=300,r=2}) P.watch={x+.5,y+.5} end

  -- The boat builder of Reedholm had no sign.
  for _,p in ipairs(places.people) do if p.role=='boat' and p.name=='Dorrek Umber' then
    local town=places.towns[p.town]
    local x,y=town.boat[1]+1,town.boat[2]
    put2(x,y,'sign_boat')
  end end
end

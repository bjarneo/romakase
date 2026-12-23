-- The homes of the old tales: coffins on the old road and on the grave hill, very old trees, the rams at two gates, the brook of the
-- kappa, Drum Rock with its band, the beaches and the cave of the ushi-oni, and the square of the night market.
local floor,abs,max,min,sqrt,pi,cos,sin=math.floor,math.abs,math.max,math.min,math.sqrt,math.pi,math.cos,math.sin
return function(kit)
  local T,F,K,places=kit.T,kit.F,kit.K,kit.places
  local at,put,things,keepout,hf,terrain,floors=kit.at,kit.put,kit.things,kit.keepout,kit.hf,kit.terrain,kit.floors
  local fbm,wet=kit.fbm,kit.wet
  local tall=require('defs').things
  local P={finds={},coffins={},trees={},gates={},shores={}}
  places.east=P

  local function open(name,x,y) kit.late('east, '..name,x-1,y-1,x+1,y+1) end
  local function set(name,x,y) open(name,x,y) put(x,y,name) keepout[at(x,y)]=2 end
  -- Take away each tree that hides a place from the player. A tall tree covers what stands up to 3 tiles behind it.
  local function show(x,y)
    for b=0,3 do for a=0,3 do
      local i=at(x+a,y+b)
      if a+b>0 and abs(a-b)<2 and things[i]>0 and tall[things[i]].use=='chop' and keepout[i]<2 then kit.late('east, sight',x+a,y+b,x+a,y+b) things[i]=0 end
    end end
  end
  -- Return the free place closest to x,y: no thing, no place of another pack, no water and no road below it.
  local function near(x,y,r)
    for d=0,r or 6 do for b=-d,d do for a=-d,d do if max(abs(a),abs(b))==d then
      local ok=true
      for v=-1,1 do for u=-1,1 do
        local i=at(x+a+u,y+b+v)
        local t=things[i]
        if keepout[i]>1 or wet(i) or kit.build[i]>0 or t>0 and K[t].solid and not (K[t].use=='chop' or K[t].use=='mine') then ok=false end
      end end
      if ok and kit.roadmap[at(x+a,y+b)]==0 and floors[at(x+a,y+b)]==0 then return x+a,y+b end
    end end end end
    error(('No free place near %d,%d'):format(x,y))
  end
  local function clean(x,y) for b=-1,1 do for a=-1,1 do local i=at(x+a,y+b) if things[i]>0 and keepout[i]<2 then kit.late('east, room',x+a,y+b,x+a,y+b) things[i]=0 end end end end
  local function find(key,act,name,x,y,o)
    clean(x,y) set(name,x,y) show(x,y)
    local q=o or {} q.key,q.act,q.x,q.y=key,act,x,y
    P.finds[#P.finds+1]=q
    return q
  end
  local function sign(key,x,y) x,y=near(x,y) return find(key,'read','eastsign',x,y) end
  local function home(k,x,y,o) kit.late('east, home',x,y,x,y) things[at(x,y)]=0 keepout[at(x,y)]=max(1,keepout[at(x,y)]) kit.spawn(k,x,y,1,o) end

  -- The stiff dead -----------------------------------------------------------------------
  -- The first coffin stands on The Hill of Names, and the others beside the old road.
  for n,q in ipairs{{667,305,'jiangshi_old'},{655,222,'jiangshi'},{634,322,'jiangshi'},{659,295,'jiangshi'}} do
    local x,y=near(q[1],q[2],9)
    find('coffin'..n,'coffin','coffin',x,y,{n=n})
    P.coffins[n]={x=x,y=y,mob=q[3]}
    local u,v
    for _,s in ipairs{{1,1},{0,2},{2,0},{-1,2},{2,-1}} do if not u and kit.free(x+s[1],y+s[2]) and things[at(x+s[1],y+s[2])]==0 then u,v=x+s[1],y+s[2] end end
    home(q[3],u or x+1,v or y+1,{r=1,t=300,on='east_dead'})
  end
  sign('hill',657,306) sign('road',647,219)

  -- The very old trees --------------------------------------------------------------------
  for n,q in ipairs{{118,346},{132,356},{612,226},{654,340}} do
    local x,y=near(q[1],q[2],12)
    clean(x,y)
    find('tree'..n,'oldtree','oldcamphor',x,y,{n=n})
    P.trees[n]={x=x,y=y}
    if n==1 or n==3 then sign('bark'..n,x+5,y-2) end
  end

  -- The blue rams at the gates ----------------------------------------------------------------
  for n,q in ipairs{{658,428,'Dustwall',1,0},{387,362,'Gullhaven',0,-1}} do
    local x,y=near(q[1],q[2],7)
    clean(x,y) show(x,y)
    P.gates[n]={x=x+.5,y=y+.5,town=q[3]}
    home('xiezhi',x,y,{r=0,t=240})
    sign('gate'..n,x+2,y-2)
  end

  -- The brook of the kappa ---------------------------------------------------------------------
  -- It starts in a small pool and runs to the west coast of the Lantern Isles.
  do
    local line={{37,457},{33,460},{28,461},{23,464},{18,464},{12,465}}
    local function far(x,y)
      local best=1e9
      for k=1,#line-1 do
        local ax,ay,bx,by=line[k][1],line[k][2],line[k+1][1],line[k+1][2]
        local u=max(0,min(1,((x-ax)*(bx-ax)+(y-ay)*(by-ay))/((bx-ax)^2+(by-ay)^2)))
        best=min(best,sqrt((x-ax-(bx-ax)*u)^2+(y-ay-(by-ay)*u)^2))
      end
      return min(best,sqrt((x-37)^2+(y-457)^2)-1.4)
    end
    kit.late('The Cucumber Brook',8,448,44,474)
    local mine={}
    for y=448,474 do for x=8,44 do
      local i=at(x,y)
      local d=far(x+.5,y+.5)+(fbm(x/4,y/4,2411)-.5)*.5
      if not wet(i) then
        if d<1.35 then terrain[i],hf[i],things[i],keepout[i]=T.water,8,0,2 mine[i]=true
        elseif d<4.5 then local k=(d-1.35)/3.15 hf[i]=min(hf[i],9+max(0,hf[i]-9)*k) if d<2.1 then terrain[i]=T.sand if things[i]>0 and K[things[i]].solid then things[i]=0 end end end
      end
    end end
    -- A corner of the water is low on each side of the tile.
    for y=449,474 do for x=9,44 do if mine[at(x-1,y)] or mine[at(x,y-1)] or mine[at(x-1,y-1)] then hf[at(x,y)]=min(hf[at(x,y)],9) end end end
    for y=448,474 do for x=8,44 do if mine[at(x,y)] then hf[at(x,y)]=8 end end end
    kit.chase(9,449,42,472)
    kit.settle(8,448,44,474)
    P.brook={pool={37.5,457.5},shore={39.5,460.5},spots={{37.5,457.5},{30.5,460.8},{20.5,464.4}}}
    -- A bridge of planks for the way from the old house to the west.
    local top,low
    for y=450,474 do if mine[at(26,y)] or mine[at(27,y)] then top,low=top or y,y end end
    for y=top-1,low+1 do for x=26,27 do local i=at(x,y) floors[i],things[i],keepout[i]=F.planks,0,2 end end
    for y=top-1,low+2 do for x=26,28 do hf[at(x,y)]=max(9,min(10,hf[at(x,y)])) end end
    kit.settle(24,top-3,30,low+4)
    P.brook.bridge={27,(top+low)/2+.5}
    kit.path(27,low+2,{name='The bridge of the brook',to={43,468},wide=1})
    kit.path(26,top-2,{name='The bridge of the brook',to={20,449},wide=1})
    for n,q in ipairs(P.brook.spots) do kit.spawn('kappa',floor(q[1]),floor(q[2]),1,{r=0,t=240}) end
    sign('brook',45,463)
  end

  -- The night market -----------------------------------------------------------------------------
  do
    local x,y=66,467
    kit.field(x,y,7,{name='The Night Market',ground='dirt',soft=4})
    kit.chase(x-26,y-26,x+26,y+26)
    P.market={x=x,y=y,r=7,stalls={},lamps={}}
    for b=-3,3 do for a=-3,3 do if a*a+b*b<12 then floors[at(x+a,y+b)]=F.planks keepout[at(x+a,y+b)]=2 end end end
    set('marketdrum',x,y)
    for _,q in ipairs{{-4,-4},{-1,-5},{3,-5},{-5,-1},{-5,3}} do set('stall_shut',x+q[1],y+q[2]) P.market.stalls[#P.market.stalls+1]={x+q[1],y+q[2]} end
    for _,q in ipairs{{-3,-6},{1,-6},{5,-3},{-6,-3},{-6,1},{-3,5},{1,5},{4,4},{5,1}} do set('paperlantern',x+q[1],y+q[2]) P.market.lamps[#P.market.lamps+1]={x+q[1],y+q[2]} end
    for b=0,8 do for a=0,8 do local i=at(x+a+1,y+b+1) if things[i]>0 and tall[things[i]].use=='chop' and keepout[i]<2 then things[i]=0 end end end
    local on='east_market'
    local function who(role,a,b,name,title) kit.person(role,role,x+a,y+b,{name=name,title=title,roam=0}).on=on end
    who('east_cook',-3,-4,'Nessa Broth','who cooks for the whole isle')
    who('east_lampman',0,-5,'Ivo Paperhand','who folds lanterns and masks')
    who('east_farmer',4,-5,'Dorrin Vine','who grows cucumbers')
    who('east_stranger',-4,3,'A Stranger','who keeps her back to the wall')
    who('east_drummer',1,1,'Little Bo','who plays the drum')
    for n=1,4 do local a=n*pi/2 who('east_dancer'..n,floor(cos(a)*2.4+.5),floor(sin(a)*2.4+.5),({'Mira','Hallan','Sio','Pell'})[n],'who dances') end
    kit.path(x-5,y+5,{name='The way to the market',to={58,460},wide=1.2})
    sign('market',x-8,y+7)
  end

  -- Drum Rock ----------------------------------------------------------------------------------------
  do
    local x,y=125,480
    kit.isle{name='Drum Rock',x=x,y=y,r=14,like='Lantern Isles',danger=3,ground='rock',beach='sand',density=.05,flora={deadtree=2,boulder=3},fauna={{'snake',0}},mount=.12}
    kit.field(x,y,6,{name='Drum Rock',soft=5,ground='rock'})
    P.rock={x=x,y=y,camp={x+.5,y+.5},beach={x+.5,y+9.5}}
    for _,q in ipairs{{0,0,'campfire'},{-4,-3,'loot_pile'},{4,-4,'clubrack'},{-5,1,'barrel'},{-5,2,'barrel'},{5,1,'crate'},{-3,-5,'loot_pile'}} do set(q[3],x+q[1],y+q[2]) end
    kit.chest(x-4,y-5,3) keepout[at(x-4,y-5)]=2
    set('marketdrum',x+3,y+3)
    home('oni_chief',x-2,y-2,{r=1,t=1800})
    home('oni_red',x+3,y-2,{r=1,t=420}) home('oni_red',x-3,y+3,{r=1,t=420}) home('oni_blue',x+2,y+5,{r=1,t=420})
    sign('rock',x+1,y+8)
    for _,k in ipairs{'pirate_deckhand','pirate_deckhand','pirate_gunner'} do kit.spawn(k,x+3,y+7,1,{r=2,t=600,on='east_pirates'}) end
  end

  -- The spiders with horns -------------------------------------------------------------------------------
  do
    for n,q in ipairs{{94,452},{26,478},{404,424}} do
      local x,y=near(q[1],q[2],12)
      for b=-2,2 do for a=-2,2 do if kit.free(x+a,y+b)==false then clean(x+a,y+b) end end end
      P.shores[n]={x+.5,y+.5}
      home('ushi_oni',x,y,{r=1,t=600})
      if n>1 then sign('shore'..n,x+3,y-4) end
    end
    local look={floor='cave',wall='cavewall',rim='flag',natural=true,pool='water',shore='sand',dark={.16,.25,.3},lamp=false,cover='stalagmite',decor={'bones','rubble','stalagmite','boulder'}}
    local ex,ey=near(66,433,8)
    local cave=kit.dungeon{name='Salt Mouth',title='The tide goes in and out here, and something licks the walls',tier=2,ex=ex,ey=ey,path={58,452},tune='east_cave',dark=look.dark,
      levels={{plan='arena',title='The Wet Hall',look=look,mobs={'drowned','snake'},guard=false}}}
    local c=cave.levels[1]
    P.cave={number=cave.number,boss={c.boss[1]+.5,c.boss[2]+.5}}
    kit.spawn('ushi_oni',c.boss[1],c.boss[2],1,{r=1,t=900})
    sign('cave',ex+3,ey+4)
  end

  -- The umbrellas -------------------------------------------------------------------------------------------
  for _,q in ipairs{{41,470},{27,456},{600,260},{647,192},{588,208}} do
    local x,y=near(q[1],q[2],8)
    kit.spawn('karakasa',x,y,1,{r=1,t=300,on='east_rain'})
  end
  do local x,y=near(44,468,6) find('umbrella','umbrella','oldumbrella',x,y) end
  sign('rain',43,472)
end

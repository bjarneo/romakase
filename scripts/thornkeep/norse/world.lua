-- The homes of the old tales: the draugr in the Old Barrow and in three grave fields, the dwarfs of the pass, the rime giants of
-- Frostmark, the two trolls of the passes and the two lakes of the grey horse. All places lie on the finished land.
local abs=math.abs
return function(kit)
  local K,places=kit.K,kit.places
  local at,put,things,keepout=kit.at,kit.put,kit.things,kit.keepout
  local P={finds={},passes={},lakes={}}
  places.norse=P

  -- Put one thing on free ground and open its tiles for the change.
  local function set(name,x,y)
    kit.late('norse, '..name,x-1,y-1,x+1,y+1)
    put(x,y,name) keepout[at(x,y)]=2
  end
  -- Take away each tree that hides a place from the player. A tall tree covers what stands up to 3 tiles behind it.
  local tall=require('defs').things
  local function show(x,y)
    for b=0,3 do for a=0,3 do
      local t=things[at(x+a,y+b)]
      if a+b>0 and abs(a-b)<2 and t>0 and tall[t].use=='chop' and keepout[at(x+a,y+b)]<2 then kit.late('norse, sight',x+a,y+b,x+a,y+b) things[at(x+a,y+b)]=0 end
    end end
  end
  local function find(key,act,name,x,y) set(name,x,y) show(x,y) P.finds[#P.finds+1]={key=key,act=act,x=x,y=y} end
  local function rune(key,x,y) find(key,'read','runestone',x,y) end

  -- The draugr -----------------------------------------------------------------------
  -- Five lie in the Old Barrow, and their chief stands in the room before the hall of the lich. A new hero meets one strong foe at a
  -- time here, so no draugr lies in the hall itself.
  local barrow
  for _,d in ipairs(places.dungeons) do if d.name=='The Old Barrow' then barrow=d end end
  for _,q in ipairs{{2,24,587},{2,19,608},{3,15,674},{3,46,647},{3,35,690}} do
    local x,y=kit.spot('The Old Barrow',q[1],q[2],q[3],0)
    kit.spawn('draugr',x,y,1,{r=1,t=300})
  end
  do local x,y=kit.spot('The Old Barrow',3,46,673,0) kit.spawn('draugr_chief',x,y,1,{r=1,t=900}) P.chief={x=x,y=y} end
  rune('barrow',barrow.ex-3,barrow.ey+2)
  -- In the grave fields they lie in the grass until somebody comes close. They are there only at night.
  P.yards={}
  for n,q in ipairs{
    {'yard1',228,279,{{222,277}}},
    {'yard2',234,418,{{228,411},{233,414}}},
    {'yard3',66,288,{{63,282},{71,282},{69,289}},{67,281}}} do
    rune(q[1],q[2],q[3])
    P.yards[n]={x=q[2],y=q[3]}
    for _,p in ipairs(q[4]) do kit.late('norse, graves',p[1],p[2],p[1],p[2]) kit.spawn('draugr',p[1],p[2],1,{r=1,t=420,on='night'}) end
    if q[5] then kit.late('norse, graves',q[5][1],q[5][2],q[5][1],q[5][2]) kit.spawn('draugr_chief',q[5][1],q[5][2],1,{r=1,t=900,on='night'}) end
  end

  -- The dwarfs of the pass --------------------------------------------------------------
  -- The smith has her forge beside the road, and the night watch walks from her fire to the slope.
  local sx,sy=270,116
  kit.field(sx,sy,3,{name='norse, night forge',ground='dirt',soft=3})
  set('forge',sx-1,sy-2) set('anvil',sx+1,sy) set('barrel',sx-3,sy-1) set('logs',sx+2,sy-2) set('crate',sx-3,sy+1)
  kit.person('norse_smith','stone_dwarf_smith',sx,sy,{name='Bruni Halfmoon',title='who works only at night'})
  keepout[at(sx,sy)]=2
  P.smith={x=sx,y=sy,anvil={sx+1,sy}}
  P.watch={{276.5,107.5},{275.5,111.5},{274.5,115.5}}
  kit.late('norse, watch',275,111,276,112)
  for n=1,#P.watch-1 do
    local p,q=P.watch[n],P.watch[n+1]
    for k=0,8 do show(math.floor(p[1]+(q[1]-p[1])*k/8),math.floor(p[2]+(q[2]-p[2])*k/8)) end
  end
  kit.spawn('norse_watch',275,111,1,{r=1,t=600})

  -- The trolls of the passes ----------------------------------------------------------------
  -- Each one has an open place beside the road, so that his stone never closes it. A bell hangs at the road.
  local function pass(n,x,y,bell,stone)
    kit.field(x,y,4,{name='norse, pass '..n,soft=3})
    kit.late('norse, pass '..n,x,y,x,y)
    kit.spawn('three_troll',x,y,1,{r=1,t=1200,on='norse_pass'..n})
    find('bell'..n,'bell','trollbell',bell[1],bell[2])
    rune('pass'..n,stone[1],stone[2])
    P.passes[n]={x=x+.5,y=y+.5,bell={bell[1],bell[2]}}
  end
  pass(1,283,94,{282,89},{279,104})
  pass(2,196,127,{193,132},{191,121})

  -- The rime giants ------------------------------------------------------------------------------
  local function giant(x,y,pillars)
    for _,q in ipairs(pillars) do set('icepillar',q[1],q[2]) end
    kit.late('norse, giant',x,y,x,y)
    kit.spawn('rime_giant',x,y,1,{r=1,t=1200})
  end
  P.giants={{x=185,y=105},{x=107,y=96}}
  giant(185,105,{{182,104},{188,104},{182,109},{188,109}})
  giant(107,96,{{104,97},{107,100},{110,98},{104,93}})
  rune('hall',194,109)
  rune('vault',97,102)

  -- The lakes of the grey horse --------------------------------------------------------------------
  -- x,y is the middle of the lake, and turn is the point at which the wild ride turns back to the water.
  P.lakes={
    {x=127,y=364,deep={128,364},shore={133,365},turn={133,374}},
    {x=263,y=342,deep={264,342},shore={267,346},turn={267,355}}}
  for n,q in ipairs(P.lakes) do
    -- No tree stands in the way of the ride.
    local ax,ay=q.shore[1],q.shore[2]
    for _,p in ipairs{q.turn,{q.x,q.y}} do
      local bx,by=p[1],p[2]
      for k=0,60 do
        local u,v=ax+(bx-ax)*k/60,ay+(by-ay)*k/60
        for b=0,1 do for a=0,1 do
          local i,j=math.floor(u)+a,math.floor(v)+b
          if things[at(i,j)]>0 and keepout[at(i,j)]<2 then kit.late('norse, lake '..n,i,j,i,j) things[at(i,j)]=0 end
        end end
      end
      ax,ay=bx,by
    end
    kit.late('norse, lake '..n,q.shore[1],q.shore[2],q.shore[1],q.shore[2])
    show(q.shore[1],q.shore[2])
    kit.spawn('norse_horse',q.shore[1],q.shore[2],1,{r=1,t=300,on='norse_lake'})
  end
  rune('weald',132,358) rune('fen',264,349)
  kit.late('norse, reeds',131,355,132,356)
  kit.person('norse_reed','weaver',131,355,{name='Marit Reedhand',title='who cuts reeds',roam=2})
end

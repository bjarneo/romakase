-- The five levels of The Winterway. The road goes from the copper door in Copper Pass to the ice door in Frostmark.
-- On each level the hero comes from the west, and the road goes to the east. x goes to the right and down on the screen, y to the left and down.
-- places.winterway gets the places that the rules need.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local ROCK,GROUND,POOL=0,1,2
local plans={}

local function round(b,cx,cy,rx,ry,v,rough)
  for y=floor(cy-ry-2),floor(cy+ry+2) do for x=floor(cx-rx-2),floor(cx+rx+2) do
    local k=1+(b.noise(x*.4+cx,y*.4+cy)-.5)*(rough or .16)
    if ((x+.5-cx)/rx)^2+((y+.5-cy)/ry)^2<k*k then b.set(x,y,v or GROUND) end
  end end
end
local function rect(b,x0,y0,x1,y1,v) for y=y0,y1 do for x=x0,x1 do b.set(x,y,v or GROUND) end end end
local function camp(b,x,y,rx,ry) b.rooms[#b.rooms+1]={x=x,y=y,rx=rx or 2,ry=ry or 2,kind='camp'} end

-- 1. The Copper Gate. An old mine in the north goes around the gate, and a rift in the south does so too.
function plans.copper(b)
  b.turn=false
  round(b,9,32,5.6,5.4) round(b,22,32,9.4,8) round(b,42,32,10.4,9) b.way({{10,32},{18,32}},6) b.way({{48,32},{56,32}},6) round(b,55.5,32,4.6,4.8)
  -- A wall of rock with a gap of five tiles for the gate.
  rect(b,30,18,32,46,ROCK) rect(b,29,30,33,34)
  -- The mine.
  b.room(11,12,5.4,4.6,'side') b.way({{11,13},{14,20},{18,27}},3.6) b.way({{12,12},{22,11},{31,13},{40,12},{45,18},{45,25}},3.8) b.room(31,7,5,3.6,'camp') b.way({{31,8},{31,13}},4)
  b.room(55,10,4.4,4.6,'side') b.way({{54,11},{48,13},{41,12}},3.4)
  -- The rift.
  b.way({{18,38},{20,48},{30,52},{41,50},{45,39}},4) b.room(8,52,4.4,4.6,'side') b.way({{9,52},{16,51},{22,49}},3.4)
  b.room(56,52,4.4,5,'side') b.way({{55,52},{48,51},{41,50}},3.4)
  round(b,31,50.6,3.6,2,ROCK) b.way({{25,51},{28,55},{35,55},{38,51}},3.4)
  camp(b,42,32,4,4)
  b.up,b.look,b.guard,b.down={7,32},{48,30},{54,33},{56,31}
  b.far,b.passage=6,true
end
-- 2. The Silk Camp lies in a ring around a pillar of rock. The Silk Matron sits in the north.
function plans.silk(b)
  b.turn=false
  round(b,32,33,19,16) round(b,32,33,7.6,6,ROCK,.3)
  round(b,8.5,33,5,5) b.way({{9,33},{16,33}},6) round(b,56,34,4.6,4.8) b.way({{48,34},{56,34}},6)
  round(b,33,12,9,6.4) b.way({{33,13},{33,22}},8)
  b.room(55,12,4.8,5,'side') b.way({{54,13},{50,19},{45,24}},3.6) b.way({{53,12},{46,10},{40,11}},3.4)
  b.room(10,55,5,4.4,'side') b.way({{11,54},{15,50},{20,43}},3.6)
  b.room(10,12,4.6,4.6,'side') b.way({{11,13},{15,19},{20,23}},3.4)
  b.room(52,54,5,4.4,'camp') b.way({{51,53},{47,49},{43,44}},3.6)
  camp(b,33,12) camp(b,18,40) camp(b,46,40)
  b.up,b.look,b.guard,b.down={7,33},{48,33},{54,35},{56,33}
  b.far,b.passage=6,true
end
-- 3. The Long Bridge. A gorge runs from the waterfall in the north to a ledge in the south.
local WEST,EAST=26,38
function plans.bridge(b)
  b.turn=false
  round(b,17.5,31,11.5,18.6,nil,.12) round(b,47.5,31,11.5,18.6,nil,.12)
  rect(b,20,15,44,48)
  for y=14,49 do
    local w,e=floor(WEST+(b.noise(3.3,y*.21)-.5)*3+.5),floor(EAST+(b.noise(9.7,y*.21)-.5)*3+.5)
    -- The banks beside the bridges are straight.
    if y>17 and y<32 or y>41 and y<48 then w,e=WEST,EAST end
    for x=w,e do b.set(x,y,POOL) end
  end
  round(b,32,54,7.4,4.2,nil,.2) rect(b,28,48,36,50,ROCK) round(b,32,51,5.4,2.4,POOL,.2)
  b.way({{17,47},{21,54},{29,55}},3.6) b.way({{47,47},{43,54},{35,55}},3.6)
  b.bridge({{WEST-1.5,24.5},{EAST+1.5,24.5}},9) b.bridge({{WEST-1.5,44.5},{EAST+1.5,44.5}},3)
  round(b,7,27,4.4,5) b.way({{7,27},{12,27}},6) round(b,57.5,26,3.8,5) b.way({{52,26},{57,26}},6)
  -- The nest of the Deep Eye lies behind the waterfall. A way for one body of three tiles leads there from the east bank.
  for y=2,10 do for x=20,46 do b.set(x,y,ROCK) end end
  round(b,31,6.4,10,3.6,nil,.1) b.way({{40,7},{45,9},{48,14},{49,19}},3.6)
  b.rooms[#b.rooms+1]={x=31,y=6,rx=5,ry=3,kind='camp'}
  b.room(7,51,4.4,5,'side') b.way({{8,50},{10,46},{14,42}},3.4)
  b.room(57,50,4,5,'side') b.way({{56,49},{54,45},{51,42}},3.4)
  b.room(9,9,4.8,4.4,'side') b.way({{10,10},{13,14},{16,19}},3.4)
  camp(b,14,30) camp(b,50,30) camp(b,32,55)
  b.up,b.look,b.guard,b.down={6,27},{50,24},{56,27},{58,25}
  b.far,b.passage=6,true
end
-- 4. The Coil Camp. Warm water stands in its middle, and a bridge crosses it.
function plans.coil(b)
  b.turn=false
  round(b,32,32,19.4,16) round(b,32,33,8.6,5.6,POOL,.24)
  b.bridge({{32.5,26},{32.5,41}},3)
  round(b,8.5,32,5,5) b.way({{9,32},{16,32}},6) round(b,56,33,4.6,4.8) b.way({{48,33},{56,33}},6)
  round(b,31,11.4,9.6,6) b.way({{32,12},{32,21}},8)
  -- The spirit of the embers lives beside the hot rock in the south.
  b.room(33,56,7,4.2,'side') b.way({{27,55},{22,51},{20,43}},3.6) b.way({{39,55},{44,50},{45,43}},3.6)
  b.room(10,11,4.8,4.6,'side') b.way({{11,12},{15,18},{20,22}},3.4)
  b.room(55,11,4.6,4.8,'side') b.way({{54,12},{49,18},{44,22}},3.4) b.way({{53,11},{46,9},{39,11}},3.4)
  round(b,12,50,2.6,2.2,POOL,.2) round(b,50,48,2.4,2,POOL,.2)
  camp(b,31,11) camp(b,17,38) camp(b,47,38)
  b.up,b.look,b.guard,b.down={7,32},{48,32},{54,34},{56,32}
  b.far,b.passage=6,true
end
-- 5. The Ice Gate. Snow lies on the last part of the road.
function plans.ice(b)
  b.turn=false
  round(b,8.5,31,5,5) b.way({{9,31},{18,31}},6) round(b,22,31,9,9) round(b,43,32,10,9.6) round(b,55.5,33,4.8,5) b.way({{47,33},{55,33}},6)
  rect(b,31,17,33,46,ROCK) rect(b,30,29,34,33)
  round(b,42,38,4.6,2.6,POOL,.2) round(b,19,25,3.2,2,POOL,.2)
  b.way({{21,38},{23,48},{33,51},{43,48},{45,39}},4) b.room(33,55,5.4,4,'camp') b.way({{33,54},{33,51}},4.4)
  b.way({{22,23},{25,13},{34,11},{43,15},{44,24}},4) b.room(52,9,4.8,4.4,'side') b.way({{51,10},{46,13},{42,14}},3.4)
  b.room(10,11,4.8,4.8,'side') b.way({{11,12},{18,13},{25,13}},3.4)
  b.room(9,51,4.6,4.8,'side') b.way({{10,50},{16,47},{22,45}},3.4)
  camp(b,43,32,3,3)
  b.up,b.look,b.guard,b.down={7,31},{48,31},{54,34},{56,32}
  b.far,b.passage=6,true
end

return function(kit)
  local places,F,K,D=kit.places,kit.F,kit.K,kit.D
  local q={fall={},gate={},rods={},silk={},coil={},stalls={},guests={}}
  places.winterway=q
  local cave=kit.dungeon{name='The Winterway',title='The road below the mountains',ex=292,ey=96,tier=3,tune='winterway',door='winter_door_c',space=5,path=true,
    doors={{level=5,ex=174,ey=127,door='winter_door_i',path=true}},levels={
    {plan=plans.copper,title='The Copper Gate',tier=2,mobs={},dark={.29,.23,.21},look={floor='cave',wall='winter_copper',rim='cave',cliff='rock',natural=true,pool='gorge',lamp='lamp',cover='boulder',
      decor={'copper_rock','rubble','boulder','crate','rubble','logs','copper_rock','barrel'}}},
    {plan=plans.silk,title='The Silk Camp',mobs={},dark={.24,.21,.31},look={floor='winter_silk',wall='winter_silkwall',rim='winter_silk',cliff='rock',natural=true,pool='gorge',lamp='silk_lamp',cover='stalagmite',
      decor={'silk_spool','silk_bundle','silk_rack','stalagmite','silk_spool','web'}}},
    {plan=plans.bridge,title='The Long Bridge',mobs={},dark={.22,.24,.36},look={floor='gorgestone',wall='gorgewall',rim='gorgestone',cliff='rock',natural=true,pool='gorge',bridge='winter_bridge',lamp='crystal',cover='stalagmite',
      decor={'stalagmite','rubble','bones','boulder','rubble'}}},
    {plan=plans.coil,title='The Coil Camp',mobs={},dark={.33,.23,.18},look={floor='winter_clay',wall='winter_coilwall',rim='winter_clay',natural=true,pool='water',shore='sand',bridge='dock',lamp='coil_fire',cover='coil_stone',
      decor={'coil_basket','coil_warm','coil_basket','coil_warm','rubble'}}},
    {plan=plans.ice,title='The Ice Gate',mobs={},dark={.27,.34,.47},look={floor='frost',wall='frostwall',rim='frost',natural=true,pool='water',shore='ice',lamp='crystal',cover='icespike',
      decor={'icespike','snowrock','frost_rock','icespike','bones','rubble'}}}
  }}
  q.cave=cave.number
  local function tools(l)
    local c=cave.levels[l]
    local t={c=c,x0=c.x0,y0=c.y0}
    function t.at(x,y) return kit.at(c.x0+x,c.y0+y) end
    function t.free(x,y) return kit.free(c.x0+x,c.y0+y) end
    function t.name(x,y) local d=K[kit.things[t.at(x,y)]] return d and d.name end
    function t.place(x,y) return {c.x0+x,c.y0+y} end
    function t.floor(x,y,name,...) local i=t.at(x,y) for _,o in ipairs{...} do if kit.floors[i]==F[o] then kit.floors[i]=F[name] end end end
    function t.clear(x,y) local d=K[kit.things[t.at(x,y)]] if d and not (d.wall or d.use=='enter' or d.use=='chest') then kit.put(c.x0+x,c.y0+y,0) end end
    -- A thing that must stand there. It takes the place of loose decoration.
    function t.must(x,y,name)
      local d=K[kit.things[t.at(x,y)]]
      if d and (d.wall or d.use=='chest' or d.use=='enter') or kit.floors[t.at(x,y)]==0 then error(('No place for %s at %d,%d of level %d.'):format(name,x,y,l),2) end
      kit.put(c.x0+x,c.y0+y,name)
      return t.place(x,y)
    end
    -- A large thing closes the tiles around it too.
    function t.big(x,y,name)
      for b=-2,2 do for a=-2,2 do if a*a+b*b<7 then t.clear(x+a,y+b) end end end
      t.must(x,y,name) for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do if t.free(x+s[1],y+s[2]) then t.must(x+s[1],y+s[2],'blocker') end end
      return t.place(x,y)
    end
    -- A road of w tiles along a line of points.
    function t.road(points,w,name,...)
      for k=1,#points-1 do
        local a,b=points[k],points[k+1]
        local n=max(1,floor(sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)*3))
        for i=0,n do
          local x,y=a[1]+(b[1]-a[1])*i/n,a[2]+(b[2]-a[2])*i/n
          for v=floor(y-w/2),floor(y+w/2) do for u=floor(x-w/2),floor(x+w/2) do
            local d=sqrt((u+.5-x)^2+(v+.5-y)^2)
            if d<w/2 and (d<w/2-.8 or (u*7+v*13)%5>0) then t.floor(u,v,name,...) if d<1.6 and t.free(u,v)==false then local th=K[kit.things[t.at(u,v)]] if th and not th.wall and not th.use then t.clear(u,v) end end end
          end end
        end
      end
    end
    function t.disc(x,y,rx,ry,name,...) for b=floor(y-ry),floor(y+ry) do for a=floor(x-rx),floor(x+rx) do if ((a+.5-x)/rx)^2+((b+.5-y)/ry)^2<=1 then t.floor(a,b,name,...) end end end end
    function t.wipe(x0,y0,x1,y1) for y=y0,y1 do for x=x0,x1 do t.clear(x,y) end end end
    function t.spawn(k,x,y,n,o)
      o=o or {} o.t,o.r=o.t or 600,o.r or 1
      for _,s in ipairs{{0,0},{1,0},{0,1},{-1,0},{0,-1},{1,1},{-1,-1},{1,-1},{-1,1}} do if t.free(x+s[1],y+s[2]) then return kit.spawn(k,c.x0+x+s[1],c.y0+y+s[2],n or 1,o) end end
      error(('%s stands in a wall at %d,%d of level %d.'):format(k,x,y,l),2)
    end
    return t
  end
  -- A gate across the road. x is its column, and y is its middle.
  local function gate(t,x,y,k)
    t.wipe(x-2,y-3,x+3,y+3)
    t.must(x,y-3,'winter_post_'..k) t.must(x,y+3,'winter_post_'..k)
    for v=-2,2 do t.must(x,y+v,(v==0 and 'winter_crest_' or 'winter_beam_')..k) end
    q.gate[#q.gate+1]=t.place(x,y)
  end

  -- 1. The Copper Gate ------------------------------------------------------------------
  local t=tools(1)
  t.road({{7,32},{20,32},{31,32},{44,32},{56,32}},5,'winter_road','cave')
  kit.floors[t.at(31,29)]=F.winter_road kit.floors[t.at(31,35)]=F.winter_road
  kit.put(t.x0+31,t.y0+29,0) kit.put(t.x0+31,t.y0+35,0)
  gate(t,31,32,'c')
  t.must(26,28,'brazier') t.must(26,36,'brazier') t.must(37,28,'brazier') t.must(37,36,'brazier')
  for _,w in ipairs{{29,7},{33,7},{27,9},{35,9},{13,10},{8,14},{56,8},{53,13},{35,55},{28,56}} do t.clear(w[1],w[2]) if t.free(w[1],w[2]) then t.must(w[1],w[2],'copper_rock') end end
  t.spawn('earth_spirit',31,9,1,{t=900,r=0}) t.spawn('earth_spirit',44,20,1,{t=900,r=0}) t.spawn('earth_spirit',40,50,1,{t=900,r=0})

  -- 2. The Silk Camp ---------------------------------------------------------------------
  t=tools(2)
  t.road({{7,33},{17,33},{22,42},{32,44},{42,42},{48,34},{56,34}},4,'winter_road','winter_silk') t.road({{17,33},{22,24},{32,22},{42,24},{48,34}},4,'winter_road','winter_silk') t.road({{33,22},{33,14}},4,'silkfelt','winter_silk')
  t.disc(33.5,11.5,6,4.4,'silkfelt','winter_silk','winter_road')
  t.wipe(27,8,39,16)
  q.silk.seat=t.big(33,9,'silk_throne') q.silk.queen=t.place(33,12) q.silk.level=2
  for _,w in ipairs{{29,10},{37,10},{29,15},{37,15}} do t.must(w[1],w[2],'silk_lamp') end
  q.silk.flags={t.must(27,13,'winter_flag_silk'),t.must(39,13,'winter_flag_silk')}
  for _,w in ipairs{{20,26},{44,26},{19,40},{26,46},{45,40},{39,46}} do t.big(w[1],w[2],'silk_tent') end
  for _,w in ipairs{{15,28},{49,28},{31,48},{16,43},{48,44}} do t.clear(w[1],w[2]) if t.free(w[1],w[2]) then t.must(w[1],w[2],'silk_rack') end end
  -- Webs close the way of the enemy, but not all of it.
  for _,w in ipairs{{51,31},{51,32},{51,36},{51,37},{14,30},{14,31},{14,35},{14,36}} do t.clear(w[1],w[2]) if t.free(w[1],w[2]) then t.must(w[1],w[2],'silk_web') end end
  q.silk.trade,q.silk.heal=t.place(24,45),t.place(41,45)
  t.spawn('spider',10,54,2) t.spawn('widow',54,12,1,{t=900}) t.spawn('spiderling',52,54,4)

  -- 3. The Long Bridge -------------------------------------------------------------------------
  t=tools(3)
  t.road({{6,27},{14,26},{25,24.5}},5,'winter_road','gorgestone') t.road({{39,24.5},{50,25},{58,26}},5,'winter_road','gorgestone')
  t.wipe(22,18,42,30)
  local bridge=F.winter_bridge
  for y=1,62 do for x=1,62 do if kit.floors[t.at(x,y)]==bridge and y<32 and (y==20 or y==28) then t.must(x,y,'winter_rail') end end end
  q.bridge={t.x0+32,t.y0+24} q.flag=t.place(32,21)
  q.west,q.east=t.place(23,24),t.place(41,24)
  -- The stalls of the market, and the places of its guests.
  for _,w in ipairs{{28,21},{36,21},{28,27},{36,27}} do q.stalls[#q.stalls+1]=t.place(w[1],w[2]) end
  for _,w in ipairs{{28,22},{36,22},{28,26},{36,26},{32,25},{30,24},{34,24}} do q.guests[#q.guests+1]=t.place(w[1],w[2]) end
  -- The waterfall comes out of the wall above the gorge.
  for x=29,35 do
    for y=14,17 do if kit.floors[t.at(x,y)]==0 and kit.things[t.at(x,y)]==0 then kit.put(t.x0+x,t.y0+y,x==29 and 'winter_fall_l' or x==35 and 'winter_fall_r' or 'winter_fall') q.fall[#q.fall+1]=t.place(x,y) break end end
  end
  -- The nest of the Deep Eye. Pillars stop its gaze.
  t.wipe(21,3,42,10)
  q.nest=t.must(25,6,'winter_nest')
  for _,w in ipairs{{29,4},{29,8},{34,6},{38,4},{37,9}} do if t.free(w[1],w[2]) then t.must(w[1],w[2],'winter_column') end end
  t.spawn('deep_eye',27,6,1,{t=1200,r=0}) t.spawn('deep_eye',32,8,1,{t=1200,r=0}) t.spawn('deep_eye',35,4,1,{t=1200,r=0})
  -- The ledge of the Storm Spirit.
  for _,w in ipairs{{27,54},{32,57},{37,54}} do t.clear(w[1],w[2]) q.rods[#q.rods+1]=t.must(w[1],w[2],'winter_rod') end
  t.spawn('storm_spirit',32,55,1,{t=900,r=0})
  t.must(20,18,'winter_flag_silk') t.must(20,31,'winter_flag_silk') t.must(44,18,'winter_flag_coil') t.must(44,31,'winter_flag_coil')

  -- 4. The Coil Camp ------------------------------------------------------------------------------
  t=tools(4)
  t.road({{7,32},{16,32},{21,42},{32,44},{43,42},{48,33},{56,33}},4,'winter_road','winter_clay') t.road({{16,32},{21,23},{32,21},{43,23},{48,33}},4,'winter_road','winter_clay')
  t.road({{32,21},{32,14}},4,'winter_scale','winter_clay') t.disc(31.5,11,6.6,4.6,'winter_scale','winter_clay','winter_road')
  t.wipe(25,8,38,15)
  q.coil.seat=t.big(31,9,'coil_throne') q.coil.queen=t.place(31,12) q.coil.level=4
  for _,w in ipairs{{27,10},{36,10},{27,14},{36,14}} do t.must(w[1],w[2],'coil_fire') end
  q.coil.flags={t.must(25,12,'winter_flag_coil'),t.must(38,12,'winter_flag_coil')}
  for _,w in ipairs{{19,25},{44,25},{18,39},{25,46},{46,39},{39,46}} do t.big(w[1],w[2],'coil_house') end
  for _,w in ipairs{{14,28},{50,29},{31,47},{15,42},{49,43}} do t.clear(w[1],w[2]) if t.free(w[1],w[2]) then t.must(w[1],w[2],'coil_stone') end end
  q.coil.trade,q.coil.heal=t.place(23,44),t.place(41,44)
  for _,w in ipairs{{29,55},{37,55},{33,58},{31,57},{36,58}} do t.clear(w[1],w[2]) if t.free(w[1],w[2]) then t.must(w[1],w[2],'coil_warm') end end
  t.spawn('ember_spirit',33,56,1,{t=900,r=0}) t.spawn('ember_spirit',46,49,1,{t=900,r=0})

  -- 5. The Ice Gate ----------------------------------------------------------------------------------
  t=tools(5)
  t.road({{7,31},{20,31},{32,31},{44,32},{56,33}},5,'winter_road','frost')
  kit.floors[t.at(32,28)]=F.winter_road kit.floors[t.at(32,34)]=F.winter_road
  kit.put(t.x0+32,t.y0+28,0) kit.put(t.x0+32,t.y0+34,0)
  gate(t,32,31,'i')
  t.must(27,27,'brazier') t.must(27,35,'brazier') t.must(38,27,'brazier') t.must(38,34,'brazier')
  for _,w in ipairs{{30,54},{36,54},{44,17},{24,16},{43,46}} do t.clear(w[1],w[2]) if t.free(w[1],w[2]) then t.must(w[1],w[2],'brazier') end end
  t.spawn('ice_spirit',33,55,1,{t=900,r=0}) t.spawn('ice_spirit',34,11,1,{t=900,r=0}) t.spawn('ice_spirit',41,48,1,{t=900,r=0})

  -- The places of the war: where each people comes in and where it holds. The silk people come from the west and the coil people from the east.
  q.levels={}
  for l=1,5 do local c=cave.levels[l] q.levels[l]={c.x0,c.y0,west={c.up[1]+2,c.up[2]+1},east={c.down[1]-2,c.down[2]+1}} end

  -- The people. on names the test that tells when a person is there, and winter marks a person of this pack.
  local function person(role,look,p,name,title,on)
    local w=kit.person(role,look,p[1],p[2],{name=name,title=title,roam=1})
    w.on,w.winter=on or role,true
    return w
  end
  person('winter_silk','silk_drone',q.silk.trade,'Tikri','the thread seller') person('winter_silk_heal','silk_drone',q.silk.heal,'Old Needle','who sews wounds','winter_silk')
  person('winter_coil','coil_seer',q.coil.trade,'Hessik','the skin seller') person('winter_coil_heal','coil_seer',q.coil.heal,'Sulia','who knows both poisons','winter_coil')
  person('winter_silk_queen','silk_matron',q.silk.queen,'Arrika','the Silk Matron').roam=0 person('winter_coil_queen','coil_mother',q.coil.queen,'Osseth','the Coil Mother').roam=0
  local g=q.guests
  person('winter_silk','silk_drone',g[1],'Pirrik','with the good thread','winter_peace').roam=0 person('winter_coil','coil_spear',g[2],'Vassel','with the warm stones','winter_peace').roam=0
  person('winter_market','farmer',g[3],'Wenna Cartrope','from Copperholt','winter_peace').roam=0 person('winter_market','smith',g[4],'Halvard Icehand','from Whitepike','winter_peace').roam=0
  person('winter_silk_queen','silk_matron',g[6],'Arrika','the Silk Matron','winter_peace').roam=0 person('winter_coil_queen','coil_mother',g[7],'Osseth','the Coil Mother','winter_peace').roam=0
  person('winter_guest','silk_blade',g[5],'Sharrit','who has nothing to guard','winter_peace').roam=4
end

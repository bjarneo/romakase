-- The First Fire: six levels below The Ember Stair. Each level has a plan of its own on the canvas of scripts/thornkeep/levels.lua.
-- The numbers in a plan are tiles of its place of 64 by 64 tiles. places.firstfire gets the places that the rules need.
-- A float is a deck that the rules move: a platform, a stone in the lava, a ferry or a span of light. The map holds all of them in their
-- place, so each check of the map finds a way. The game takes them away when a realm starts, and the rules bring them back.
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local ROCK,GROUND,POOL,BRIDGE=0,1,2,3
return function(kit)
  local places,floors,things,terrain,hf,at,put,F,K,T=kit.places,kit.floors,kit.things,kit.terrain,kit.hf,kit.at,kit.put,kit.F,kit.K,kit.T
  local spawn=kit.spawn
  local q={level={},floats={},captives={},heaps={},vents={},chains={},pillars={},braziers={},camps={},props={}}
  places.firstfire=q
  local function rect(b,x0,y0,x1,y1,v,only) for y=y0,y1 do for x=x0,x1 do if not only or b.get(x,y)==only then b.set(x,y,v or GROUND) end end end end
  local function disc(b,cx,cy,rx,ry,v,only)
    for y=floor(cy-ry),floor(cy+ry)+1 do for x=floor(cx-rx),floor(cx+rx)+1 do
      if ((x+.5-cx)/rx)^2+((y+.5-cy)/ry)^2<=1 and (not only or b.get(x,y)==only) then b.set(x,y,v or GROUND) end
    end end
  end
  local function tube(b,p,r,all)
    for k=1,#p-1 do
      local a,c,d,e=p[max(1,k-1)],p[k],p[k+1],p[min(#p,k+2)]
      local n=max(2,floor(sqrt((d[1]-c[1])^2+(d[2]-c[2])^2)*3))
      for i=0,n do
        local t=i/n
        local function mix(a,c,d,e) return .5*(2*c+(d-a)*t+(2*a-5*c+4*d-e)*t*t+(3*c-a-3*d+e)*t*t*t) end
        disc(b,mix(a[1],c[1],d[1],e[1]),mix(a[2],c[2],d[2],e[2]),r,r,GROUND,not all and ROCK or nil)
      end
    end
  end
  local function room(b,x,y,rx,ry,kind,round) if round then disc(b,x,y,rx,ry,GROUND,ROCK) else rect(b,x-rx,y-ry,x+rx,y+ry,GROUND,ROCK) end b.rooms[#b.rooms+1]={x=floor(x),y=floor(y),rx=rx,ry=ry,kind=kind} end
  -- A float covers the tiles from x to x+w-1 and from y to y+h-1 of the level l. The plan holds a bridge there.
  local function float(l,name,x,y,w,h,o) o=o or {} o.l,o.name,o.x,o.y,o.w,o.h=l,name,x,y,w or 3,h or 3 q.floats[#q.floats+1]=o return o end

  -- 1. The Ash Gate. A plain of ash lies in front of a wall of black glass. The gate has a wheel on its other side, and a breach in the
  -- west leads there. The court behind the wall ends at a balcony above the chains.
  local GX,GY=33,29           -- The first tile of the gate, and the row where it stands.
  local function gate(b)
    b.turn=false
    disc(b,30,46,25,13.4) disc(b,13,50,9,8.4) disc(b,47,44,11,9)
    -- The road to the gate, and the gate itself: five tiles wide.
    rect(b,GX,22,GX+4,36)
    rect(b,15,11,50,25)
    -- The breach.
    tube(b,{{10,45},{6.5,39},{8,32},{6.5,25},{10,18},{16,16}},2.6)
    disc(b,7.5,30,3.6,3.4)
    room(b,56,46,4,4,'side') rect(b,50,45,53,47)
    room(b,8,10,4,4,'side') rect(b,9,14,11,18)
    -- The guard room in the tower beside the gate. Its door looks into the court.
    room(b,24,32,3,2,'way') rect(b,23,25,25,30)
    -- The balcony.
    rect(b,48,5,58,24,POOL,ROCK) rect(b,50,14,53,20,GROUND)
    b.up,b.down={12,54},{51,17}
    b.look,b.guard={43,20},{47,17}
    b.rooms[#b.rooms+1]={x=26,y=44,rx=3,ry=3,kind='camp'} b.rooms[#b.rooms+1]={x=42,y=49,rx=3,ry=3,kind='camp'} b.rooms[#b.rooms+1]={x=22,y=18,rx=3,ry=3,kind='camp'}
    b.far,b.passage=5,true
  end

  -- 2. The Chain Works. Four isles of iron in a gorge. Bridges lead from the first isle to the two wheels, and platforms lead on to the hub.
  local function works(b)
    b.turn=false
    rect(b,4,8,56,55,POOL)
    rect(b,4,26,14,38)                       -- The landing.
    rect(b,22,5,40,14) rect(b,22,50,40,59)   -- The two wheel yards.
    rect(b,26,26,40,38)                      -- The hub.
    rect(b,48,24,59,41)                      -- The far landing.
    -- The far side of each yard touches the rock, so a chest has a wall behind it.
    room(b,37,7,2,2,'side') room(b,37,57,2,2,'side') room(b,57,38,2,2,'side')
    b.bridge({{9,28},{9,10},{24,10}},3) b.bridge({{9,36},{9,54},{24,54}},3)
    b.bridge({{31,12},{31,28}},3) b.bridge({{31,36},{31,52}},3)
    b.bridge({{38,32},{50,32}},5)
    b.up,b.down={7,32},{55,29}
    b.look,b.guard={46,33},{52,31}
    b.rooms[#b.rooms+1]={x=27,y=9,rx=2,ry=2,kind='way'} b.rooms[#b.rooms+1]={x=27,y=55,rx=2,ry=2,kind='way'}
    b.far,b.passage=6,true
  end

  -- 3. The Dark Gallery. A hall with four bowls of fire stands in the middle. Three galleries end at the doors to the other deep caves. A
  -- gorge parts the hall from the stair down, and three spans cross it.
  local function gallery(b)
    b.turn=false
    rect(b,22,22,42,41)                      -- The hall.
    rect(b,4,43,18,57)                       -- The entry.
    rect(b,11,30,14,44) rect(b,14,30,23,33)  -- The way into the hall, and the second way.
    rect(b,18,49,30,52) rect(b,27,41,30,52)
    rect(b,8,8,56,12)                        -- The long gallery in the north.
    rect(b,24,12,27,22) rect(b,37,12,40,22)
    rect(b,11,12,14,31)
    -- The three doors stand in the back walls: at x 10, 31 and 52.
    rect(b,8,4,14,8) rect(b,29,4,35,8) rect(b,50,4,56,8)
    room(b,54,20,3,3,'side') rect(b,53,12,55,17)
    room(b,5,24,2,3,'side') rect(b,7,23,11,25)
    -- The gorge and the bridge of light.
    rect(b,43,24,59,58,POOL,ROCK) rect(b,37,52,42,58,POOL,ROCK)
    rect(b,52,34,60,46)
    b.bridge({{41,37},{54,37}},3) b.bridge({{34,55},{57,55},{57,44}},3)
    rect(b,30,49,36,57,GROUND,ROCK)
    b.up,b.down={9,53},{57,38}
    b.look,b.guard={49,37},{55,40}
    b.rooms[#b.rooms+1]={x=32,y=31,rx=5,ry=5,kind='way'}
    b.far,b.passage=6,true
  end

  -- 4. The Lake of Fire. Two rows of stones and a ferry of bone lead over the lava, from isle to isle.
  local function lake(b)
    b.turn=false
    disc(b,33,32,27,25,POOL) disc(b,50,18,9.5,8.6,POOL,ROCK) disc(b,15,18,8.6,8,POOL,ROCK)
    disc(b,9,32,7.4,12)
    disc(b,33,14,6.4,5) disc(b,33,47,7.4,5.4) disc(b,56,33,5.6,12) disc(b,52,43,6,5)
    disc(b,33.5,31,4.4,4)
    room(b,33,5,4,3.4,'side',true) tube(b,{{33,6},{33,12}},1.8,true)
    room(b,33,58,4.4,3.6,'side',true) tube(b,{{33,57},{33,51}},1.8,true)
    room(b,57,53,3.6,4,'side',true) tube(b,{{57,52},{56,46},{56,42}},1.8,true)
    q.wet={} for i=0,64*64-1 do q.wet[i]=b.get(i%64,floor(i/64))==POOL end
    b.bridge({{12,25},{12,14},{30,14}},3) b.bridge({{36,14},{54,14},{54,25}},3)
    b.bridge({{11,42},{28,42},{28,47}},3) b.bridge({{38,47},{49,47}},3)
    b.bridge({{33,17},{33,29}},3) b.bridge({{33,33},{33,44}},3)
    b.up,b.down={6,30},{58,33}
    b.look,b.guard={53,42},{55,37}
    b.rooms[#b.rooms+1]={x=33,y=46,rx=3,ry=2,kind='camp'}
    b.far,b.passage=6,true
  end

  -- 5. The Hall of Wings. Pillars stand in a gorge. Two bridges go around the hall, and ledges without a bridge wait for a rider.
  local function wings(b)
    b.turn=false
    disc(b,32,32,28,26,POOL) rect(b,5,11,59,53,POOL,ROCK)
    rect(b,3,27,10,38) rect(b,54,26,60,38)
    rect(b,28,3,38,15) rect(b,28,49,38,60)
    disc(b,18.5,14.5,4,3.6) disc(b,46.5,49.5,4,3.6) disc(b,46.5,14.5,4,3.6) disc(b,18.5,49.5,4,3.6)
    b.bridge({{8,28},{8,14},{17,14}},3) b.bridge({{20,14},{30,14}},3) b.bridge({{36,14},{45,14}},3) b.bridge({{48,14},{57,14},{57,28}},3)
    b.bridge({{8,36},{8,50},{17,50}},3) b.bridge({{20,50},{30,50}},3) b.bridge({{36,50},{45,50}},3) b.bridge({{48,50},{57,50},{57,36}},3)
    -- The ledge of the steed in the middle.
    rect(b,29,29,35,35) b.bridge({{9,32},{31,32}},3)
    b.rooms[#b.rooms+1]={x=33,y=5,rx=3,ry=2,kind='side'} b.rooms[#b.rooms+1]={x=33,y=58,rx=3,ry=2,kind='side'}
    b.up,b.down={5,31},{58,31}
    b.look,b.guard={57,23},{56,29}
    b.far,b.passage=5,true
  end

  -- 6. The Hearth. A round hall with eight pillars. After the fall of Surtar, a stair goes twice around the hall, up to the morning.
  local HX,HY,HR=32,31,13.6
  local IN,OUT=20,26.6
  local function hearth(b)
    b.turn=false
    -- The path starts at the angle of 55 degrees and goes against the clock to 137 degrees. There it changes to the outer ring and goes back.
    -- It ends at 42 degrees, so that the rock beside the entrance has room for a slope.
    local A0,A1,A2=.98,-3.9,.73
    local function soft(v,from,to) v=max(0,min(1,(v-from)/(to-from))) return v*v*(3-2*v) end
    b.lift(function(x,y)
      local u,v=x-HX,y-HY
      local d=sqrt(u*u+v*v)
      local a=atan2(v,u) if a>A0+.35 then a=a-2*pi end
      local low,high=34*max(0,min(1,(A0-a)/(A0-A1))),34+34*max(0,min(1,(a-A1)/(A2-A1)))
      -- No path lies above the foot of the way up.
      high=high+(low-high)*soft(a,A2+.1,A2+.24)
      local h=(low+(high-low)*soft(d,22,24.6))*soft(d,15.2,18)
      if v>10 then h=h*soft(abs(u),8.8,12.4) end
      if abs(u)<16.5 then h=h*(1-soft(v,20.5,24.5)) end
      return h
    end)
    disc(b,HX,HY,HR,HR)
    rect(b,HX-8,HY+17,HX+7,60) rect(b,HX-5,HY+12,HX+4,HY+18)
    for i=0,200 do
      local a=A0+(A1-A0)*i/200
      disc(b,HX+cos(a)*IN,HY+sin(a)*IN,1.9,1.9,GROUND,ROCK)
      a=A2+(A1-A2)*i/200
      disc(b,HX+cos(a)*OUT,HY+sin(a)*OUT,1.9,1.9,GROUND,ROCK)
    end
    -- The door behind the hearth, and the landing between the two rings.
    tube(b,{{HX+cos(A0)*12.6,HY+sin(A0)*12.6},{HX+cos(A0)*20,HY+sin(A0)*20}},1.8)
    tube(b,{{HX+cos(A1)*IN,HY+sin(A1)*IN},{HX+cos(A1)*OUT,HY+sin(A1)*OUT}},1.9)
    room(b,20,58,2,2,'side') rect(b,22,57,25,59) room(b,43,58,2,2,'side') rect(b,39,57,41,59)
    b.up,b.look={31,58},{32,37}
    b.boss,b.guard={29,30},{29,30}
    b.hall={HX,HY,HR} b.vault={HX,HY+21}
    b.far,b.passage=8,true
    q.path={a0=A0,a1=A1,a2=A2,inner=IN,outer=OUT}
  end

  local cinder={'rubble','bones','rubble'}
  local cave=kit.dungeon{name='The First Fire',title='The oldest fire burns below it',below={'The Ember Stair',3},door='ff_gate',tier=5,tune='ff_deep',boss='surtar',bossTime=1800,levels={
    {plan=gate,title='The Ash Gate',look='ash',natural=false,wall='blackglass',ground='ash',patch='rock',pool='gorge',shore='ash',cliff='rock',dark={.36,.24,.26},lamp='ff_lamp',cover=false,decor={'rubble','bones','deadtree','rubble'},features={},rare=19,
      mobs={'cinder_hound'},guard={'bale_guard',1},tier=4},
    {plan=works,title='The Chain Works',look='lava',natural=false,floor='ff_iron',wall='basaltwall',rim=false,pool='gorge',cliff='rock',bridge='ff_grate',dark={.36,.24,.22},lamp='ff_lamp',cover=false,decor={'rubble','crate','barrel'},features={},rare=30,
      mobs={},guard=false,tier=4},
    {plan=gallery,title='The Dark Gallery',look='crypt',natural=false,floor='ff_gallery',wall='blackglass',rim=false,pool='gorge',cliff='rock',bridge='ff_grate',dark={.07,.06,.11},lamp=false,cover=false,decor={'rubble','bones','rubble'},features={},rare=26,
      mobs={},guard=false,tier=5},
    {plan=lake,title='The Lake of Fire',look='lava',bridge='ff_grate',floor='basalt',wall='basaltwall',rim='ash',pool='lava',shore='ash',dark={.42,.22,.18},lamp='ff_lamp',cover=false,decor=cinder,features={{'rubble',n=4}},rare=18,
      mobs={},guard=false,tier=5},
    {plan=wings,title='The Hall of Wings',look='lava',natural=false,floor='ff_gallery',wall='blackglass',rim=false,pool='gorge',cliff='rock',bridge='ff_grate',dark={.34,.26,.3},lamp='ff_lamp',cover=false,decor={'bones','rubble'},features={},rare=22,
      mobs={},guard=false,tier=5},
    {plan=hearth,title='The Hearth',look='lava',natural=false,floor='ff_hearth',wall='blackglass',rim=false,pool='gorge',cliff='rock',dark={.34,.2,.18},lamp=false,cover=false,decor={},features={},
      mobs={},guard=false,tier=5}}}
  q.cave=cave.number
  places.dungeons[cave.number].needs='firstfire_open'   -- The flag of the hero that opens the door.
  q.made=nil
  local lv=cave.levels
  local function on(l,x,y) return lv[l].x0+x,lv[l].y0+y end
  for l,v in ipairs(lv) do q.level[l]={v.x0,v.y0} end
  -- Clear the tiles around a place, so that nothing of the decor stands there.
  local function wipe(l,x0,y0,x1,y1) for y=y0,y1 do for x=x0,x1 do local i=at(on(l,x,y)) local th=things[i] if th>0 and not K[th].wall and K[th].name~='chest' and K[th].use~='enter' then things[i]=0 end end end end
  local function set(l,x,y,name) local a,b=on(l,x,y) assert(floors[at(a,b)]>0 or terrain[at(a,b)]>0,('The %s of level %d needs ground at %d,%d.'):format(name,l,x,y)) wipe(l,x,y,x,y) put(a,b,name) return a,b end

  local function treasure(l,x,y) local a,b=set(l,x,y,'chest') places.chests[#places.chests+1]={x=a,y=b,tier=5} end
  -- Surtar stays away after his fall.
  for _,s in ipairs(places.spawns) do if s.k=='surtar' then s.on='ff_hearth' end end

  -- The stone beside the stair -------------------------------------------------------------------------------
  q.gate={x=cave.row.ex,y=cave.row.ey}
  do
    local best,bx,by=1e9
    for y=q.gate.y-4,q.gate.y+4 do for x=q.gate.x-4,q.gate.x+4 do
      local d=(x-q.gate.x-2)^2+(y-q.gate.y)^2
      local ok=max(abs(x-q.gate.x),abs(y-q.gate.y))>1
      for b=-1,1 do for a=-1,1 do if things[at(x+a,y+b)]>0 and not (x+a==q.gate.x and y+b==q.gate.y) or floors[at(x+a,y+b)]==0 then ok=false end end end
      if ok and d<best then best,bx,by=d,x,y end
    end end
    assert(bx,'No place for the stone of the embers.')
    put(bx,by,'ff_stone') kit.late('The First Fire, stone',bx-1,by-1,bx+1,by+1)
    q.stone={x=bx,y=by}
  end

  -- 1 ------------------------------------------------------------------------------------------------------
  do
    local x,y=on(1,GX,GY) q.port={x=x,y=y,n=5}
    wipe(1,GX-1,20,GX+5,38)
    q.props[#q.props+1]={s='ff_city',x=select(1,on(1,GX-3,GY)),y=select(2,on(1,GX-3,GY))}
    local wx,wy=set(1,GX-2,23,'ff_wheel') q.portWheel={x=wx,y=wy}
    for _,p in ipairs{{21,49},{33,43},{45,47},{38,54},{27,55},{12,20}} do local a,b=set(1,p[1],p[2],'ff_heap') q.heaps[#q.heaps+1]={a,b} end
    -- Fire comes out of the road in turn.
    for i,p in ipairs{{35,35},{33,32},{36,26},{35,22}} do local a,b=on(1,p[1],p[2]) q.vents[#q.vents+1]={x=a,y=b,at=i} set(1,p[1],p[2],'ff_vent') end
    local a,b=set(1,24,33,'ff_camp_cold') q.camps[1]={x=a,y=b}
    q.guardhouse={on(1,24,31)}
    q.balcony={on(1,54,9)}
  end
  -- 2 ------------------------------------------------------------------------------------------------------
  do
    for _,p in ipairs{{26,8,1},{26,55,2}} do local a,b=set(2,p[1],p[2],'ff_wheel') q.wheels=q.wheels or {} q.wheels[p[3]]={x=a,y=b} end
    -- Each platform goes from a yard to the hub and back.
    float(2,'lift1',30,15,3,3,{kind='platform',path={{30,15},{30,23}},wheel=1})
    float(2,'lift2',30,39,3,3,{kind='platform',path={{30,47},{30,39}},wheel=2})
    q.cut={{2,30,15,32,25},{2,30,39,32,49}}
    -- The chains that run over the bridges: from, to, and the place in the rhythm.
    for i,c in ipairs{{4,20,15,20},{12,6,12,14},{4,45,15,45},{12,50,12,58},{43,28,43,37}} do local a,b=on(2,c[1],c[2]) local u,v=on(2,c[3],c[4]) q.chains[i]={a,b,u,v} end
    for _,p in ipairs{{24,7,1},{24,10,1},{27,11,1},{24,53,2},{24,56,2},{27,57,2},{29,29,3},{29,35,3},{37,30,3}} do local a,b=on(2,p[1],p[2]) wipe(2,p[1]-1,p[2]-1,p[1]+1,p[2]+1) q.captives[#q.captives+1]={x=a+.5,y=b+.5,g=p[3]} end
    -- A guard keeps each yard, and the captives of the hub have a daemon beside them.
    for _,p in ipairs{{31,9},{31,55}} do local a,b=on(2,p[1],p[2]) spawn('bale_guard',a,b,1,{t=1200,r=1}) end
    local a,b=on(2,34,33) spawn('gloam_daemon',a,b,1,{t=600,r=1}) a,b=on(2,54,33) spawn('cinder_hound',a,b,2,{t=400,r=2}) a,b=on(2,27,12) spawn('cinder_hound',a,b,1,{t=400,r=1}) a,b=on(2,27,52) spawn('cinder_hound',a,b,1,{t=400,r=1})
    local a,b=set(2,52,38,'ff_camp_cold') q.camps[2]={x=a,y=b}
    wipe(2,28,24,34,28) wipe(2,28,36,34,40) wipe(2,28,12,34,16) wipe(2,28,48,34,52)
    q.hub={on(2,33,32)}
  end
  -- 3 ------------------------------------------------------------------------------------------------------
  do
    local a,b=set(3,12,50,'ff_basket') q.basket={x=a,y=b}
    for i,p in ipairs{{25,25},{39,25},{25,38},{39,38}} do wipe(3,p[1]-1,p[2]-1,p[1]+1,p[2]+1) local a,b=set(3,p[1],p[2],'ff_bowl') q.braziers[i]={x=a,y=b} end
    q.lord={on(3,32,30)}
    spawn('gloam_lord',q.lord[1],q.lord[2],1,{t=1800,r=1,lord=true})
    -- The three doors, and the lamp of each one at the end of the bridge.
    q.doors={}
    for i,x in ipairs{11,32,53} do
      local a,b=on(3,x,6)
      wipe(3,x-3,4,x+3,8)
      q.doors[i]={x=a,y=b-1}
    end
    for i=1,3 do float(3,'span'..i,43+(i-1)*3,36,3,3,{kind='span',n=i}) end
    float(3,'span4',37,54,19,3,{kind='span',n=0}) float(3,'span5',56,47,3,7,{kind='span',n=0})
    q.cut[#q.cut+1]={3,43,36,51,38} q.cut[#q.cut+1]={3,37,47,59,57}
    local a,b=set(3,31,38,'ff_camp_cold') q.camps[3]={x=a,y=b}
    -- What lives in the dark.
    for _,p in ipairs{{'gloamling',19,10,2},{'gloamling',44,10,2},{'gloam_daemon',12,20,1},{'gloam_seer',38,16,1},{'gloamling',29,47,2},{'gloam_daemon',33,56,1}} do local a,b=on(3,p[2],p[3]) spawn(p[1],a,b,p[4],{t=300,r=1}) end
  end
  -- 4 ------------------------------------------------------------------------------------------------------
  do
    -- The stones. Each row is a list of stones of 3 by 3 tiles, and their numbers give the wave.
    local n=0
    local function row(x,y,dx,dy,count,late) for i=0,count-1 do n=n+1 float(4,'stone'..n,x+dx*3*i,y+dy*3*i,3,3,{kind='stone',late=(late or 0)+i}) end end
    row(11,19,0,-1,3) row(14,13,1,0,4,3) row(38,13,1,0,5) row(53,13,0,1,3,5)
    row(32,19,0,1,3) row(32,34,0,1,3)
    row(39,46,1,0,3)
    -- The ferry goes from the south shore to the isle of the priest.
    float(4,'ferry',13,41,3,3,{kind='ferry',path={{13,41},{20,41},{27,42}}})
    q.cut[#q.cut+1]={4,2,2,61,61}
    for _,p in ipairs{{8,24},{33,31},{54,41}} do wipe(4,p[1]-1,p[2]-1,p[1]+1,p[2]+1) end
    local a,b=set(4,10,42,'ff_bell') q.ferryBells={{x=a,y=b}} a,b=set(4,30,43,'ff_bell') q.ferryBells[2]={x=a,y=b}
    a,b=set(4,52,45,'ff_camp_cold') q.camps[4]={x=a,y=b}
    q.priest={on(4,34,48)}
    q.isle={on(4,33,31)}
    spawn('ash_priest',q.priest[1],q.priest[2],1,{t=1500,r=1})
    treasure(4,35,30)
    for _,p in ipairs{{'cinder_hound',10,36,2},{'ember_golem',33,14,1},{'cinder_hound',56,38,2},{'cinder_hound',31,49,2},{'gloam_daemon',36,46,1},{'gloam_daemon',34,31,1}} do local a,b=on(4,p[2],p[3]) spawn(p[1],a,b,p[4],{t=400,r=1}) end
  end
  -- 5 ------------------------------------------------------------------------------------------------------
  do
    -- The bridge to the ledge of the rider broke. A platform goes over the gap, and its wheel stands on the ledge in the north.
    q.cut[#q.cut+1]={5,15,31,26,33}
    float(5,'lift3',15,31,3,3,{kind='platform',path={{15,31},{24,31}},wheel=3})
    do local a,b=set(5,31,7,'ff_wheel') q.wheels[3]={x=a,y=b} wipe(5,30,8,33,10) end
    -- The pillars rise out of the gorge.
    for _,p in ipairs{{24,22},{40,22},{24,42},{40,42},{19,31},{45,31},{32,20},{32,44}} do local a,b=on(5,p[1],p[2]) q.pillars[#q.pillars+1]={a,b} end
    local a,b=set(5,31,31,'ff_perch') q.perch={x=a,y=b}
    a,b=set(5,34,34,'ff_camp_cold') q.camps[5]={x=a,y=b}
    treasure(5,34,30)
    q.nests={{on(5,18,14)},{on(5,46,49)},{on(5,46,14)},{on(5,18,49)}}
    for _,p in ipairs(q.nests) do spawn('balewing_young',p[1],p[2],1,{t=1200,r=1}) end
    a,b=on(5,55,31) spawn('balewing_old',a,b,1,{t=1800,r=1})
  end
  -- 6 ------------------------------------------------------------------------------------------------------
  do
    local cx,cy=on(6,HX,HY)
    q.hearth={x=cx,y=cy,r=HR}
    q.columns={}
    for i=0,7 do
      local a=(i+.5)*pi/4
      local x,y=floor(HX+cos(a)*11),floor(HY+sin(a)*11)
      wipe(6,x-1,y-1,x+1,y+1)
      local u,v=set(6,x,y,'ff_column') q.columns[i+1]={x=u,y=v}
    end
    q.winches={}
    for i,p in ipairs{{HX-10,HY-1},{HX+9,HY-1}} do local a,b=set(6,p[1],p[2],'ff_winch') q.winches[i]={x=a,y=b} end
    q.ballistas={}
    for i,p in ipairs{{HX-6,HY+8},{HX+6,HY+8},{HX-8,HY-8}} do local a,b=set(6,p[1],p[2],'ff_ballista') q.ballistas[i]={x=a,y=b} end
    local a,b=set(6,26,58,'ff_camp_cold') q.camps[6]={x=a,y=b}
    -- The hearth itself stands in the north wall.
    for i=-1,1 do set(6,HX+i,HY-13,'ff_block') end
    q.props[#q.props+1]={s='ff_hearthfire',x=select(1,on(6,HX-1,0)),y=select(2,on(6,0,HY-15))}
    q.fire={on(6,HX,HY-12)}
    q.lift={on(6,floor(HX+cos(q.path.a0)*15.5),floor(HY+sin(q.path.a0)*15.5))}
    q.path.x,q.path.y=cx,cy
    -- The end of the way up, and the door in the hills of Rowanmere.
    local ex,ey=floor(HX+cos(q.path.a2)*OUT),floor(HY+sin(q.path.a2)*OUT)
    wipe(6,ex-1,ey-1,ex+1,ey+1)
    q.top={on(6,ex,ey)}
    local TH=kit.D.things
    -- A slope of plain rock gets a wall too, so that no bare rock stands between the rings.
    for y=2,61 do for x=2,61 do
      local i=at(on(6,x,y))
      if floors[i]==0 and things[i]==0 and (x-HX)^2+(y-HY)^2<31^2 then
        local a,c,d,e=hf[i],hf[i+1],hf[i+kit.D.W],hf[i+kit.D.W+1]
        if max(a,c,d,e)-min(a,c,d,e)>2 then local u,v=on(6,x,y) put(u,v,'wall_blackglass') floors[i],terrain[i]=F.ff_hearth,T.rock end
      end
    end end
    -- The path leaves the fire: first the hot floor, then smooth stone, then earth, and grass and flowers below the open sky.
    for y=2,61 do for x=2,61 do
      local u,v=x+.5-HX,y+.5-HY
      local d=sqrt(u*u+v*v)
      local i=at(on(6,x,y))
      if floors[i]==F.ff_hearth and d>17.4 and d<29 and not (v>9 and abs(u)<9.4) and not (v>23 and abs(u)<17) then
        local a=atan2(v,u) if a>q.path.a0+.35 then a=a-2*pi end
        local walled=things[i]>0 and K[things[i]].wall
        local t=d<23.3 and (q.path.a0-a)/(q.path.a0-q.path.a1)*.5 or .5+(a-q.path.a1)/(q.path.a2-q.path.a1)*.5
        t=t+((x*37+y*57)%11-5)*.006
        if t>.24 then floors[i]=F.ff_gallery end
        if t>.6 and not walled then
          floors[i]=0
          for b=0,1 do for a=0,1 do local j=at(on(6,x+a,y+b)) terrain[j]=t>.74 and T.grass or T.dirt end end
          local r=(x*73+y*151)%17
          if things[i]==0 and t>.7 and t<.985 then
            if r<3 then things[i]=TH.tallgrass.id elseif r==4 then things[i]=TH.flowers.id elseif r==6 then things[i]=TH.fern.id end
          end
        end
      end
    end end
  end

  -- The floats lie on decks that nobody sees. Below them is the pool of the level.
  local W=kit.D.W
  local mine,own,lava={},{},{}
  local function deck(l,x,y)
    local i=at(on(l,x,y))
    if floors[i]~=F.ff_grate or l==4 and not q.wet[y*64+x] then return end
    own[i],lava[i]=true,l==4 mine[#mine+1]=i
    floors[i],things[i]=F.ff_float,0
    for b=0,1 do for a=0,1 do kit.deck[i+a+b*W]=l==4 and 10 or kit.D.RIM end end
  end
  for _,c in ipairs(q.cut) do if c[1]~=4 then for y=c[3],c[5] do for x=c[2],c[4] do deck(c[1],x,y) end end end end
  for _,f in ipairs(q.floats) do if f.l==4 then
    local p=f.path or {{f.x,f.y}}
    for k=1,#p do
      local a,c=p[k],p[k+1] or p[k]
      for n=0,12 do for y=0,f.h-1 do for x=0,f.w-1 do for e=0,1 do deck(4,floor(a[1]+(c[1]-a[1])*n/12+e*.99)+x,floor(a[2]+(c[2]-a[2])*n/12+e*.99)+y) end end end end
    end
  end end
  -- A plank on firm ground is ground.
  for y=2,61 do for x=2,61 do local i=at(on(4,x,y)) if floors[i]==F.ff_grate and not q.wet[y*64+x] then floors[i]=F.basalt end end end
  -- A corner sinks when all four tiles around it are pool or float.
  local function open(i,hot) return own[i] or floors[i]==0 and (hot and terrain[i]==T.lava or not hot and hf[i]==0) end
  for _,i in ipairs(mine) do terrain[i]=lava[i] and T.lava or T.rock end
  local sinks={}
  for _,i in ipairs(mine) do local hot=lava[i] for b=0,1 do for a=0,1 do
    local j=i+a+b*W
    if open(j,hot) and open(j-1,hot) and open(j-W,hot) and open(j-W-1,hot) then sinks[j]=hot and 1 or 0
    elseif hot and not own[j] then sinks[j]=2 end
  end end end
  for j,k in pairs(sinks) do if k==1 then terrain[j],hf[j]=T.lava,7 elseif k==2 then terrain[j]=T.ash else hf[j]=0 end end
  q.cut,q.wet=nil,nil
  q.decks=mine
  return cave,q,on
end

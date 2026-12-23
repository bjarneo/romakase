-- The Wyrm Stair: five levels below the snow of Frostmark. Each level has a plan of its own on the canvas of scripts/thornkeep/levels.lua.
-- The numbers in a plan are tiles of its place of 64 by 64 tiles. places.wyrms gets the places that the rules need.
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local GROUND,POOL=1,2
return function(kit)
  local places,floors,things,terrain,hf,at,put,F,K,T=kit.places,kit.floors,kit.things,kit.terrain,kit.hf,kit.at,kit.put,kit.F,kit.K,kit.T
  local spawn=kit.spawn
  local q={beds={}}
  places.wyrms=q
  -- Smooth ground: a wyrm made it. disc fills an ellipse, and tube goes along a curve with the same width everywhere.
  local function disc(b,cx,cy,rx,ry,v,only)
    for y=floor(cy-ry),floor(cy+ry)+1 do for x=floor(cx-rx),floor(cx+rx)+1 do
      if ((x+.5-cx)/rx)^2+((y+.5-cy)/ry)^2<=1 and (not only or b.get(x,y)==0) then b.set(x,y,v or GROUND) end
    end end
  end
  local function tube(b,p,r)
    for k=1,#p-1 do
      local a,c,d,e=p[max(1,k-1)],p[k],p[k+1],p[min(#p,k+2)]
      local n=max(2,floor(sqrt((d[1]-c[1])^2+(d[2]-c[2])^2)*3))
      for i=0,n do
        local t=i/n
        local function mix(a,c,d,e) return .5*(2*c+(d-a)*t+(2*a-5*c+4*d-e)*t*t+(3*c-a-3*d+e)*t*t*t) end
        disc(b,mix(a[1],c[1],d[1],e[1]),mix(a[2],c[2],d[2],e[2]),r,r,GROUND,true)
      end
    end
  end
  local function room(b,x,y,rx,ry,kind) disc(b,x,y,rx,ry,GROUND,true) b.rooms[#b.rooms+1]={x=floor(x),y=floor(y),rx=rx,ry=ry,kind=kind} end

  -- 1. The hero comes down through the throat of the skull, between the ribs of an old wyrm. The door of ice stands in the north wall of the
  -- first hall. Behind it, two ways go around a dark shaft.
  local function door(b)
    b.turn=false
    tube(b,{{19.5,56},{20,50},{23,44},{26,39}},2.7)
    disc(b,26.5,35,10.4,5.4)
    -- The passage behind the door has three tiles.
    for y=21,30 do for x=25,27 do b.set(x,y,GROUND) end end
    room(b,9,37,4.6,4.2,'side') tube(b,{{9,37},{14,36.5},{19,35.5}},1.8)
    room(b,44,41,4.8,4.4,'side') tube(b,{{44,41},{39,38.5},{34,36.5}},1.8)
    -- A small way joins the east room and the throat.
    tube(b,{{44,44},{38,50},{29,52},{20.5,51}},1.7)
    disc(b,32,13.5,18.5,8.8) disc(b,32,13.6,11.4,2.9,POOL)
    room(b,8.5,20,4,3.8,'side') tube(b,{{8.5,20},{13,17},{17,14}},1.8)
    -- The long way around the door is a crack that an old wyrm left.
    tube(b,{{8.5,36},{5.5,31},{7,26},{8.5,21}},1.7)
    b.up,b.look={19,55},{33,16}
    b.guard,b.down={30,10},{33,7}
    b.rooms[#b.rooms+1]={x=16,y=13,rx=2,ry=2,kind='camp'} b.rooms[#b.rooms+1]={x=47,y=13,rx=2,ry=2,kind='camp'}
    b.far,b.passage=16,true
  end

  -- 2. A ring of smooth tunnels with a cross. Orm goes through the cross, down into the well in the middle.
  local function rim(a,r) return 32+cos(a)*(r+1.4*sin(3*a)),32+sin(a)*(r-1+1.4*sin(3*a+1)) end
  q.bores={}
  local function tunnels(b)
    b.turn=false
    local list={}
    for i=0,48 do local a=i*pi/24 list[#list+1]={rim(a,21.5)} end
    tube(b,list,2.4)
    disc(b,32,32,8.6,8.4) disc(b,32,32,3.3,3.3,POOL)
    -- The bores come out of the rock at the edge of the level. Each one ends at the rim of the well.
    local bores={{{33,3},{31.4,9},{33.4,15},{31.6,21},{32,27.4}},{{61,30},{55,33},{49,30.6},{43,32.6},{36.6,32}},{{31,61},{33,55},{30.6,49},{32.6,43},{32,36.6}},{{3,34},{9,31},{15,33.6},{21,31.4},{27.4,32}}}
    for i,p in ipairs(bores) do tube(b,p,2.4) q.bores[i]=p end
    room(b,55,10,4.4,4.2,'side') tube(b,{{55,10},{51,13.5},{47,17}},1.8)
    room(b,9,54,4.4,4.2,'side') tube(b,{{9,54},{13,50.5},{17,47}},1.8)
    room(b,54,53,4.6,4.4,'side') tube(b,{{54,53},{51,50.5},{47,47}},1.8)
    disc(b,39.5,40.5,4.2,4) tube(b,{{40,41},{44,44.5},{48,48}},1.8)
    b.up,b.down={14,17},{39,38}
    b.look,b.guard={30,28},{36,34}
    b.rooms[#b.rooms+1]={x=50,y=21,rx=2,ry=2,kind='camp'} b.rooms[#b.rooms+1]={x=16,y=48,rx=2,ry=2,kind='camp'}
    b.far,b.passage=12,true
  end

  -- 3. A lake below black ice. The shore goes around it. White ice is thin, and black ice holds.
  local LX,LY=32,31
  local function lakes(b)
    b.turn=false
    b.area(LX,LY,24.5,22.6)
    -- Holes in the ice, and the bay at the last shore.
    b.area(24.5,20.5,2.6,2,POOL) b.area(41,41,2.8,2.2,POOL) b.area(20,40,2.2,2,POOL)
    b.area(47.5,45,4.4,2.7,POOL) b.area(51,41.5,3,3,POOL)
    room(b,36,5.5,5,3.4,'side') room(b,7,53,4.6,4.4,'side') b.way({{7,53},{11,48},{14.5,45}},3.4)
    room(b,58,19,3.6,4.4,'side') b.way({{58,19},{53.5,22}},3.4)
    b.way({{36,6},{34,11}},3.6)
    b.area(12,12,4.6,4.4,GROUND,true) b.way({{12,12},{17,16}},4)
    b.area(55,50,5,4.6,GROUND,true) b.way({{55,50},{54,40},{54,34}},4) b.way({{55,51},{46,51},{40,50}},3.4)
    b.up,b.down={11,12},{56,50}
    b.look,b.guard={45,49},{52,48}
    b.rooms[#b.rooms+1]={x=12,y=30,rx=2,ry=3,kind='camp'} b.rooms[#b.rooms+1]={x=33,y=50,rx=3,ry=2,kind='camp'}
    b.far,b.passage=6,true
  end

  -- 4. A wide cave with the bones of giants. A ship lies on the dry ground, far from each sea.
  local function bones(b)
    b.turn=false
    b.area(18,31,13.4,14) b.area(33,21,15,11.4) b.area(43,38,13.6,13) b.area(28,45,12,8.4)
    -- Rock pillars make the ways, and a rift parts the last part.
    b.area(21.5,20.5,2.4,2.2,0) b.area(31,35,4.4,3.4,0) b.area(15,38,2.2,3,0)
    b.area(47.5,43,6.4,2.5,POOL)
    room(b,8,12,4.8,4.4,'side') b.way({{8,12},{11,17},{13,22}},3.4)
    room(b,54,11,5,4.4,'side') b.way({{54,11},{49,14},{44,17}},3.4)
    room(b,12,56,4.8,4,'side') b.way({{12,56},{17,52},{21,48}},3.4)
    b.area(56,52,4.6,4.4,GROUND,true) b.way({{56,52},{50,50},{44,49}},4) b.way({{56,51},{57,45},{54,39}},4)
    b.area(6.5,30,4,4,GROUND,true)
    b.up,b.down={5,30},{51,50}
    b.look,b.guard={45,40},{47,47}
    b.rooms[#b.rooms+1]={x=33,y=17,rx=3,ry=2,kind='camp'}
    b.far,b.passage=14,true
  end

  -- 5. The Ring Hall. The hero comes out on a gallery and looks down on Orm. Two ramps lead to the ring in the floor.
  local CX,CY,INNER,OUTER,HIGH=32,36,12.4,17.4,12
  local function hall(b)
    b.turn=false
    local ramps={{1,0},{-1,0}}
    local function far(x,y) return sqrt((x-CX)^2+(y-CY)^2) end
    b.lift(function(x,y)
      local d=far(x,y)
      local h=d>INNER and 1 or 0
      for _,s in ipairs(ramps) do
        local along,side=(x-CX)*s[1]+(y-CY)*s[2],abs((x-CX)*s[2]-(y-CY)*s[1])
        if side<=2.6 and along>INNER-4.5 and along<INNER+1.5 then h=max(0,min(1,(along-INNER+4.2)/5)) end
      end
      -- The vault behind the hall lies as deep as the hall.
      if y>CY+INNER-3 and abs(x-CX)<4.6 then h=0 end
      if y>CY+OUTER-.5 then h=0 end
      return h*HIGH
    end)
    disc(b,CX,CY,OUTER,OUTER)
    -- Rock parts the gallery from the way to the vault.
    for y=CY+8,CY+18 do for x=CX-7,CX+6 do if far(x+.5,y+.5)>INNER-.4 then b.set(x,y,0) end end end
    for y=CY+10,CY+19 do for x=CX-2,CX+1 do b.set(x,y,GROUND) end end
    disc(b,CX,CY+21.6,5,4)
    disc(b,31.5,15.6,4.6,4.4)
    room(b,7.5,29,4.2,4.2,'side') tube(b,{{7.5,29},{12,31},{17,33}},1.8)
    room(b,56.5,29,4.2,4.2,'side') tube(b,{{56.5,29},{52,31},{47,33}},1.8)
    room(b,8,48,4,4,'side') tube(b,{{8,48},{12,46},{17.5,43.5}},1.8)
    b.up,b.look={31,14},{31,22}
    b.boss,b.guard={32,30},{32,30}
    b.hall={CX,CY,INNER} b.vault={CX,CY+21}
    b.far=22
  end

  local ice={'icespike','frost_rock','bones','snowrock','icespike'}
  local cave=kit.dungeon{name='The Wyrm Stair',title='No hand cut this stair',ex=175,ey=92,tier=4,door='wyrm_gate',path=true,space=7,ground='snow',tune='wyrm_deep',boss='orm',bossTime=1800,levels={
    {plan=door,title='The Cold Door',look='ice',natural=false,floor='tunnelfloor',wall='tunnelwall',rim='frost',pool='gorge',dark={.24,.32,.46},lamp='wyrm_shard',cover=false,decor=ice,features={},
      mobs={'frost_wolf','bat'},guard={'ice_golem',1},tier=3},
    {plan=tunnels,title='The Tunnels',look='ice',natural=false,floor='tunnelfloor',wall='tunnelwall',rim='frost',pool='gorge',dark={.19,.25,.38},lamp='wyrm_shard',decor={'rubble','bones','icespike','rubble'},features={},rare=22,
      mobs={'bat','frost_wolf'},guard={'ice_golem',2},tier=3},
    {plan=lakes,title='The Black Lake',look='ice',floor='frost',wall='frostwall',rim='tunnelfloor',pool='water',shore='ice',dark={.36,.48,.64},lamp='wyrm_shard',decor=ice,features={{'icespike',n=4}},rope=true,
      mobs={'drowned','bat'},guard={'frost_drake',1}},
    {plan=bones,title='The Bone Field',look='ice',floor='bonefloor',wall='cavewall',rim='flag',pool='gorge',dark={.17,.17,.27},lamp='wyrm_bowl',decor={'bones','rubble','bones','skysilver_rock','boulder','bones'},features={{'bones',n=7}},lampStep=26,
      mobs={'skeleton','wraith'},guard={'wraith',2}},
    {plan=hall,title='The Ring Hall',look='ice',natural=false,floor='ringfloor',wall='tunnelwall',rim='frost',pool='gorge',dark={.26,.32,.45},lamp='wyrm_shard',decor={'icespike','rubble','bones','skysilver_rock'},features={},rope=true,
      mobs={'bat'},guard=false,tier=5}}}
  q.cave=cave.number
  local lv=cave.levels
  local function on(l,x,y) return lv[l].x0+x,lv[l].y0+y end
  q.level={}
  for l,v in ipairs(lv) do q.level[l]={v.x0,v.y0} end

  -- The door of ice stands across the passage. Two bowls stand beside it. The rules close the door until fire burns in both.
  do
    local x,y=on(1,25,30)
    q.door={x=x,y=y,n=3,bowls={{x-3,y+2},{x+5,y+2}}}
    for _,p in ipairs(q.door.bowls) do put(p[1],p[2],'wyrm_bowl_dry') end
  end
  -- The floors of the lake. Black ice makes the ways to the isle, and white ice lies everywhere else.
  do
    local ways={{{13,24},{20,27},{27,30},{32,31}},{{32,31},{38,27.5},{43,24},{47,18}},{{32,31},{33,37},{30,43},{31,50}}}
    local function near(x,y)
      local best=1e9
      for _,w in ipairs(ways) do for k=1,#w-1 do
        local ax,ay,dx,dy=w[k][1],w[k][2],w[k+1][1]-w[k][1],w[k+1][2]-w[k][2]
        local u=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy)))
        best=min(best,(x-ax-dx*u)^2+(y-ay-dy*u)^2)
      end end
      return sqrt(best)
    end
    local x0,y0=on(3,0,0)
    q.lake={x=x0+LX,y=y0+LY,rx=19,ry=17}
    for y=2,61 do for x=2,61 do
      local i=at(x0+x,y0+y)
      local d=sqrt(((x+.5-LX)/19)^2+((y+.5-LY)/17)^2)+(kit.fbm(x/5,y/5,77)-.5)*.14
      local isle=sqrt(((x+.5-32.7)/5.6)^2+((y+.5-31.9)/5)^2)
      if floors[i]>0 and d<1 and isle>1 then
        floors[i]=near(x+.5,y+.5)<1.75+(kit.fbm(x/3,y/3,79)-.5)*.8 and F.blackice or F.whiteice
        -- Nothing solid stands on the ice, and there is water below it.
        if things[i]>0 and K[things[i]].name~='chest' then things[i]=0 end
        for b=0,1 do for a=0,1 do terrain[at(x0+x+a,y0+y+b)]=T.water end end
      end
    end end
  end
  -- The first skysilver of the cave grows in two side rooms of the lake.
  for _,p in ipairs{{61,18},{3,51}} do
    local x,y=on(3,p[1],p[2])
    assert(floors[at(x,y)]>0 and things[at(x,y)]==0,'A rock of the lake needs free ground.')
    put(x,y,'skysilver_rock')
  end
  -- The picture in the floor of The Ring Hall. Its parts need places that 4 divides.
  do
    local cx,cy=on(5,CX,CY)
    assert(cx%4==0 and cy%4==0,'The ring needs a centre that 4 divides.')
    q.ring={x=cx,y=cy,r=INNER}
    for y=-8,7 do for x=-8,7 do if sqrt((x+.5)^2+(y+.5)^2)<7.98 then
      local i=at(cx+x,cy+y)
      floors[i]=F['ringfloor'..(floor((y+8)/4)*4+floor((x+8)/4)+1)] things[i]=0
    end end end
  end
  q.made=cave
end

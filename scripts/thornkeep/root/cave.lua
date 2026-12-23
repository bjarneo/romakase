-- The Hollow Root: three levels below the great linden. Each level has a plan of its own on the canvas of scripts/thornkeep/levels.lua.
-- The numbers in a plan are tiles of its place of 64 by 64 tiles. places.root gets the places that the rules need.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local GROUND,POOL=1,2
return function(kit)
  local places,floors,things,terrain,at,put,F,K,T=kit.places,kit.floors,kit.things,kit.terrain,kit.at,kit.put,kit.F,kit.K,kit.T
  local keepout=kit.keepout
  local q={}
  places.root=q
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
        local function m(a,c,d,e) return .5*(2*c+(d-a)*t+(2*a-5*c+4*d-e)*t*t+(3*c-a-3*d+e)*t*t*t) end
        disc(b,m(a[1],c[1],d[1],e[1]),m(a[2],c[2],d[2],e[2]),r,r,GROUND,true)
      end
    end
  end
  local function room(b,x,y,rx,ry,kind) disc(b,x,y,rx,ry,GROUND,true) b.rooms[#b.rooms+1]={x=floor(x),y=floor(y),rx=rx,ry=ry,kind=kind} end

  -- 1. The Root Cellar: three cellars in a row, and a store in the east. A curtain of roots hangs across each way.
  local function cellar(b)
    b.turn=false
    disc(b,30,10,9,6.4)
    tube(b,{{30,15},{29,20},{31,26}},2.2)
    tube(b,{{36,12},{43,16},{43,22},{39,28}},2.2)
    disc(b,31,33,12,7.6)
    room(b,8.5,31,4.8,4.6,'side') tube(b,{{8.5,31},{14,32},{20,33}},2)
    room(b,54,29,5.4,5,'side') tube(b,{{54,29},{48,31},{42,32.5}},2)
    tube(b,{{33,39},{35,44},{33,50}},2.2)
    tube(b,{{23,37},{19,42},{21,48},{26,53}},2.2)
    disc(b,32,54,10,5.6)
    room(b,11,54,4.8,4.4,'side') tube(b,{{11,54},{17,54.5},{23,54}},2)
    room(b,53,53,4.4,4.2,'side') tube(b,{{53,53},{47,54},{41,54}},2)
    b.up,b.look={29,7},{33,49}
    b.guard,b.down={34,54},{38,55}
    b.far,b.passage=4,true
  end
  -- 2. The Sap Well: a river of sap goes around the isle of the well. The banks lie in the north-west and in the south-east.
  -- Two shallow ways lead from each bank to the isle. They cut the river in two, and a boat of bark goes with each half: the first one to the
  -- south-east, and the second one back.
  local CX,CY=32,32
  local FORDS={math.rad(196),math.rad(248),math.rad(16),math.rad(68)}
  local function well(b)
    b.turn=false
    disc(b,CX,CY,25,24)
    disc(b,CX,CY,16.6,15.8,POOL)
    disc(b,CX,CY,7.4,7)
    -- Rock cuts the outer bank in the north-east and in the south-west.
    disc(b,52,13,7.4,6.6,0) disc(b,12,51,7.4,6.6,0)
    for k=0,14 do
      -- The river stays open below the rock.
      local a=-pi/4+(k-7)*.07
      for _,s in ipairs{0,pi} do disc(b,CX+cos(a+s)*12.4,CY+sin(a+s)*11.6,3.4,3.2,POOL) end
    end
    room(b,8,14,4.4,4.2,'side') tube(b,{{8,14},{12,16},{15,19}},1.9)
    room(b,56,50,4.4,4.2,'side') tube(b,{{56,50},{52,48},{49,45}},1.9)
    room(b,18,6.5,4.4,3.6,'side') tube(b,{{18,6.5},{20,10},{22,13}},1.9)
    -- The shallow ways are three tiles wide.
    for _,a in ipairs(FORDS) do for i=0,40 do local d=5.5+i/40*12.6 disc(b,CX+cos(a)*d,CY+sin(a)*d,1.75,1.75) end end
    b.up,b.look={14,24},{42,47}
    b.guard,b.down={46,45},{44,49}
    b.rooms[#b.rooms+1]={x=20,y=13,rx=2,ry=2,kind='camp'} b.rooms[#b.rooms+1]={x=51,y=35,rx=2,ry=2,kind='camp'} b.rooms[#b.rooms+1]={x=43,y=51,rx=2,ry=2,kind='camp'}
    b.far,b.passage=4,true
  end
  -- 3. The Eaten Hall: a field of holes, a bent way, and the hall of Nidhogg. The great root stands in its north corner.
  local HX,HY,HR=28,40,13.6
  local function hall(b)
    b.turn=false
    disc(b,38,12,20,8.6)
    -- Holes in the wood. The ways between them are at least three tiles wide.
    for _,p in ipairs{{47,9,2.6,2},{39,14.4,2.8,2},{31,8.6,2.8,2.1},{27,15.4,2.2,1.8},{48,16,2.4,1.7}} do disc(b,p[1],p[2],p[3],p[4],POOL) end
    room(b,9,12,4.8,4.2,'side') tube(b,{{9,12},{14,12},{19,12}},2)
    room(b,58,25,3.8,4.2,'side') tube(b,{{58,25},{56,20},{53,16}},2)
    tube(b,{{44,19},{49,25},{49.5,32},{45,38},{39,41}},2.4)
    tube(b,{{33,18},{35,23},{33,29}},2.3)
    disc(b,HX,HY,HR,HR)
    b.up,b.look={56,11},{29,41}
    b.boss,b.guard={25,37},{25,37}
    b.hall={HX,HY,HR} b.vault={HX+2,HY+11}
    b.rooms[#b.rooms+1]={x=35,y=11,rx=2,ry=2,kind='way'}
    b.far,b.passage=3,true
  end

  local cellarThings={'root_shelf','barrel','crate','fern','redcap','root_shelf','fern','moonbell'}
  local dead={'dead_root','dead_chip','bones','dead_chip','dead_root','dead_chip'}
  local cave=kit.dungeon{name='The Hollow Root',title='Something eats, far below the linden',ex=50,ey=53,tier=4,door=false,tune='root_deep',boss='nidhogg',bossTime=1800,levels={
    {plan=cellar,title='The Root Cellar',look='roots',ground=false,patch=false,floor='rootfloor',wall='rootwall',rim='rootfloor',pool='murk',dark={.14,.135,.12},lamp=false,decor=cellarThings,features={},rare=17,
      mobs={'rat','spider'},guard={'blight_beetle',1},tier=2},
    {plan=well,title='The Sap Well',look='roots',ground=false,patch=false,floor='rootfloor',wall='sapwall',rim='rootfloor',pool='sap',shore='rootsoil',dark={.33,.24,.13},lamp='sap_root',decor={'sap_drop','fern','sap_drop','redcap','sap_drop'},features={{'sap_drop',n=6}},rare=13,lampStep=11,
      mobs={'blight_beetle','spider'},guard={'blight_beetle',2},tier=3},
    {plan=hall,title='The Eaten Hall',look='roots',ground=false,patch=false,natural=true,floor='deadwood',wall='deadwall',rim='gnawed',pool='gorge',dark={.25,.26,.33},lamp='dead_fungus',cover=false,decor=dead,features={{'dead_chip',n=8}},rare=12,lampStep=13,rope=1,tune='root_still',
      mobs={},guard=false,tier=4}}}
  q.cave=cave.number
  cave.row.secret='root_door'
  local lv=cave.levels
  local function on(l,x,y) return lv[l].x0+x,lv[l].y0+y end
  q.level={}
  for l,v in ipairs(lv) do q.level[l]={v.x0,v.y0} end
  local function thing(x,y) local t=things[at(x,y)] return t>0 and K[t].name end
  local function clear(x,y) if thing(x,y) and thing(x,y)~='chest' and thing(x,y)~='up' and thing(x,y)~='down' then things[at(x,y)]=0 end end
  local function open(x,y) return floors[at(x,y)]>0 and not (thing(x,y) or ''):find '^wall_' end

  -- The curtains. A row of tiles from wall to wall, one mushroom on each side, and free ground beside them.
  -- A curtain has the tiles, the middle, and the axis that a body goes through it: 'y' for a way to the south.
  q.curtains,q.caps={},{}
  local function curtain(x,y,axis,caps)
    local l,m=lv[1],{}
    local cx,cy=on(1,x,y)
    assert(open(cx,cy),'A curtain needs an open way.')
    local dx,dy=axis=='y' and 1 or 0,axis=='y' and 0 or 1
    for s=-1,1,2 do local k=s>0 and 0 or -1 while open(cx+dx*k,cy+dy*k) and abs(k)<8 do m[#m+1]={cx+dx*k,cy+dy*k} k=k+s end end
    assert(#m<=9,'A curtain is too wide.')
    table.sort(m,function(a,b) return a[1]+a[2]<b[1]+b[2] end)
    local sx,sy=0,0
    for _,p in ipairs(m) do
      sx,sy=sx+p[1]+.5,sy+p[2]+.5
      for k=-2,2 do clear(p[1]+dy*k,p[2]+dx*k) keepout[at(p[1]+dy*k,p[2]+dx*k)]=2 end
    end
    local c={x=sx/#m,y=sy/#m,axis=axis,tiles=m}
    q.curtains[#q.curtains+1]=c
    -- A mushroom stands beside the way, close to the wall, so nobody has to carry a lamp.
    for _,s in ipairs(caps) do
      local best,bx,by=1e9
      for b=-3,3 do for a=-3,3 do
        local u,v=floor(c.x)+a,floor(c.y)+b
        local along=axis=='y' and (v+.5-c.y)*s or (u+.5-c.x)*s
        local side=axis=='y' and abs(u+.5-c.x) or abs(v+.5-c.y)
        if along>.9 and along<3.2 and open(u,v) and not thing(u,v) and (not open(u+dx,v+dy) or not open(u-dx,v-dy)) then
          local d=abs(along-1.6)-side*.2
          if d<best then best,bx,by=d,u,v end
        end
      end end
      assert(bx,'A curtain has no place for its mushroom.')
      put(bx,by,'root_cap') keepout[at(bx,by)]=2
      q.caps[#q.caps+1]={bx,by}
    end
    return c
  end
  curtain(29,20,'y',{-1,1}) curtain(35,45,'y',{-1,1}) curtain(43,19,'y',{-1,1}) curtain(20,43,'y',{-1,1}) curtain(15,32,'x',{1,-1}) curtain(47,31,'x',{-1,1}) curtain(18,54,'x',{1,-1})
  q.curtains[6].store=true
  -- More mushrooms in the dark parts of the cellars.
  for _,p in ipairs{{24,8},{37,13},{23,36},{39,28},{28,57},{40,51}} do
    local x,y=on(1,p[1],p[2])
    if open(x,y) and not thing(x,y) then put(x,y,'root_cap') q.caps[#q.caps+1]={x,y} end
  end
  -- The store of the elves: shelves at the walls, a book on a stand, and the last verse in the first cellar.
  do
    local function shelf(x,y) local a,b=on(1,x,y) if open(a,b) and not thing(a,b) then put(a,b,'root_shelf') keepout[at(a,b)]=2 end end
    for _,p in ipairs{{51,25},{53,24},{55,24},{57,25},{58,27},{50,27},{58,30}} do shelf(p[1],p[2]) end
    local x,y=on(1,54,29) clear(x,y) put(x,y,'root_ledger') keepout[at(x,y)]=2 q.ledger={x,y}
    x,y=on(1,34,8) clear(x,y) put(x,y,'root_song') keepout[at(x,y)]=2 q.song={x,y}
  end

  -- The well: the shallow ways, the spring on the isle, and the docks of the two boats.
  do
    local x0,y0=on(2,0,0)
    q.well={x=x0+CX,y=y0+CY,rx=12.2,ry=11.4}
    q.shallow=0
    local ford={}
    for y=2,61 do for x=2,61 do
      local i=at(x0+x,y0+y)
      local d=sqrt(((x+.5-CX)/17.4)^2+((y+.5-CY)/16.6)^2)
      local isle=sqrt(((x+.5-CX)/7.4)^2+((y+.5-CY)/7)^2)
      if floors[i]>0 and d<1 and isle>.96 then ford[i]=true q.shallow=q.shallow+1 clear(x0+x,y0+y) keepout[i]=2 end
    end end
    -- The edge of a shallow way is sap too, so nobody walks beside it on dry ground.
    for y=2,61 do for x=2,61 do
      local i=at(x0+x,y0+y)
      local d,a=sqrt((x+.5-CX)^2+(y+.5-CY)^2),math.atan2(y+.5-CY,x+.5-CX)
      if floors[i]==0 and terrain[i]>0 and not kit.wetTile(x0+x,y0+y) and d>8 and d<16 then
        for _,f in ipairs(FORDS) do if abs((a-f+pi)%(2*pi)-pi)*d<2.6 then ford[i]=true clear(x0+x,y0+y) keepout[i]=2 end end
      end
    end end
    -- A ring of shallow sap around the spring.
    for y=CY-3,CY+3 do for x=CX-3,CX+3 do local i=at(x0+x,y0+y) if floors[i]>0 and (x-CX)^2+(y-CY)^2<10 then ford[i]=true clear(x0+x,y0+y) keepout[i]=2 end end end
    for y=CY-1,CY do for x=CX-1,CX do put(x0+x,y0+y,'root_block') keepout[at(x0+x,y0+y)]=2 end end
    -- The ground lies on the corners of the tiles. A corner beside the bank stays earth, and a corner beside the river stays deep sap.
    local river={}
    for y=2,61 do for x=2,61 do local i=at(x0+x,y0+y) if floors[i]==0 and not ford[i] and kit.wetTile(x0+x,y0+y) then river[i]=true end end end
    local W=at(0,1)-at(0,0)
    for i in pairs(ford) do floors[i]=0 end
    for y=2,61 do for x=2,61 do
      local i=at(x0+x,y0+y)
      local near,bank,deep
      for _,s in ipairs{0,1,W,W+1} do local j=i-s near,bank,deep=near or ford[j],bank or floors[j]>0,deep or river[j] end
      if near then terrain[i]=bank and T.rootsoil or deep and T.sap or T.sapford end
    end end
    q.spring={x0+CX-1,y0+CY-1}
    -- A dock is open sap beside the bank. The first one lies near the way down, and the second one near the way up on the other side.
    local function dock(ax,ay)
      local best,bx,by=1e9
      for y=6,58 do for x=6,58 do
        local i=at(x0+x,y0+y)
        if floors[i]==0 and terrain[i]==T.sap and terrain[i+1]==T.sap and terrain[at(x0+x,y0+y+1)]==T.sap and terrain[at(x0+x+1,y0+y+1)]==T.sap then
          local d=(x-ax)^2+(y-ay)^2
          if d<best then best,bx,by=d,x0+x+.5,y0+y+.5 end
        end
      end end
      assert(bx,'The well has no place for a boat.')
      return {bx,by}
    end
    q.docks={dock(CX+cos(math.rad(264))*15.4,CY+sin(math.rad(264))*15.4),dock(CX+cos(math.rad(86))*15.4,CY+sin(math.rad(86))*15.4)}
  end

  -- The hall of Nidhogg: the great root, the two basins, the trodden ring, the holes and the walls.
  do
    local cx,cy=on(3,HX,HY)
    local n={x=cx,y=cy,r=HR-.8}
    q.nid=n
    local rx,ry=cx-10,cy-10
    n.root={rx,ry}
    -- The root stands in the wood of the wall, so some of its tiles are closed already.
    local b=require 'more.root'.big.root_great
    for j=b.foot[2],b.foot[4] do for i=b.foot[1],b.foot[3] do
      local x,y=rx+i,ry+j
      if open(x,y) then clear(x,y) keepout[at(x,y)]=2 if not b.free(i,j) then put(x,y,'root_block') end end
    end end
    -- He eats at this place, and he looks to the north corner.
    n.meal={cx-3.6,cy-3.6}
    n.bowls={{cx-8,cy-2},{cx-2,cy-8}}
    for _,p in ipairs(n.bowls) do assert(open(p[1],p[2]),'A basin needs free ground.') clear(p[1],p[2]) put(p[1],p[2],'sap_bowl') keepout[at(p[1],p[2])]=2 end
    for y=-14,14 do for x=-14,14 do
      local i=at(cx+x,cy+y)
      local d=sqrt((x+.5)^2+(y+.5)^2)
      if floors[i]==F.deadwood and d<HR+.4 then
        if d>6.4 and d<8.8 or d<2.2 then floors[i]=F.gnawed end
        if thing(cx+x,cy+y)=='dead_root' or thing(cx+x,cy+y)=='bones' then clear(cx+x,cy+y) end
      end
    end end
    -- Three plans of the walls. Each wall has three tiles, and at least three free tiles lie between two walls.
    n.plans={}
    local function wall(list,a,r,turn)
      local mx,my=cx+cos(a)*r,cy+sin(a)*r
      local t={}
      for k=-1,1 do
        local x,y=floor(mx+cos(turn)*k*1.02),floor(my+sin(turn)*k*1.02)
        local ok=open(x,y) and (not thing(x,y) or thing(x,y)=='dead_chip') and (x+.5-n.meal[1])^2+(y+.5-n.meal[2])^2>11
        for _,p in ipairs(n.bowls) do if max(abs(p[1]-x),abs(p[2]-y))<2 then ok=false end end
        for _,p in ipairs(t) do if p[1]==x and p[2]==y then ok=false end end
        if ok then t[#t+1]={x,y} end
      end
      if #t>=2 then list[#list+1]=t for _,p in ipairs(t) do clear(p[1],p[2]) end end
    end
    for plan=1,3 do
      local l={}
      local off=({.35,.05,.7})[plan]
      for i=0,6 do local a=off+i*2*pi/7 wall(l,a,8.6,a+pi/2+(plan-2)*.5) end
      for i=0,2 do local a=off+.5+i*2*pi/3 wall(l,a,4.6,a+pi/2-(plan-2)*.6) end
      n.plans[plan]=l
      assert(#l>=7,'A plan of the hall has too few walls.')
    end
    -- The places in the hall where he comes out of the ground, and the holes of the field with their grubs.
    q.holes={}
    for _,p in ipairs{{47,9,2.6},{39,14.4,2.8},{31,8.6,2.8},{27,15.4,2.2},{48,16,2.4}} do local x,y=on(3,p[1],p[2]) q.holes[#q.holes+1]={x,y,p[3]} end
    local x,y=on(3,8,11) clear(x,y) put(x,y,'root_nest') keepout[at(x,y)]=2 q.nest={x,y}
  end
end

-- The harbour masters of the five harbours, the news on their piers, and the wreck of the Drowned Queen below the open sea.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local ROCK,GROUND,POOL=0,1,2
local SEA={490,328}                    -- The place of the masts in the open sea.
local plans={}
local function round(b,cx,cy,rx,ry,v,rough)
  for y=floor(cy-ry-2),floor(cy+ry+2) do for x=floor(cx-rx-2),floor(cx+rx+2) do
    local k=1+(b.noise(x*.4+cx,y*.4+cy)-.5)*(rough or .2)
    if ((x+.5-cx)/rx)^2+((y+.5-cy)/ry)^2<k*k then b.set(x,y,v or GROUND) end
  end end
end
local function rect(b,x0,y0,x1,y1,v) for y=y0,y1 do for x=x0,x1 do b.set(x,y,v or GROUND) end end end
local function camp(b,x,y,rx,ry) b.rooms[#b.rooms+1]={x=x,y=y,rx=rx or 2,ry=ry or 2,kind='camp'} end
-- 1. The sand below the wreck. The bow broke off, and the way into the hold leads through it.
function plans.sand(b)
  b.turn=false
  round(b,10,34,6.4,6) round(b,25,32,11,9) round(b,44,31,12,11)
  b.way({{12,34},{20,33}},7) b.way({{32,32},{38,31}},8)
  b.room(13,14,5.4,4.8,'side') b.way({{13,15},{17,21},{22,26}},4)
  b.room(33,54,6,4.6,'side') b.way({{33,53},{29,47},{27,39}},4)
  b.room(53,52,5,4.6,'side') b.way({{52,51},{50,45},{47,40}},4)
  b.room(34,9,5.6,4.2,'camp') b.way({{35,10},{39,15},{42,22}},4) b.way({{29,9},{22,11},{17,13}},3.6)
  -- Pillars of rock with coral break the view.
  round(b,24,35,1.6,1.4,ROCK) round(b,38,38,1.8,1.5,ROCK) round(b,29,26.6,1.4,1.2,ROCK)
  camp(b,26,30) camp(b,40,28)
  b.up,b.look,b.guard,b.down={8,34},{38,31},{45,31},{50,31}
  b.far,b.passage=6,true
end
-- 2. The hold. The hull lies on its keel from the west to the east, and its walls of planks make the rooms.
local WALLS={16,31,46}                 -- The columns of the bulkheads.
plans.WALLS=WALLS
local function half(x) return x<9 and 6.4 or x<46 and 9.6 or max(2,9.6-(x-46)*.62) end
function plans.hold(b)
  b.turn=false
  for x=5,58 do local h=half(x) for y=floor(32-h),floor(32+h) do b.set(x,y,GROUND) end end
  for i,x in ipairs(WALLS) do
    rect(b,x,18,x,46,ROCK)
    -- Each wall has two doors, so nobody can close the way.
    local y,z=({25,27,28})[i],({38,37,36})[i]
    rect(b,x,y-1,x,y+1,GROUND) rect(b,x,z-1,x,z+1,GROUND)
  end
  -- Two cabins on the side of the middle room.
  rect(b,20,30,27,30,ROCK) rect(b,20,34,27,34,ROCK) rect(b,20,30,20,34,ROCK)
  rect(b,35,30,41,30,ROCK) rect(b,35,34,41,34,ROCK) rect(b,41,30,41,34,ROCK)
  local function side(x,y) b.rooms[#b.rooms+1]={x=x,y=y,rx=2,ry=1,kind='side'} end
  side(24,32) side(37,32)
  camp(b,21,37) camp(b,38,37) camp(b,37,26) camp(b,21,26)
  b.up,b.look,b.guard,b.down={8,32},{44,28},{51,29},{55,32}
  b.far,b.passage=6,true
end
plans.SEA=SEA
return function(kit)
  local places,F,K,D=kit.places,kit.F,kit.K,kit.D
  local q={sea=SEA}
  places.sails=q
  -- The masts stand in the sea, so a hull goes around them.
  kit.put(SEA[1],SEA[2],'sea_mast')
  kit.keepout[kit.at(SEA[1],SEA[2])]=2
  kit.skip(SEA[1],SEA[2]+3,'the hero dives from a ship')
  kit.late('Masts of the Drowned Queen',SEA[1]-2,SEA[2]-2,SEA[1]+3,SEA[2]+3)
  local cave=kit.dungeon{name='Wreck of the Drowned Queen',title='Three masts stand out of the open sea',tier=4,ex=SEA[1],ey=SEA[2],door=false,boss='drowned_purser',bossTime=3840,tune='sails_wreck',dark={.13,.26,.42},levels={
    {plan=plans.sand,title='The Sand below the Masts',mobs={'wreck_sailor'},guard=false,dark={.13,.27,.47},look={ground='sand',patch='mud',floor=false,wall='reefwall',natural=true,rim='sand',pool='waterpool',lamp='sea_shell',cover='sea_coral',
      decor={'sea_coral','sea_weed','sea_weed','sea_coral','boulder','bones','sea_weed'},features={{'sea_weed',n=9},{'sea_coral',n=4}}}},
    {plan=plans.hold,title='The Hold of the Queen',mobs={'wreck_sailor'},dark={.13,.24,.38},look={floor='planks',wall='shipwood',natural=false,rim='planks',pool='waterpool',lamp='sea_shell',cover='sea_cannon',
      decor={'crate','barrel','sea_weed','bones','sea_cannon','rubble','barrel'}}}}}
  q.cave=cave.number
  local one,two=cave.levels[1],cave.levels[2]
  q.up={one.up[1],one.up[2]}
  q.start={one.up[1]+1.5,one.up[2]+1.5}
  local function clear(c,x,y) local i=kit.at(c.x0+x,c.y0+y) local d=K[kit.things[i]] if d and not (d.wall or d.use) then kit.put(c.x0+x,c.y0+y,0) end end
  local function stand(c,x,y,name)
    local i=kit.at(c.x0+x,c.y0+y)
    local d=K[kit.things[i]]
    if d and (d.wall or d.use) then error(('No place for %s at %d,%d.'):format(name,x,y)) end
    kit.put(c.x0+x,c.y0+y,name)
  end
  local function solid(c,x,y,name) for b=-1,1 do for a=-1,1 do clear(c,x+a,y+b) end end stand(c,x,y,name) end
  -- The broken bow stands around the way into the hold: two rows of old planks that come together in the east.
  for x=41,53 do
    local h=floor(5.4-max(0,x-46)*.5)
    for _,y in ipairs{31-h,31+h} do
      if (x*7+y)%9~=0 then
        local i=kit.at(one.x0+x,one.y0+y)
        local d=K[kit.things[i]]
        if not (d and (d.wall or d.use)) and (kit.floors[i]>0 or kit.terrain[i]>0) then kit.put(one.x0+x,one.y0+y,'wall_shipwood') end
      end
    end
  end
  for _,p in ipairs{{44,29},{47,33},{46,31},{49,30},{49,32}} do clear(one,p[1],p[2]) end
  solid(one,18,30,'sea_anchor') solid(one,37,32,'sea_queen') solid(one,43,33,'sea_cannon') solid(one,32,53,'chest') solid(one,54,51,'chest') solid(one,33,8,'chest')
  solid(two,12,28,'sea_cannon') solid(two,12,36,'sea_cannon') solid(two,28,24,'sea_anchor') solid(two,38,40,'sea_cannon') solid(two,24,40,'sea_cannon')
  solid(two,49,34,'table') solid(two,54,35,'sea_shell')
  -- Harbour masters. Each of them stands at his pier, and the shop has a page for the news.
  for i,m in ipairs{{411,402,'Ellis Tarrow','harbour_master'},{126,66,'Brida Kelp','harbour_master_2'},{571,367,'Wen Sedge','harbour_master_2'},{49,402,'Old Mother Sill','harbour_master_2'},{588,70,'Harro Cask','harbour_master'}} do
    kit.person('harbour',m[4],m[1],m[2],{name=m[3],title='harbour master'})
  end
end

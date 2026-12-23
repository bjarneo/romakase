-- The shape of the Long Land: the coast, the heights, the grounds, the plants and the animals.
-- From north to south: the red tableland and the steppe, the gorge, the green hills and the mist mountains, the mire, and the closed valley.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local L={}
L.X0,L.Y0,L.X1,L.Y1=528,7,756,505
L.NAMES={'Bonewind Steppe','Cloudstair','Lantern Mire','Redpan'}
L.cove=598                                   -- The column of the hidden beach in the gorge.

local function step(v,wide) v=max(0,min(1,v/(wide or 1.4)+.5)) return v*v*(3-2*v) end
local function mix(a,b,u) return a+(b-a)*u end
local function bump(v,c,r) local t=(v-c)/r return t*t<1 and (1-t*t)^2 or 0 end
L.step,L.mix,L.bump=step,mix,bump

function L.build(kit)
  local D,T,F,K=kit.D,kit.T,kit.F,kit.K
  local W,LAND=D.W,D.LAND
  local at,fbm,hash=kit.at,kit.fbm,kit.hash
  local X0,Y0,X1,Y1=L.X0,L.Y0,L.X1,L.Y1
  -- Lines over the whole width of the land, one number for each column.
  local gorge,rise,fall,scarp,north,south={}, {}, {}, {}, {}, {}
  for x=X0-2,X1+2 do
    gorge[x]=184+5*sin(x/31)+(fbm(x/19,1.5,1066)-.5)*7        -- The middle of the river in the gorge.
    fall[x]=318+7*sin(x/27+1)+(fbm(x/15,2.5,1067)-.5)*13        -- The foot of the hills.
    rise[x]=418+4*sin(x/21)+(fbm(x/17,3.5,1068)-.5)*9           -- The end of the mire.
    scarp[x]=57+8*sin(x/23+2)+(fbm(x/12,4.5,1069)-.5)*15         -- The edge of the red tableland.
    north[x]=17+(fbm(x/24,5.5,1070)-.5)*17
    south[x]=498+(fbm(x/28,6.5,1071)-.5)*9
  end
  -- The capes and the bays of the two long coasts, as pairs of a row and a column.
  local function line(t)
    return function(y)
      local i=1
      while i<#t-3 and y>=t[i+2] do i=i+2 end
      local u=max(0,min(1,(y-t[i])/(t[i+2]-t[i])))
      return mix(t[i+1],t[i+3],u*u*(3-2*u))
    end
  end
  local w=line{10,572, 23,550, 32,538, 43,552, 74,560, 92,541, 118,561, 136,556, 154,541, 176,556, 194,543, 214,549, 268,555, 286,537, 306,551, 324,539, 346,556, 398,552, 416,538, 440,549, 462,540, 480,556, 500,577}
  local e=line{10,704, 24,734, 42,749, 66,733, 92,750, 118,738, 140,731, 160,749, 184,741, 206,730, 228,749, 252,737, 272,750, 300,734, 326,748, 348,733, 372,750, 398,737, 420,748, 446,736, 466,747, 484,731, 500,703}
  local west,east={},{}
  for y=Y0-2,Y1+2 do
    west[y]=w(y)+(fbm(7.5,y/13,1072)-.5)*11
    east[y]=e(y)+(fbm(8.5,y/12,1073)-.5)*11
  end
  L.gorge,L.fall,L.rise,L.scarp=gorge,fall,rise,scarp
  -- Bays: the harbour below the red cliffs, the bay of the garden isle, the bay of Reedholm, and an inlet in the east.
  local bays={{566,63,27,13},{553,238,30,29},{563,371,30,18},{752,300,24,11},{560,137,17,9},{748,356,20,9},{640,506,26,9}}
  -- The steps from a tile to the sea. Less than 0 is water.
  local function coast(x,y)
    local a,b,c,d=x-west[y],east[y]-x,y-north[x],south[x]-y
    -- Round the corners of the land.
    local function corner(p,q) if p<34 and q<34 then return 34-sqrt((34-p)^2+(34-q)^2) end return min(p,q) end
    local v=min(corner(a,c),corner(b,c),corner(a,d),corner(b,d))
    for _,q in ipairs(bays) do local u=(sqrt(((x-q[1])/q[3])^2+((y-q[2])/q[4])^2)-1)*min(q[3],q[4]) if u<v then v=u end end
    return v+(fbm(x/8,y/8,1074)-.5)*5
  end
  local shore=L.shore or {}
  L.shore=shore
  for y=Y0-2,Y1+2 do for x=X0-2,X1+2 do shore[y*W+x]=coast(x,y) end end
  local function part(x,y)
    x=max(X0-2,min(X1+2,x))
    if y<gorge[x] then return 1 elseif y<fall[x] then return 2 elseif y<rise[x] then return 3 end
    return 4
  end
  L.part=part
  local id=kit.isle{name='The Long Land',x=642,y=256,rx=84,ry=184,seed=1075,homes=true,shape=function(x,y) return (shore[y*W+x] or -1)/14 end,part=part,parts={
    {name=L.NAMES[1],danger=3,ground='steppe',rock='redrock',mount=0,tune='southland_steppe',density=.115,
      flora={bonegrass=17,tallgrass=2.4,acacia=2.3,redboulder=1.5,bones=.5,cactus=.35,bush=.5},
      fauna={{'dust_hare',3},{'dust_hare',2},{'jackal',3},{'jackal',3},{'jackal',2},{'goat',3},{'horse',2},{'ram',2},{'hawk',1},{'hawk',1},{'scorpion',2},{'scorpion',1},{'snake',2},{'sand_snake',1}}},
    {name=L.NAMES[2],danger=5,ground='jade',rock='greyrock',mount=0,tune='southland_hills',density=.06,
      flora={bamboo=1.6,maple=2,fern=6,flowers=4,bush=1.6,boulder=.9,moonbell=.4,tallgrass=2,redcap=.3},
      fauna={{'silk_deer',3},{'silk_deer',2},{'pheasant',3},{'pheasant',2},{'moon_bear',1},{'moon_bear',1},{'panther',1},{'panther',1},{'stag',1},{'rabbit',2},{'hawk',1},{'snake',2}}},
    {name=L.NAMES[3],danger=4,ground='bog',rock='greyrock',mount=0,tune='southland_mire',density=.15,
      flora={mangrove=4.4,reeds=9,fern=4,lanternbloom=.9,giantcap=1,deadtree=.7,moonbell=.8,tallgrass=3,bones=.2},
      fauna={{'mire_viper',2},{'mire_viper',1},{'bog_slime',2},{'bog_slime',1},{'otter',3},{'otter',2},{'drowned',2},{'drowned',2},{'spider',2},{'bat',2},{'snake',2}}},
    {name=L.NAMES[4],danger=2,ground='grass',rock='greyrock',mount=0,tune='southland_valley',density=.075,
      flora={oak=1.2,birch=1,maple=1,flowers=6,tallgrass=7,bush=2.4,berries=.8,boulder=.5},
      fauna={{'goat',3},{'goat',2},{'cow',2},{'horse',2},{'sheep',3},{'deer',2},{'pheasant',2},{'rabbit',2},{'boar',2},{'boar',1},{'jackal',2}}}}}
  L.ids={id,id+1,id+2,id+3}
  -- The player can build on the steppe and in the valley. The hills and the mire stay wild.
  kit.late(L.NAMES[2],X0-2,176,X1+2,326) kit.late(L.NAMES[3],X0-2,326,X1+2,426)
  local rid,hf,terrain=kit.rid,kit.hf,kit.terrain

  -- Heights ---------------------------------------------------------------------------
  -- Tables of red rock on the steppe: centre, radii and height.
  local mesas={{604,96,13,9,15},{583,150,10,8,13},{716,88,13,10,17},{662,68,9,7,12},{700,148,12,8,14},{640,128,7,6,11},{733,120,9,13,15}}
  local domes={{586,212,24,18,8},{624,232,38,30,22},{668,214,30,20,12},{712,224,34,30,24},{600,292,34,24,20},{640,276,26,22,18}}
  local peaks={{684,282,44,34,60},{730,262,26,34,46},{708,304,30,16,40},{652,300,24,14,24}}
  local function terrace(v,size,wide)
    local n=floor(v/size)
    return (n+step((v/size-n-1)*size/wide+.5,1))*size
  end
  local function steppe(x,y,d)
    local h=12+(fbm(x/33,y/33,1081)-.28)*15+(fbm(x/9,y/9,1082)-.5)*2.4
    local n=(fbm(x/10,y/10,1083)-.5)*9
    local e=scarp[x]-y+n
    h=h+9*step(e+7+n*.4)+13*step(e)
    for _,q in ipairs(mesas) do
      local u=(1-sqrt(((x-q[1])/q[3])^2+((y-q[2])/q[4])^2))*min(q[3],q[4])+n*.5
      if u>-3 then h=h+q[5]*.45*step(u)+q[5]*.55*step(u-2.6-n*.12) end
    end
    -- The land climbs to the rim of the gorge.
    local g=gorge[x]-y
    if g<52 then h=mix(33,h,max(0,min(1,(g-7)/45))^1.3) end
    return h
  end
  local function hills(x,y,d)
    local b=20
    for _,q in ipairs(domes) do local u=1-((x-q[1])/q[3])^2-((y-q[2])/q[4])^2 if u>0 then b=b+q[5]*u*u*(3-2*u) end end
    b=b+(fbm(x/21,y/21,1084)-.5)*17
    local h=terrace(b,8,1.1)
    local m=0
    for _,q in ipairs(peaks) do local u=1-((x-q[1])/q[3])^2-((y-q[2])/q[4])^2 if u>0 then m=max(m,q[5]*u^.8) end end
    if m>0 then m=m+(fbm(x/14,y/14,1085)-.5)*min(26,m) h=max(h,20+terrace(max(0,m),11,1.4)) end
    local g=y-gorge[x]
    if g<30 then h=mix(33,h,max(0,min(1,(g-8)/22))) end
    -- The hills end in a wall of rock with two ledges.
    local e=fall[x]-y+(fbm(x/9,y/9,1086)-.5)*7
    local low=10.5+(fbm(x/12,y/12,1087)-.4)*3
    if e<40 then h=min(h,low+max(0,h-low)*(.36*step(e-.6)+.3*step(e-5.5)+.34*step(e-12,2))) end
    return h
  end
  -- Return the height of the mire and true for its dark water.
  local function mire(x,y,d)
    local lake=fbm(x/17,y/17,1091)
    local arm=abs(fbm(x/23,y/23,1092)-.5)
    local edge=min(y-fall[x],rise[x]-y)
    local pond=lake+(fbm(x/6,y/6,1093)-.5)*.16
    if edge>4 and d>2 and (pond<.41 or arm<.03 and edge>7) then return 8,true end
    return 9.6+max(0,min(pond-.41,arm*4))*7+(fbm(x/7,y/7,1094)-.4)*1.4
  end
  function L.pass(y) return 655+3.2*sin(y/4.2) end
  -- The valley of Dustwall. e is 1 at its edge.
  local function valley(x,y,d)
    local u,v=(x-650)/68,(y-459)/31
    local n=(fbm(x/15,y/15,1095)-.5)*.34
    local e=sqrt(u*u+v*v)*(1+.12*sin(math.atan2(v,u)*3+1))+n
    local h=14.5+(fbm(x/19,y/19,1096)-.4)*6
    local q=(e-1)*34
    if q>-2 then
      -- The mountains in the north and in the west show their walls. The ones near the viewer rise slowly, so they never hide the valley.
      local near=max(0,min(1,(u+v)/sqrt(u*u+v*v+.01)*.9+.35))
      local k=(fbm(x/8,y/8,1097)-.5)*5
      local far=15*step(q)+13*step(q-4.5+k)+13*step(q-9-k)+12*step(q-14.5+k)+(fbm(x/10,y/10,1098)-.5)*5
      h=h+mix(far,min(30,max(0,q)*2.1)+12*step(q-17+k),near)
    end
    -- The only pass: a narrow way between two walls of rock.
    if y<446 then
      local c=abs(x-L.pass(y))
      if c<11 then local low=mix(10.4,14.5,max(0,min(1,(y-rise[x])/16))) h=min(h,low+max(0,c-3.6)^1.5*3.2) end
    end
    local g=y-rise[x]
    if g<10 then h=mix(10.4,h,max(0,min(1,(g+1)/11))^.8) end
    return h,e
  end
  L.valley=valley
  local jade,grass,forest,dry,sand,steppeg,clay,red,grey,bog,mud,murk,water=T.jade,T.grass,T.forest,T.dry,T.sand,T.steppe,T.claypan,T.redrock,T.greyrock,T.bog,T.mud,T.murk,T.water
  -- Soft beaches lie in the bays. All other coasts end in rock.
  local function beach(x,y) return max(bump(y,68,12)*(x<606 and 1 or 0)*(y>56 and 1 or 0),bump(y,240,34)*(x<620 and 1 or 0),bump(y,372,34)*(x<640 and 1 or 0),bump(y,300,16)*(x>720 and .8 or 0),bump(y,140,12)*(x>725 and .8 or 0),bump(y,395,16)*(x>725 and .8 or 0)) end
  for y=Y0,Y1 do for x=X0,X1 do
    local i=at(x,y)
    if rid[i]>=id then
      local d,p=shore[i],rid[i]-id+1
      local h,g
      local n=fbm(x/16,y/16,1101)
      if p==1 then
        h,g=steppe(x,y,d),steppeg
        local c=fbm(x/13,y/13,1102)
        if c>.63 then g=clay elseif n<.33 then g=dry end
        if h>29 and gorge[x]-y>60 and c<.42 then g=red end
      elseif p==2 then
        h,g=hills(x,y,d),jade
        -- Large patches: each border between two kinds of ground costs a quad for each tile, and the ledges have many borders already.
        n=fbm(x/30,y/30,1101)
        if n>.62 then g=forest elseif n<.35 then g=grass end
        if h>62 and fbm(x/7,y/7,1103)>.47 then g=grey end
      elseif p==3 then
        local pool
        h,pool=mire(x,y,d)
        g=pool and murk or n>.6 and grass or h<10.1 and fbm(x/11,y/11,1104)>.52 and mud or bog
      else
        local e
        h,e=valley(x,y,d)
        g=grass
        if n<.38 then g=dry elseif n>.6 then g=forest end
        if e>1.02 then g=h>44 and fbm(x/15,y/15,1105)>.46 and grey or jade end
      end
      -- The gorge with its river.
      local q=abs(y-gorge[x])
      -- One beach lies at the foot of the north wall. Only a boat finds it.
      local cove=y<gorge[x] and max(0,1-((x-L.cove)/9)^2)*6 or 0
      if q<6.2+cove and p<=2 then
        local wide=3.3+(fbm(x/7,9.5,1106)-.5)*1.6
        if q<wide or d<1 then h,g=8,water elseif q<5.3+cove then h,g=9.6+(q-wide)*(cove>0 and .3 or .5),sand else h=mix(12,33,step(q-5.6-cove,1)) g=p==1 and red or grey end
      end
      -- The coast.
      if g~=water then
        local b=beach(x,y)
        if b>0 then local low=9+max(0,d)*(p==3 and .35 or 1.15) h=mix(h,min(h,low),min(1,b*2.2)) if d<2.6 and b>.3 and g~=murk then g=p==3 and mud or sand end end
        if d<1.3 and b<=.3 and h>17 then g=p==1 and red or grey end
        if g~=murk then h=max(9,h) end
      end
      hf[i],terrain[i]=h,g
    end
  end end
  kit.settle(X0,Y0,X1,Y1)
end
-- Plants that need more than a ground: leaves on the still water, and trees that stand in it.
-- A pier, a new beach and a field can lie outside the first coast. Each tile that the hero can walk on takes the region beside it,
-- so the banner, the weather and the tune do not stop there.
function L.claim(kit)
  local at,region,rid,floors,W=kit.at,kit.region,kit.rid,kit.floors,kit.D.W
  for _=1,40 do
    local list={}
    for y=2,kit.D.LAND-3 do for x=L.X0-8,W-3 do
      local i=at(x,y)
      if region[i]==0 and (floors[i]>0 or not kit.wetTile(x,y)) then
        for _,j in ipairs{i+1,i-1,i+W,i-W,i+W+1,i-W-1,i+W-1,i-W+1} do
          local r=region[j]
          -- The deck of a pier belongs to its town.
          if r>=L.ids[1] and r<=L.ids[4] or floors[i]>0 and r>100 and r<200 then list[#list+1]={i,r} break end
        end
      end
    end end
    if #list==0 then return end
    for _,q in ipairs(list) do rid[q[1]],region[q[1]]=q[2]<100 and q[2] or L.ids[3],q[2] end
  end
end
function L.grow(kit)
  local D,T=kit.D,kit.T
  local at,hash,fbm,terrain,things,keepout,floors,build,rid=kit.at,kit.hash,kit.fbm,kit.terrain,kit.things,kit.keepout,kit.floors,kit.build,kit.rid
  -- Thickets of bamboo with glades between them.
  for y=L.Y0+2,L.Y1-2 do for x=L.X0+2,L.X1-2 do
    local i=at(x,y)
    if rid[i]==L.ids[2] and things[i]==0 and floors[i]==0 and keepout[i]==0 and build[i]==0 and not kit.steep(x,y) and not kit.wetTile(x,y) and terrain[i]~=T.sand then
      local grove=fbm(x/13,y/13,1113)+(fbm(x/5,y/5,1114)-.5)*.3
      if grove>.56 and hash(x,y,1115)<.15 then kit.put(x,y,'bamboo') end
    end
  end end
  local id=L.ids[3]
  for y=L.Y0+2,L.Y1-2 do for x=L.X0+2,L.X1-2 do
    local i=at(x,y)
    if rid[i]==id and terrain[i]==T.murk and terrain[i+1]==T.murk and terrain[i+D.W]==T.murk and terrain[i+D.W+1]==T.murk and things[i]==0 and floors[i]==0 and keepout[i]==0 and build[i]==0 then
      local grove,r=fbm(x/7,y/7,1111),hash(x,y,1112)
      if grove>.55 and r<.42 then kit.put(x,y,'lilypad') elseif grove<.4 and r<.075 then kit.put(x,y,'mangrove') elseif r<.02 then kit.put(x,y,'lanternbloom') end
    end
  end end
end
return L

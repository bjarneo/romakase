local g, gear = love.graphics, require 'gear'
local floor, sin = math.floor, math.sin
local art, images, colors = {}, {}, {}
local ink, gold, white, red = '191332','ffda48','fff8df','ff4762'
local function tint(c,alpha)
  if not colors[c] then
    colors[c]={tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255}
  end
  local a=colors[c]
  g.setColor(a[1],a[2],a[3],alpha or 1)
end
local function box(c,x,y,w,h,alpha)
  tint(c,alpha)
  g.rectangle('fill',floor(x),floor(y),w,h)
end
local function text(s,x,y,c,k)
  s=tostring(s):upper()
  if art.gamepad and not s:find('PAD') and not s:find(' / ') then
    local names={Z='A',X='B',S='X',C='Y'}
    s=s:gsub('%f[%w]%a%f[%W]',names)
  end
  k=k or 1
  x,y=floor(x-g.getFont():getWidth(s)*k/2),floor(y)
  tint(ink)
  for i=-1,1 do for j=-1,2 do g.print(s,x+i,y+j,0,k,k) end end
  tint(c or white)
  g.print(s,x,y,0,k,k)
end
art.box,art.text,art.tint=box,text,tint
function art.load()
  g.setDefaultFilter('nearest','nearest')
  g.setLineStyle('rough')
  g.setFont(g.newImageFont('type.png',"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!:+/-? .,'"))
  for _,s in ipairs({'sky','sunset','moon','clouds','ridge','valley','meadow'}) do images[s]=g.newImage(s..'.png') end
end
local function scroll(name,offset,y)
  local im=images[name]
  local w=im:getWidth()
  for x=-floor(offset)%w-w,399,w do g.draw(im,x,y) end
end
local function tower(x,y,r)
  box('524269',x-10,y,21,150-y)
  box('907797',x-9,y,15,150-y)
  box('e1a398',x-9,y,4,150-y)
  for i=0,5 do
    box('705679',x-7+i%3*4,y+6+i*7,4,2)
    if i%2==0 then box('3b335b',x-2,y+5+i*7,3,7) box('ffcb72',x-2,y+6+i*7,1,4) end
  end
  box('433459',x-12,y,25,3)
  box('f7c3a0',x-12,y-1,25,2)
  box('524269',x,y-33,1,16)
  box(red,x+1,y-33,12,5) box('a23153',x+7,y-32,8,5)
  for i=0,12 do
    box('482e58',x-i,y-25+i*2,i*2+1,2)
    box(r%2==0 and '5d60a4' or 'af3a55',x-i,y-25+i*2,i+2,2)
    box('ff9763',x-i,y-25+i*2,2,2)
  end
end
local function pine(x,y,h,r)
  box('452744',x-3,y-h,7,h)
  for i=0,h-7,2 do
    local w=floor(i*.29)+i%12/2
    box('202743',x-w,y-h+i,w*2+1,3)
    box(r==5 and '994040' or '225057',x-w+2,y-h+i,w*1.5,2)
    box(r==4 and 'd7faff' or r==5 and 'f67836' or '55985e',x-w+1,y-h+i,w*.6,2)
  end
end
function art.scene(cam,t,r)
  local sky=gear.regions[r][3]
  g.setColor(1,1,1)
  g.draw(images[sky])
  if sky~='moon' then scroll('clouds',cam*.07+t*2,0) end
  scroll('ridge',cam*.16,0)
  local x=floor(240-cam*.24)%540
  for j=x-540,x,540 do
    if r==1 or r==4 or r==6 then
      box('645573',j-52,115,104,35)
      for i=-5,5 do box('826887',j+i*9,110,6,16) end
      for i=-2,2 do tower(j+i*22,80+math.abs(i)*12,r) end
    end
  end
  if r==1 then scroll('valley',cam*.35,-2)
  elseif r==3 then
    box('354660',0,130,400,25)
    for i=1,50 do box('9692bd',(i*37-cam*.4+t*9)%400,130+i*13%22,2+i%11,1,.6) end
  elseif r~=4 then
    local y=r==6 and 96 or 128
    box('453956',0,y,400,155-y)
    for j=y,149,7 do
      for i=-1,21 do box('63516a',i*20-(floor(cam*.4)+j%2*10)%20,j+1,19,6) end
    end
    for i=-1,17 do box('524464',i*25-floor(cam*.4)%25,y-6,13,7) end
    for i=-1,4 do
      local a=i*116-floor(cam*.46)%116
      if r~=5 then tower(a,y-12,r) end
      box('2c253f',a+37,134,8,19) box(ink,a+32,131,18,5)
      for k=1,13 do
        local h=8+floor(sin(t*9+k)*3+sin(t*5+k*.5)*4)
        box(red,a+33+k,131-h,1,h) box(gold,a+33+k,131-h*.6,1,math.ceil(h*.6))
      end
    end
  end
  for i=-1,8 do
    local px=i*64-floor(cam*.63)%64
    local n=i+floor(cam*.63/64)
    if r==3 or r==4 or r==1 and n%5<2 then pine(px,136,46+n*17%36,r) end
  end
  g.setColor(1,1,1)
  if r==4 then g.setColor(.7,.88,1) elseif r==5 then g.setColor(1,.45,.25) end
  if r==6 or r==2 then box('312b48',0,130,400,10) else scroll('meadow',cam,127) end
  local stone=({'b96547','995053','3c5d72','839abb','74415a','504269'})[r]
  local rim=({'e49360','d27554','668d94','d7f3ff','cb6150','876690'})[r]
  box('59324b',0,138,400,87)
  for row=0,10 do
    for col=0,18 do
      local a=col*24-(floor(cam)+row%2*12)%24
      local b=139+row*8
      local n=(floor((a+cam)/12)*13+row*7)%5
      box(stone,a,b,23,7)
      box(rim,a+1,b,21,2)
      box('5e3654',a+3+n*3,b+4,4,1,.5)
    end
  end
  if r==1 or r==3 or r==4 then
    local grass=r==1 and '86ae41' or r==3 and '37736a' or 'b7cfea'
    box(grass,0,138,400,87)
    for i=0,400 do
      local x=i+floor(cam)
      local a=151+floor(sin(x*.036)*6+sin(x*.43)*2)
      local h=48+floor(sin(x*.081)*4)
      box(stone,i,a,1,h+5) box(rim,i,a+2,1,h)
      if x%4==0 then box(stone,i,a+5+x*23%37,2,1) end
      if x%7==0 then box(stone,i,a+9+x*19%31,4,2,.58) end
      if x%9==0 then box(ink,i,a-4,3,2,.28) box(gold,i,a-6,2,2) end
    end
  end
  g.push() g.translate(0,-20)
  for i=-1,3 do
    local a=i*140-floor(cam)%140
    box(ink,a,111,4,44) box('f9c479',a+1,111,1,42)
    box(ink,a-3,115,25,3) box(gold,a-1,115,23,1)
    for j=0,15 do
      local h=23+floor(sin(t*4+j*.32)*2)-math.abs(8-j)
      box('832048',a+4+j,118,1,h+2)
      box(r%2==0 and '5243ad' or 'cd2847',a+4+j,118,1,h)
      box(gold,a+4+j,117+h,1,1)
    end
    box(gold,a+11,121,2,10) box(gold,a+8,124,8,2)
  end
  g.pop()
  if sky=='moon' then box('241762',0,0,400,225,.44)
  elseif sky=='sunset' then box('e43f41',0,0,400,225,.18)
  elseif r==4 then box('aceaff',0,0,400,225,.3) end
  for i=1,37 do
    box(r==4 and white or gold,(71*i-cam*.76+t*8)%400,(i*39+t*(r==4 and 22 or -7))%200,2,1,.76)
  end
end

local function sprite(rows,p,x,y)
  for j,row in ipairs(rows) do
    for i=1,#row do
      local c=p[row:sub(i,i)]
      if c then box(c,x+i-1,y+j-1,1,1) end
    end
  end
end
local helm={
  '....#########....','..##wwwwlllld##..','.#wwwlllglllldd#.','.#wlllllglllddd#.',
  '#wllllllgllldddd#','#lllldddgddddddd#','#ll##############','#ld##cc####cc###.',
  '#ld##ww####ww###.','#ld#############.','#ld#lllldgdllld#.','.#d#ldlddgdldld#.',
  '.###ldlddgdlddd#.','....##lllgldd##..','......#######....'}
local body={
  '..#####.....#####..','.##wwwl#####wwwll#.','#wlllld#cccllllldd#','#lllldd#ggg#lllddd#',
  '#ddddd#llwll#ddddd#','.####ldllllld#####.','..#dllddddddlddd#..','..#dddlllllldddd#..',
  '..###############..','..#bbb#gggg#bbbb#..','..####g####g#####..','..#clldddddllldd#..',
  '.#ccdddllddddlddd#.','.#################.'}
local plume={'..######......','.##cccc###....','#ccchhhccc##..','#chh###hhccc#.','hh##...##hcc#.','h#.......#hh#.'}
local function weapon(id,angle)
  local w=gear.weapons[id]
  local s=w[2]
  local l=math.min(29,math.floor(w[5]*.48))
  g.push() g.rotate(angle)
  if s=='bow' or s=='cross' then
    for i=-14,14 do
      local x=3-floor(i*i*.044)
      box(ink,x-2,i,5,2) box(gold,x-1,i,2,1) box(white,-6,i,1,1)
    end
    box(ink,-9,-1,21,3) box(s=='bow' and white or 'bd683d',-8,0,20,1)
    box(white,10,-1,2,3)
  else
    box(ink,-2,-l,5,l+7) box('ab5736',-1,-l,3,l+6) box(gold,-1,4,3,2)
    if s=='sword' or s=='knife' then
      local b=s=='knife' and 2 or 3
      box(ink,-b,-l,b*2+1,l-3) box('87b4e4',1-b,-l,b*2-1,l-3)
      box(white,-b+1,-l,2,l-3) box(white,0,-l-2,1,3)
      box(ink,-6,-6,13,4) box(gold,-5,-5,11,2) box(red,-1,-5,3,2)
    elseif s=='hammer' or s=='mace' then
      local b=s=='hammer' and 8 or 5
      box(ink,-b,-l-3,2*b+1,11) box('7393b7',1-b,-l-2,2*b-1,8)
      box(white,1-b,-l-2,2*b-1,2) box(gold,-2,-l-2,5,9)
    elseif s=='axe' or s=='double' then
      for i=2,9 do
        for d=s=='double' and -1 or 1,1,2 do
          local h=2+floor(i*.52)
          box(ink,i*d,-l+4-h,1,h*2+1) box(i>7 and white or '80b3d7',i*d,-l+5-h,1,h*2-1)
        end
      end
      box(gold,-1,-l,3,9)
    else
      for i=-5,5 do
        local b=3-floor(math.abs(i)*.55)
        box(ink,-b,-l+i,b*2+1,1) box(white,1-b,-l+i,b,1)
      end
      if s=='fork' then for i=-4,4,8 do box(gold,i,-l-3,2,10) end end
    end
  end
  g.pop()
end
local coats={
  {'622c39','af5431','ed9850','392035'},
  {'313359','727caa','cddcf5','242344'},
  {'4b2533','884336','dd8661','352341'},
  {'231b3b','49356b','9a69bd','fc4a33'}
}
local horse={
  '..##....##.........','..#m#..#h#.........','..#hm##hm###.......',
  '.#bbbhhhmmm##......','#bbbhmmmwmmmd#.....','#bbhmm##wmmmd#.....',
  '#bbmmm#gwmmmm##....','#bbhmmmmwmmmhmm#...','#bhhmmdmmwmmhmmm#..',
  '#bhmmmd#mmwmmdd#d#.','#bhmmd#.##gggddmd#.','#hmmmd#...#dddddd#.',
  '#hmmdd#....######..','#hmmdd#............','#mmmd#.............'}
local wolf={
  '.##.....##..........','.#h#...#mh#.........','.#mh###mmh#.........',
  '#hhmmmmmmm##........','.##mbbbmmmh#........','#hmmmd#rg#hm######..',
  '.#hmmm###mmhhhhhhb#.','#hddmmmmmhhwwwwbb#..','.##dmhhhww######....',
  '..#ddmhww#ww#w#.....','...#dmhwwwwww#......','....#########.......'}
local boar={
  '...#######.........','..#bbhhbhb##.......','.##bbbbbbbb##...#..',
  '#hm#hhhhhhmmd#.#w#.','.#hmmmmmmmmmd##w#..','.#mmmd###mmmd#ww#..',
  '#hmmmd#rg#mmmw######','#hmmmm###mmmww#hhhm#','#hmmmdmmmmwww#m#mm##',
  '.#ddmdmmmmwwmm#mm#m#','..#dddmmmmmmmd#####.','...##dddddddd#......','.....########.......'}
local function steed(e,t)
  local id=e.mount
  local coat=coats[id]
  local p={['#']=ink,d=coat[1],m=coat[2],h=coat[3],b=coat[4],w=white,g=gold,r=red}
  local horseBody=id==1 or id==4
  local gallop=(e.roll or 0)>0
  local stride=e.walk and sin(t*(gallop and 28 or 17)) or 0
  local lift=horseBody and 11 or 8
  local bob=floor(math.abs(stride)*2+sin(t*4)*.6)
  tint(ink,.38) g.ellipse('fill',0,0,21,3)
  for side=-1,1,2 do
    for layer=-1,1,2 do
      local swing=stride*side*layer
      local x=side*11+layer*2
      local foot=x+floor(swing*5)
      local y=-3-floor(math.max(0,swing)*4)
      box(ink,x-3,-lift-4,7,8) box(layer==1 and p.m or p.d,x-2,-lift-4,5,6)
      local length=math.max(1,lift+y-1)
      for j=0,length do
        local a=x+(foot-x)*j/length
        box(ink,a-2,-lift+1+j,5,3) box(layer==1 and p.h or p.d,a-1,-lift+1+j,3,2)
      end
      box(ink,foot-2,y,7,4) box(id==4 and red or p.d,foot-1,y,5,2)
    end
  end
  g.translate(0,-lift-bob)
  for i=0,13 do
    local y=-12+floor(i*(horseBody and .9 or .38)+sin(t*7+i*.19)*2)
    box(ink,-14-i,y,3,6) box(p.b,-14-i,y+1,2,4)
    if id==4 then box(gold,-14-i,y+1,2,1) end
  end
  for i=-16,16 do
    local d=math.max(0,math.abs(i)-12)
    box(ink,i,-14+d,1,16-d*2) box(p.d,i,-13+d,1,13-d*2)
    box(p.m,i,-13+d,1,10-d*2) box(p.h,i,-13+d,1,2)
  end
  if horseBody then
    for i=0,13 do
      local x=7+floor(i*.4)
      box(ink,x,-10-i,10,3) box(p.m,x+1,-10-i,8,2) box(p.b,x,-10-i,3,2)
      if id==4 then box(red,x-2-floor(sin(i+t*13)*2),-10-i,5,1) end
    end
    sprite(horse,p,11,-25)
    if id==4 then box(red,18,-19,2,1) end
  else sprite(id==2 and wolf or boar,p,10,-19) end
  box(ink,-10,-15,20,15) box(gold,-9,-14,18,13) box('205096',-8,-14,16,12)
  box('40d9ef',-7,-13,14,2) box('743045',-9,-16,18,3)
  g.translate(-2,-6)
end
function art.knight(e,t,scale)
  local a=gear.armor[e.armor]
  local c=e.hero and '29ecff' or e.boss and gold or red
  local p={['#']=ink,d=a[4],l=a[5],w=a[6],c=c,h=e.hero and '1463cb' or '9f1843',g=gold,b='653342'}
  if e.flash and e.flash>0 then for k in pairs(p) do if k~='#' then p[k]=white end end end
  g.push() g.translate(floor(e.x),floor(e.y))
  local z=scale or (e.boss and 1.45 or 1)
  g.scale(z*e.dir,z)
  if e.mount then steed(e,t)
  else tint(ink,.44) g.ellipse('fill',0,-1,15,3) end
  if not e.mount and e.roll and e.roll>0 then
    g.translate(0,-17)
    g.rotate(-e.roll*math.pi*2/.18)
    g.scale(.84)
    g.translate(0,17)
  end
  local step=not e.mount and e.walk and sin(t*18) or 0
  for d=e.mount and 1 or -1,1,2 do
    local x,y=e.mount and -2 or d*5-4+floor(step*d*3),-7-math.max(0,floor(step*d*3))
    box(ink,x,y,9,7) box(p.d,x+1,y,6,5) box(p.l,x+1,y+3,7,2)
  end
  g.translate(0,math.floor(sin(t*5)+math.abs(step)*2))
  for i=0,17 do
    local x=-9-floor(i*.45+sin(i*.25+t*6)*2)
    box(ink,x,-24+i,13,2) box(p.h,x+1,-24+i,11,1) box(c,x+2,-24+i,2,1)
  end
  sprite(body,p,-9,-20)
  sprite(helm,p,-8,-33)
  if e.armor<=2 then
    box(p.d,-7,-31,14,3) box(p.l,-6,-31,12,1) box(p.d,-3,-23,10,3)
  elseif e.armor==3 or e.armor==4 then
    for i=-6,6,3 do box(p.w,i,-30,1,2) box(p.w,i+1,-28,1,1) end
  else sprite(plume,p,-12,-38) end
  if e.boss or e.armor==6 then
    for i=-1,1 do box(ink,i*6-2,-38,5,7) box(gold,i*6-1,-37,3,6) end
    box(gold,-7,-33,15,3) box(red,-1,-33,3,3)
  end
  if e.armor>=3 and gear.weapons[e.weapon][5]<51 then
    for i=0,13 do
      local w=6-math.max(0,i-8)
      box(ink,-9-w,-18+i,w*2+1,1) box(gold,-8-w,-18+i,w*2-1,1)
      if w>2 and i>1 then box(p.d,-7-w,-18+i,w*2-3,1) end
    end
    box(c,-10,-15,3,8) box(c,-13,-13,9,2)
  end
  local progress=math.max(0,e.swing or 0)/.17
  local extension=math.sin(progress*math.pi)
  local angle=.38
  if (e.parry or 0)>0 then angle=-.48
  elseif progress>0 then
    local arc=e.reverse and progress or 1-progress
    angle=.38+extension*(.6+arc*(e.heavy and 2.1 or 1.4))
  end
  g.translate(10+floor(extension*(e.heavy and 10 or 6)),-13)
  weapon(e.weapon,gear.weapons[e.weapon][5]>100 and 0 or angle)
  box(ink,-3,-3,7,7) box(p.l,-2,-2,5,4) box(p.w,-2,-2,4,1)
  g.pop()
end
return art

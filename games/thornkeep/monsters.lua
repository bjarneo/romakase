local art=require 'art'
local g,box=love.graphics,art.box
local ink,bone,gold='1a102c','fff3ce','ffc538'
local skins={
  Orc={'264237','61a637','c2df60'},Archer={'195048','36a877','95ed82'},
  Ogre={'753543','d17746','ffbd70'},Ettin={'74273c','c35542','ff9e66'},
  Troll={'153a56','208987','69e394'},Skeleton={'654460','cba689',bone},
  Lich={'392166','8247b5','ca9afa'},Slime={'16402d','45c946','d7ff79'},
  Spider={'381e51','8b3d89','ef6ca4'},Drake={'761a39','ce3433','ff9938'},
  Golem={'373256','726b98','c6c6de'},Daemon={'5d1441','be2457','ff6c49'}
}
local orc={
 '.......########.....','......#hhhmmmmd#....','.#...#hhmmmmmmmd#..#',
 '#h###hmmmmdmmmmd###h#','#mhmdmmdddmddmmmdhm#','..#mdmd##ddmmddd#md#',
 '..#ddm#ry##mm#yr#d#','...##m####hmm####...','....#hmmmdmddmmmd#..',
 '....#mdb######bd#...','....#mdw#wwww#wd#...','.....#hmmmmmmmd#....','......#########.....'}
local brute={
 '.....#########....','....#hhhhmmmmd#...','...#hhmmmmmmmmd#..','..#hmmmmdmmmdmd#..',
 '.##mdddddmmdddd##.','#hmmd#wy#mm#yw#dm#','#mddm###mhhm###dd#','.##mmmmddmmddmmd#.',
 '..#hhmmmb##bmmmd#.','..#md#########md#.','..#m#w#wwww#w#md#.','..#m#b######b#md#.',
 '...#hmmmmmmmmmd#..','....#ddddddddd#...','.....#########....'}
local skull={
 '...########...','..#wwwwwwhh#..','.#wwwwwwwhhd#.','#hwwwwwwwwhhd#','#hwwwwwwwwhhd#',
 '#hw####hh####d','#hh#rr#hh#rr#d','#hd####dd####d','.##hhh#dd#hd#.','..#dhhhhhhd#..','...#w#w#w##...','....######....'}
local torso={
 '...####.....####...','..#hhh#######hhh#..','.#hhmmmdmmmdmmmmd#.','#hmmdmmmhmmmhmmmdm#',
 '#hmdmdmmmmmdmmmdmm#','#mm#ddmmmmmddmd#md#','#md##ddddddddd##md#','###.#mmmdmmmmd#.###',
 '....#bbbbbybbb#....','...#babbbywybab#...','...#bbabbbybbab#...','..#abbbbbbbbbba#...','..##############...'}
local slime={
 '......#######......','....##hhhhhhm##....','...#hwwhhmmmmmd#...','..#hwhmmmmmmmmd#...','..#hmm##mmm##mmd#..',
 '.#hmmm#r#mm#r#mmd#.','.#mmmm###mm###mmd#.','#hmmmmmmmmmmmmmmdm#','#dmdmmmd##dmmmmddd#','.##dddddddddddd##..','...############....'}
local dragon={
 '...#.......#.......','..#w#.....#w#......','..#hw#####hw#......','...#mmmmmmmd#......','..#hmdddmmmd#......',
 '.#hmmm#ry#mm#####..','.#mmdmm##mmhhhmmd#.','.#ddmmdmmmmmmmd#md#','..#dmmd###########.','...#mmd#w#..#w#....',
 '...#dmm#########...','....#ddmmmmmmmd#...','.....##########....'}
local function stamp(rows,x,y,p)
  for j,s in ipairs(rows) do for i=1,#s do
    local c=p[s:sub(i,i)]
    if c then box(c,x+i-1,y+j-1,1,1) end
  end end
end
local function limb(x,y,w,h,c)
  box(ink,x-1,y-1,w+2,h+2) box(c,x,y,w,h)
end
local function wings(p,t)
  for d=-1,1,2 do
    for i=0,20 do
      local y=-19-math.floor(i*(.72+.22*math.sin(t*8)))
      local h=17-i%7-math.floor(i*.23)
      box(ink,i*d,y,1,h) box(p.d,i*d,y+2,1,h-4) box(p.h,i*d,y+1,1,1)
    end
  end
end
return function(e,t,fall)
  local k=e.kind
  local skin=skins[k]
  local p={['#']=ink,d=skin[1],m=skin[2],h=skin[3],a='552637',b='9f5437',w=bone,r='ff3149',y=gold}
  if fall and fall<.12 or not fall and e.flash>0 then p.m,p.h,p.d=bone,'ffffff','ee9784' end
  local step=e.walk and math.sin(t*17) or 0
  g.push() g.translate(math.floor(e.x),math.floor(e.y)) g.scale(e.dir*e.scale,e.scale)
  art.tint(ink,.43) g.ellipse('fill',0,0,14,3)
  if fall then
    local u=math.min(1,fall/.62)
    if k=='Slime' then
      g.scale(1+u*.5,1-u*.88)
    else
      local rise=math.sin(u*math.pi)*(e.boss and 4 or 9)
      g.translate(0,-rise-7*u)
      g.rotate(e.fallDir*e.dir*u*u*1.46)
      g.scale(1,1-u*.24)
    end
  end
  local top=35
  if k=='Slime' then
    g.scale(1.4,1.35+.16*math.sin(t*7)) stamp(slime,-9,-11,p) top=17
  elseif k=='Spider' then
    for d=-1,1,2 do for i=0,3 do
      local y=-12-i*2+math.floor(step*(i%2==0 and 2 or -2))
      limb(d*(9+i*3),y,2,-y,p.d) limb(d*(7+i*3)-1,y,5,3,p.m)
    end end
    stamp(slime,-9,-14,p) box(bone,1,-6,2,5) box(bone,6,-6,2,5) top=22
  else
    if k=='Drake' or k=='Daemon' then wings(p,t) end
    if k=='Lich' then
      g.translate(0,math.floor(math.sin(t*5)*2)-3)
      for i=-10,10 do box(p.d,i,-20,1,19-i%4) box(p.m,i,-18,1,14-i%5) end
    else
      for d=-1,1,2 do
        local x=d*5-3+math.floor(step*d*3)
        local y=-7-math.max(0,math.floor(step*d*3))
        limb(x,y,5,6,p.d) limb(x,y+4,7,3,p.m) box(p.h,x+4,y+5,2,2)
      end
    end
    g.translate(0,math.floor(math.sin(t*5)+math.abs(step)*2))
    stamp(torso,-9,-20,p)
    if k=='Skeleton' or k=='Lich' then
      if k=='Lich' then limb(-9,-32,19,15,p.m) box('64ffcf',-8,-32,15,1)
      else for i=0,2 do limb(-5,-17+i*3,11,1,bone) end end
      stamp(skull,-6,-30,p)
    elseif k=='Drake' then stamp(dragon,-5,-32,p)
    elseif k=='Golem' then
      limb(-9,-31,19,13,p.m) box(p.h,-8,-30,16,2) box(ink,-6,-26,17,4) box('67ffff',0,-25,8,2)
      for d=-1,1,2 do limb(d*11-4,-20,8,13,p.d) box(p.h,d*11-4,-20,8,3) end
    elseif k=='Ogre' or k=='Ettin' then
      if k=='Ettin' then stamp(brute,-16,-34,p) end
      stamp(brute,k=='Ettin' and -1 or -7,-32,p)
    else
      if k=='Troll' then for i=-6,5,3 do limb(i,-35,2,7,'9acf37') end end
      if k=='Daemon' then for d=-1,1,2 do limb(d*7,-37,3,10,bone) end end
      stamp(orc,-9,-31,p)
    end
    if k~='Drake' and k~='Golem' then
      g.push() g.translate(12,-12) g.rotate(e.swing>0 and 1.55 or e.wind and -.07 or .4)
      limb(-1,-16,2,20,'a15331')
      if k=='Archer' then
        for i=-13,13 do box(gold,4-i*i*.035,i,2,1) box(bone,-2,i,1,1) end
      elseif k=='Lich' then limb(-3,-21,7,7,'36ffbf') box(bone,-2,-20,3,3)
      elseif k=='Skeleton' then limb(-1,-20,3,15,bone) limb(-4,-6,9,2,gold)
      elseif k=='Ogre' or k=='Troll' or k=='Ettin' then
        limb(-4,-20,9,14,'8f412e') box('ee9144',-3,-20,2,13) box(ink,-4,-15,9,3) box(bone,4,-15,4,2)
      else limb(-3,-17,11,7,'9592b9') limb(6,-19,3,11,bone) end
      limb(-3,-2,6,5,p.m) g.pop()
    end
    if e.boss or e.captain then
      for i=-5,5,5 do limb(i,-38,2,6,gold) end
      limb(-5,-34,12,3,gold) box('ed1940',0,-34,2,2) top=41
    end
  end
  g.pop()
  return math.floor(e.y-top*e.scale-6)
end

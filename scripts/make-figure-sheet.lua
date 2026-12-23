-- Draw figures of Thornkeep in a sheet of pictures, to check their look and their movement without the game.
-- Run from the repository root:
--   luajit scripts/make-figure-sheet.lua OUT.png FIGURE[,FIGURE...] [ROW[,ROW...]] [frames=8] [scale=2] [angle=7] [extra=0] [which=1] [wind=0]
-- A figure is a name in cast.lua, or the hero with gear: hero:plate.silver+greataxe.ember+kite+mount.wolf
-- A form of plates.lua needs no item, and a metal can follow it: hero:set.warden is a full set, and hero:body.fluted.silver+head.winged
-- has two pieces. The words are set, body, head, hands, legs, feet and steed, which is the armour of the mount.
-- A form of clothes.lua needs no item, and a dye or a colour can follow it: hero:tunic.moss3+tricorn.2f2a3a+hair.braids+beard.full
-- The words skin, shirt and tone take a number: the skin, the shirt and the colour of the hair. look adds any option: look.sign=sun
-- outfits:20 shows 20 people side by side in clothes by chance, and town:1 shows the people of the first town.
-- The rows are angles, rest, walk, run, gallop, blow, fall, sneak, roll, stop, fly, glide and bank, or the name of a movement, such as roar.
-- The row stop shows a runner who stops, and wind=2 is the wind of a storm, which blows to the left.
-- heavy@0.8/1.3 is a movement of 1.3 seconds with its blow at 0.8 seconds, roar@/1.1 has no blow, and hold:kneel is a pose that stays.
-- foe:walk shows a figure that has a foe, so a dragon opens its wings halfway. The row fall takes the time that the look gives.
-- fly:roar shows a movement in the air. The angles count clockwise from 0, the bottom of the screen.
-- extra and which set the fields with these names: the state of a body, such as lost heads, and the part that acts.
-- The pictures have the size of the handheld at scale 1. The tile on the ground is 1 tile large.
local ffi=require 'ffi'
package.path='games/thornkeep/?.lua;'..package.path
local S,M,Rig,Motion,Cast,H,X,Plates,Clothes=require 'sculpt',require 'models',require 'rig',require 'motion',require 'cast',require 'hero',require 'data',require 'plates',require 'clothes'
local floor,ceil,min,max,sin,cos,pi=math.floor,math.ceil,math.min,math.max,math.sin,math.cos,math.pi
local target=assert(arg[1],'Give the name of the PNG file')
local figures,rows,set=assert(arg[2],'Give the names of the figures'),'angles,walk,run,blow,fall',{frames=8,scale=2,angle=7,extra=false,which=false,wind=0}
for i=3,#arg do
  local k,v=arg[i]:match('^(%w+)=([%d%.]+)$')
  if k then assert(set[k]~=nil,k) set[k]=tonumber(v) else rows=arg[i] end
end
local function split(s,by) local l={} for q in s:gmatch('[^'..by..']+') do l[#l+1]=q end return l end

-- The parts of the body that a word of the hero syntax fills.
local parts={set={body='body',head='head',hands='hands',shins='legs',feet='feet'},body={body='body'},head={head='head'},hands={hands='hands'},legs={shins='legs'},feet={feet='feet'},steed={barding='steed'}}
-- Return the look of a figure and the fields of its entity.
local function find(name)
  local gear=name:match('^hero:?(.*)$')
  if not gear then
    local c=assert(Cast[name],'No figure with the name '..name)
    local def=X.creatures[name] or {}
    return M.look(c.model,c.o),{def={time=def.time or 1.2,fly=def.fly}}
  end
  local h,mount,more,trial={hero=true,style={skin=1,cut=1,beard=1,hair=3,shirt=2},gear={},def={time=1.2}},nil,{},{}
  local function number(list,name) for i,q in ipairs(list) do if q==name then return i end end return assert(tonumber(name),name) end
  local slots={body='body',shins='legs',over='over',hands='hands',feet='feet',mantle='cloak',head='head'}
  for _,q in ipairs(split(gear,'+')) do
    local id,mat=q:match('^([^.]+)%.?(.*)$')
    local part
    for k,l in pairs(Clothes.forms) do if l[id] and not X.items[id] then part=k end end
    -- A colour of six digits works like a dye.
    if mat:match('^%x%x%x%x%x%x$') and #mat==6 and not X.dyes[mat] then X.dyes[mat]={c=tonumber(mat,16)} end
    if id=='hair' then h.style.cut=number(Clothes.styles,mat)
    elseif id=='beard' then h.style.beard=number(Clothes.beards,mat)
    elseif id=='skin' or id=='shirt' then h.style[id]=tonumber(mat)
    elseif id=='tone' then h.style.hair=tonumber(mat)
    elseif id=='look' then local k,v=mat:match('^(%w+)=(.+)$') more[k]=tonumber(v) or v=='true' or v
    elseif part then X.items[id]={slot=slots[part],form=id} h.gear[slots[part]]={id=id,dye=mat~='' and mat or nil,n=1}
    elseif X.dyes[mat] then local d=assert(X.items[id],'No item with the name '..id) h.gear[d.slot]={id=id,dye=mat,n=1}
    elseif id=='mount' then mount=assert(Cast.mounts[mat],'No mount with the name '..mat)
    elseif id=='marks' then for _,it in pairs(h.gear) do if X.items[it.id].kind=='weapon' or X.items[it.id].slot=='shield' then it.marks={[mat]=X.mark[mat][4]} end end
    elseif parts[id] then
      local form,metal=mat:match('^([^.]+)%.?(.*)$')
      local found
      for part,slot in pairs(parts[id]) do
        if Plates.forms[part][form] then found=true trial[slot]={id=form,mat=metal~='' and metal or nil,n=1} end
      end
      assert(found,'No form with the name '..q)
    else local d=assert(X.items[id],'No item with the name '..id) h.gear[d.slot]={id=id,mat=mat~='' and mat or nil,n=1} end
  end
  for slot,it in pairs(trial) do h.gear[slot]=it X.items[it.id]=X.items[it.id] or {slot=slot,form=it.id} end
  local o=H.options(h)
  o.mount=mount and H.barded(mount,h.gear.steed)
  for k,v in pairs(more) do o[k]=v end
  return M.look('human',o),h
end
local function face(e,i) local a=i*pi/4 e.fx,e.fy=(cos(a)-sin(a))/math.sqrt(2),(cos(a)+sin(a))/math.sqrt(2) end
-- Copy the pose, because the module uses the same table again.
local function copy(a)
  local p={} for k,v in pairs(a.pose) do p[k]=v end
  p.past=ffi.new('float[27]') ffi.copy(p.past,a.pose.past,27*4)
  return {angle=a.angle,pose=p}
end
local speeds={walk=1.7,run=4.6,gallop=8}
-- Play one row with the rules of motion.lua and return the pictures.
local function film(name,row,look,e)
  if not look then look,e=find(name) end
  local list,n={},set.frames
  local now=0
  Motion.air=set.wind
  e.x,e.y,e.z,e.cool=0,0,0,0
  e.extra,e.which=set.extra or nil,set.which or nil
  local function step(dt) now=now+dt return Motion.update(e,look,now,64) end
  local foe=row:match('^foe:(.+)$')
  if foe then row,e.target=foe,{x=9,y=9} end
  local air=row:match('^fly:(.+)$')
  if air then row,e.air=air,60 elseif row=='fly' or row=='glide' or row=='bank' then e.air=60 end
  local id,at,time=row:match('^([%a_][%w_]*)@([%d%.]*)/([%d%.]+)$')
  id,at,time=id or row,tonumber(at),tonumber(time or 1)
  face(e,set.angle) step(0)
  if foe then for _=1,60 do step(1/60) end end
  if row=='angles' then for i=0,7 do face(e,i) e.figure=nil list[#list+1]=copy(step(0)) end
  elseif row=='rest' then for _=1,n do for _=1,floor(60/n*3.3) do step(1/60) end list[#list+1]=copy(e.figure) end
  elseif speeds[row] then
    local v=speeds[row]
    local function go() e.x,e.y=e.x+e.fx*v/60,e.y+e.fy*v/60 return step(1/60) end
    for _=1,60 do go() end
    -- Wait for the start of a stride, then take pictures at equal parts of it.
    local last=e.figure.step
    for _=1,600 do local a=go() if a.step<last then break end last=a.step end
    for k=0,n-1 do
      for _=1,600 do if floor(e.figure.step*n)==k%n then break end go() end
      list[#list+1]=copy(e.figure)
    end
  elseif row=='stop' then
    for _=1,60 do e.x,e.y=e.x+e.fx*4.6/60,e.y+e.fy*4.6/60 step(1/60) end
    for _=1,n do list[#list+1]=copy(e.figure) for _=1,6 do step(1/60) end end
  elseif row=='roll' then
    e.rollT,e.roll=.5,.5
    for _=1,n do for _=1,2 do e.roll=max(.001,e.roll-.5/n/2) e.x,e.y=e.x+e.fx*.04,e.y+e.fy*.04 step(1/60) end list[#list+1]=copy(e.figure) end
    e.roll=0
  elseif row=='fall' then e.body=true for k=0,n-1 do e.age=k/(n-1)*(look.falls or .6) for _=1,3 do step(1/60) end list[#list+1]=copy(e.figure) end
  elseif e.air and not air then
    e.glide,e.bank=row=='fly' and 0 or .8,row=='bank' and 1 or 0
    if e.hero then e.lean=e.bank end
    -- The way ahead lifts loose cloth.
    local function go() e.x,e.y=e.x+e.fx*9/60,e.y+e.fy*9/60 return step(1/60) end
    for _=1,60 do go() end
    for _=1,n do for _=1,row=='fly' and floor(60/look.flap/n+.5) or 12 do go() end list[#list+1]=copy(e.figure) end
  elseif row:match('^hold:') then e.hold=row:sub(6) for _=1,n do for _=1,8 do step(1/60) end list[#list+1]=copy(e.figure) end
  elseif row=='sneak' then e.sneak=true for _=1,30 do step(1/60) end for _=1,n do for _=1,8 do e.x,e.y=e.x+e.fx*.02,e.y+e.fy*.02 step(1/60) end list[#list+1]=copy(e.figure) end
  else
    local all
    if row=='blow' then
      if e.hero then local t=1.1 e.swingT,e.swingAt=t,t*Motion.contact all=t*Motion.contact+.35 else e.wind=e.def.time*Motion.wind all=e.wind+.4 end
    else
      assert(look.acts[id],'The figure '..name..' has no movement '..id)
      -- A movement such as wake goes on from the pose that it follows.
      if look.joins and look.joins[id] then e.hold=look.joins[id] for _=1,180 do step(1/120) end e.hold=nil end
      e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,at all=time
    end
    local taken=0
    for k=1,floor(all*120) do
      if e.wind then e.wind=e.wind-1/120 if e.wind<=0 then e.wind=nil end end
      if e.swingAt then e.swingAt=e.swingAt-1/120 end
      if e.pose then e.pose=max(0,e.pose-1/120) end
      step(1/120)
      if k/(all*120)>=(taken+.5)/n and taken<n then taken=taken+1 list[#list+1]=copy(e.figure) end
    end
  end
  return look,list
end

local out=ffi.new('tk_shape[?]',4096)
local sheet,labels={},{}
print(('%-34s %-12s %6s %6s %6s %6s'):format('figure','row','shapes','width','height','depth'))
for _,name in ipairs(split(figures,',')) do for _,row in ipairs(split(rows,',')) do
  local look,list=nil,{}
  local crowd,count=name:match('^(%a+):(%d+)$')
  if crowd=='outfits' or crowd=='town' then
    -- One picture for each person, and each one is in another part of the movement.
    local people=require('wardrobe')[crowd=='town' and 'street' or 'chance'](tonumber(count))
    set.frames=#people
    for i,o in ipairs(people) do
      local l=M.look('human',o)
      local _,q=film(name,row,l,{def={time=1.2}})
      if not look or l.shapes>look.shapes then look=l end
      list[i]=q[(i-1)%#q+1] list[i].look=l
    end
  else look,list=film(name,row) end
  local x0,y0,x1,y1,deep=1e9,1e9,-1e9,-1e9,0
  for _,q in ipairs(list) do
    local n=M.trace(q.look or look,q.angle,q.pose,out,0)
    local a,b,c,d=Rig.bounds()
    x0,y0,x1,y1=min(x0,a),min(y0,b),max(x1,c),max(y1,d)
    for i=0,n-1 do if out[i].a<32 then deep=max(deep,math.abs(out[i].az),math.abs(out[i].bz)) end end
  end
  print(('%-34s %-12s %6d %6d %6d %6d'):format(name,row,look.shapes,x1-x0,y1-y0,deep))
  if x1-x0>1020 or y1-y0>508 or deep>250 then print('  LIMIT: a picture is at most 1024 by 512 pixels, with a depth of 250') end
  local w,h=ceil(x1-x0)+20,ceil(y1-y0)+20
  local strip={w=w,h=h,label=name..'  '..row}
  for k,q in ipairs(list) do
    local c=S.new(w,h,floor(10-x0),floor(10-y0))
    S.clear(c) S.face(c,0)
    S.paint(c,out,0,M.trace(q.look or look,q.angle,q.pose,out,0))
    S.outline(c)
    strip[k]=c
  end
  sheet[#sheet+1]=strip
end end
local W,HH=0,0
for _,q in ipairs(sheet) do W=max(W,q.w*#q) q.y=HH+18 HH=HH+q.h+18 end
W=max(W,320)
local img=ffi.new('uint8_t[?]',W*HH*3)
for i=0,W*HH-1 do img[i*3],img[i*3+1],img[i*3+2]=92,112,80 end
for _,strip in ipairs(sheet) do for k,c in ipairs(strip) do
  local ox=(k-1)*strip.w
  for y=0,c.h-1 do for x=0,c.w-1 do
    local i,j=(y*c.w+x)*4,((strip.y+y)*W+ox+x)*3
    -- The tile that carries the figure.
    local u,v=(x+.5-c.ox)/32,(y+.5-c.oy)/16
    local r=math.abs(u)+math.abs(v)
    if r<1 then local s=r>.94 and .8 or .92 img[j],img[j+1],img[j+2]=92*s,112*s,80*s end
    if c.px[i+3]>12 then img[j],img[j+1],img[j+2]=c.px[i],c.px[i+1],c.px[i+2]
    elseif c.px[i+3]>0 then for b=0,2 do img[j+b]=img[j+b]+(c.px[i+b]-img[j+b])*min(1,c.px[i+3]/12) end end
  end end
end end
local ppm=os.tmpname()
local f=assert(io.open(ppm,'wb')) f:write(('P6\n%d %d\n255\n'):format(W,HH)) f:write(ffi.string(img,W*HH*3)) f:close()
local k=set.scale
local pipe=io.popen("fc-match -f '%{file}' monospace")
local font=pipe:read('*l') pipe:close()
local cmd={('magick ppm:%s -filter point -resize %d%% -fill white %s -pointsize %d'):format(ppm,k*100,font and "-font '"..font.."'" or '',12*max(1,k*.75))}
for _,q in ipairs(sheet) do cmd[#cmd+1]=(' -annotate +6+%d "%s"'):format((q.y-4)*k,q.label) end
cmd[#cmd+1]=' '..("PNG24:'%s'"):format(target)
local ok=os.execute(table.concat(cmd))
os.remove(ppm)
assert(ok==0 or ok==true,'ImageMagick could not write '..target)
print(('%s: %d by %d pixels'):format(target,W*k,HH*k))

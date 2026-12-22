-- Bake the hero from the gear that the hero wears. The work spreads over many frames and uploads once.
local ffi=require 'ffi'
local S,M,C,R,X=require 'sculpt',require 'models',require 'cast',require 'render',require 'data'
local H={}
H.skins={0xf0c8a4,0xe6b088,0xc98a5e,0xa06a44,0x8f5a3c,0x5f3a28}
H.hairs={0x2a1a1a,0x5a3a22,0xa8562c,0xd9a34a,0xe8e8f0,0x7a2430,0x3a5a7a}
H.shirts={0x9a6a3c,0x4a6a8a,0x5a8a4a,0x9a3a4a,0x7a4a8a,0x4a4a54,0xd8d0c0}
H.cuts={'Short','Long','Bald','Short, beard','Long, beard'}
local metals={copper=0xd98a4e,iron=0xb9c4d6,silver=0xe8f0ff,ember=0xff8a4a,frost=0x8ae0ff}
local surface=S.new(60,64,30,52)
local strip,pixels,preview,previewData
local job
function H.options(h)
  local st=h.style
  local shirt=H.shirts[st.shirt or 1]
  local o={skin=H.skins[st.skin or 1],shirt=shirt,legs=0x4a4238,hair=st.cut~=3 and H.hairs[st.hair or 1] or nil,long=st.cut==2 or st.cut==5 or nil,beard=(st.cut or 1)>=4 and H.hairs[st.hair or 1] or nil,belt=0x4a2a1a}
  local gear=h.gear or {}
  local function tone(it) return metals[it.mat or 'iron'] end
  local b=gear.body
  if b then
    local id=b.id
    if id=='robe' then o.robe,o.trim=shirt,0xf0c850
    elseif id=='leather' then o.chest,o.sleeve=0x8a5a34,shirt o.shirt=0x8a5a34
    elseif id=='studded' then o.shirt,o.chest,o.pauldron,o.sleeve=0x6a4a38,0x6a4a38,0x9a7a58,shirt o.trim=0xd8d8e0
    elseif id=='ringmail' then o.shirt,o.chest=0x8a94a8,tone(b) o.sleeve=shirt
    elseif id=='chainmail' then o.shirt,o.sleeve,o.chest=0x7a8498,0x7a8498,tone(b) o.pauldron=tone(b)
    elseif id=='plate' then o.shirt,o.sleeve,o.chest,o.pauldron,o.greave,o.legs=0x8a94a8,0x8a94a8,tone(b),tone(b),tone(b),0x5a6478
    elseif id=='drakescale' then o.shirt,o.sleeve,o.chest,o.pauldron,o.greave=0xb8403a,0xb8403a,0xe0603a,0xf07a3a,0x9a3a34 end
  end
  local c=gear.head
  if c then
    local kind=({cap='cap',hood='hood',hat='hat',helm='helm',greathelm='great',drakehelm='dragon'})[c.id]
    o.helm=kind o.helmc=c.id=='cap' and 0x7a5238 or c.id=='hood' and shirt or c.id=='hat' and shirt or c.id=='drakehelm' and 0xd8403a or tone(c)
  end
  if gear.cloak then o.cloak=0x9a2f4a end
  if gear.shield then o.shield=gear.shield.id=='kite' and 0xa83a4a or 0x7a5238 end
  local w=gear.weapon
  if w and not h.shade then
    local d=X.items[w.id]
    o.weapon=d.style o.metal=d.style=='bow' and 0xb07a44 or d.style=='staff' and 0x74e2ff or tone(w)
    o.glow=(w.mat=='ember' or w.mat=='frost' or w.marks and (w.marks.fire or w.marks.cold)) and true or nil
    if d.style=='staff' then o.cast=true end
    if d.ammo then o.quiver=true end
  end
  if h.mount then o.mount=C.mounts[X.mounts[h.mount].id] end
  return o
end
local function draw(o,d,f)
  S.clear(surface) S.face(surface,d*math.pi/4)
  M[o.mount and 'rider' or 'human'](surface,o,f)
  S.outline(surface)
end
local function start(h)
  if not strip then strip=love.image.newImageData(540,320) pixels=ffi.cast('uint8_t*',strip:getFFIPointer()) end
  job={o=H.options(h),i=0}
end
function H.step(n)
  if not job then return end
  for _=1,n do
    local d,f=math.floor(job.i/9),job.i%9
    draw(job.o,d,f+1)
    for y=0,63 do ffi.copy(pixels+((d*64+y)*540+f*60)*4,surface.px+y*60*4,240) end
    job.i=job.i+1
    if job.i>=45 then job=nil R.image:replacePixels(strip,1,1,0,0) return true end
  end
end
function H.update(h,n) if h.dirty then h.dirty=nil start(h) end H.step(n or 1) end
function H.now(h) h.dirty=nil start(h) while job do H.step(9) end end
-- One picture for the menus.
function H.preview(h,dir)
  draw(H.options(h),dir or 1,1)
  if not previewData then previewData=love.image.newImageData(60,64) end
  ffi.copy(previewData:getFFIPointer(),surface.px,60*64*4)
  if preview then preview:replacePixels(previewData) else preview=love.graphics.newImage(previewData) preview:setFilter('nearest','nearest') end
  H.image=preview
  return preview
end
return H

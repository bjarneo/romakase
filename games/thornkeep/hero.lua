-- The look of the hero follows the style and the gear.
local M,C,X=require 'models',require 'cast',require 'data'
local H={}
H.skins={0xf0c8a4,0xe6b088,0xc98a5e,0xa06a44,0x8f5a3c,0x5f3a28}
H.hairs={0x2a1a1a,0x5a3a22,0xa8562c,0xd9a34a,0xe8e8f0,0x7a2430,0x3a5a7a}
H.shirts={0x9a6a3c,0x4a6a8a,0x5a8a4a,0x9a3a4a,0x7a4a8a,0x4a4a54,0xd8d0c0}
H.cuts={'Short','Long','Bald','Short, beard','Long, beard'}
local metals={copper=0xd98a4e,iron=0xb9c4d6,silver=0xe8f0ff,ember=0xff8a4a,frost=0x8ae0ff}
local tips={sword=17,mace=14,hammer=15,axe=14,double=14,staff=15,spear=20,knife=8}
-- fallen describes the body that the hero leaves behind. mount is the number of the mount.
function H.options(h,mount,fallen)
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
    elseif id=='plate' then
      o.shirt,o.sleeve,o.chest,o.pauldron,o.greave,o.legs=0x788091,0x545563,tone(b),tone(b),tone(b),0x424456
      o.bracer,o.glove=tone(b),0x60412c
    elseif id=='drakescale' then o.shirt,o.sleeve,o.chest,o.pauldron,o.greave=0xb8403a,0xb8403a,0xe0603a,0xf07a3a,0x9a3a34 end
  end
  local c=gear.head
  if c then
    local kind=({cap='cap',hood='hood',hat='hat',helm='helm',greathelm='great',drakehelm='dragon'})[c.id]
    o.helm=kind o.helmc=c.id=='cap' and 0x7a5238 or c.id=='hood' and shirt or c.id=='hat' and shirt or c.id=='drakehelm' and 0xd8403a or tone(c)
  end
  if gear.cloak then o.cloak=0xc12129 end
  if gear.shield then
    o.kite=gear.shield.id=='kite'
    o.shield=o.kite and 0xb41f27 or 0x7a5238
  end
  local w=gear.weapon
  if w and (fallen or not h.shade) then
    local d=X.items[w.id]
    o.weapon=d.style o.metal=d.style=='bow' and 0xb07a44 or d.style=='staff' and 0x74e2ff or tone(w)
    o.tip=tips[d.style]
    o.glow=(w.mat=='ember' or w.mat=='frost' or w.marks and (w.marks.fire or w.marks.cold)) and true or nil
    if d.ammo then o.quiver=true end
  end
  if mount then o.mount=C.mounts[X.mounts[mount].id] end
  return o
end
-- Keep one look on foot and one for each mount. A change of gear or of the realm clears them.
local looks={}
function H.look(h,mount)
  if h.dirty then h.dirty=nil looks={} end
  mount=mount or h.mount
  local k=mount or 0
  local look=looks[k]
  if not look then look=M.look('human',H.options(h,mount)) looks[k]=look end
  return look
end
-- Record the look on a mount before the hero rides it. Return false when it is ready.
function H.ready(h,mount)
  if h.dirty or looks[mount] then return false end
  H.look(h,mount)
  return true
end
function H.fallen(h) return M.look('human',H.options(h,nil,true)) end
return H

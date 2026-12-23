-- The look of the hero follows the style and the gear.
local M,C,X,Arms=require 'models',require 'cast',require 'data',require 'arms'
local H={}
local min=math.min
H.skins={0xf0c8a4,0xe6b088,0xc98a5e,0xa06a44,0x8f5a3c,0x5f3a28}
H.hairs={0x2a1a1a,0x5a3a22,0xa8562c,0xd9a34a,0xe8e8f0,0x7a2430,0x3a5a7a}
H.shirts={0x9a6a3c,0x4a6a8a,0x5a8a4a,0x9a3a4a,0x7a4a8a,0x4a4a54,0xd8d0c0}
H.cuts={'Short','Long','Bald','Short, beard','Long, beard'}
local metals={copper=0xd98a4e,iron=0xb9c4d6,silver=0xe8f0ff,ember=0xff8a4a,frost=0x8ae0ff}
-- The guard and the pommel have a second metal, and the streak behind a blade shows its metal from far away.
-- The sign on a shield is light on its dark field.
local fittings={copper=0x6a5a62,iron=0xc8963c,silver=0xf0b93a,ember=0x54404c,frost=0x4a78c0}
local crests={copper=0xf0bc84,iron=0xe0a83c,silver=0xf0b93a,ember=0xffc04a,frost=0xcdeeff}
local streaks={copper=0xff9466,iron=0xffffff,silver=0xb4ccff,ember=0xff8420,frost=0x6ad4ff}
local venom=0x86f04a
-- A burning weapon and a cold one give light by night: the colour and the size.
local lights={flame={255,104,32,58,fire=true},mist={70,150,255,54}}
-- fallen describes the body that the hero leaves behind. mount is the number of the mount.
function H.options(h,mount,fallen)
  local st=h.style
  local shirt=H.shirts[st.shirt or 1]
  local o={skin=H.skins[st.skin or 1],shirt=shirt,legs=0x4a4238,hair=st.cut~=3 and H.hairs[st.hair or 1] or nil,long=st.cut==2 or st.cut==5 or nil,beard=(st.cut or 1)>=4 and H.hairs[st.hair or 1] or nil,belt=0x4a2a1a}
  local gear=h.gear or {}
  local function tone(it) return metals[it.mat or 'iron'] end
  local function hot(it) return (it.mat=='ember' or it.mat=='frost') and true or nil end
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
  local q=gear.shield
  if q then
    o.board=X.items[q.id].shape or q.id
    o.shield,o.rim,o.crest,o.rimGlow=Arms.guard(o.board).field,tone(q),crests[q.mat or 'iron'],hot(q)
    o.wards=0
    for _ in pairs(q.marks or {}) do o.wards=min(3,o.wards+1) end
  end
  local w=gear.weapon
  if w and (fallen or not h.shade) then
    local d=X.items[w.id]
    local mat,marks=w.mat or 'iron',w.marks or {}
    o.weapon,o.shape=d.style,d.shape or w.id
    local row=Arms.find(d.style,o.shape)
    -- Wood and crystal keep their colour. Only the metal of heat and cold changes them.
    o.metal=not hot(w) and row.stuff or tone(w)
    o.fit=fittings[mat]
    o.flame,o.mist=(mat=='ember' or marks.fire) and true or nil,(mat=='frost' or marks.cold) and true or nil
    o.glow=o.flame or o.mist
    o.runes=0
    for _ in pairs(marks) do o.runes=min(3,o.runes+1) end
    o.venom=(h.venom or 0)>0 or nil
    if not d.ammo then o.tip,o.streak=row.tip,o.venom and venom or d.style=='staff' and o.metal or row.streak or streaks[mat] end
    if d.ammo then o.quiver=true end
  end
  if mount then o.mount=C.mounts[X.mounts[mount].id] end
  return o
end
-- Give a look the light of its weapon.
local function lit(look) look.light=look.m.flame and lights.flame or look.m.mist and lights.mist or nil return look end
-- Keep one look on foot and one for each mount, and the same looks with venom on the blade. A change of gear or of the realm clears them.
local looks={}
local function key(h,mount) return (mount or 0)+((h.venom or 0)>0 and .5 or 0) end
function H.look(h,mount)
  if h.dirty then h.dirty=nil looks={} end
  mount=mount or h.mount
  local k=key(h,mount)
  local look=looks[k]
  if not look then look=lit(M.look('human',H.options(h,mount))) looks[k]=look end
  return look
end
-- Record the look on a mount before the hero rides it. Return false when it is ready.
function H.ready(h,mount)
  if h.dirty or looks[key(h,mount)] then return false end
  H.look(h,mount)
  return true
end
function H.fallen(h) return M.look('human',H.options(h,nil,true)) end
-- The look of a weapon or a shield that lies on the ground. Other items have no model, so they show their icon.
function H.lying(item)
  local slot=X.items[item.id].slot
  if slot=='weapon' or slot=='shield' then return lit(M.look('lying',H.options({style={},gear={[slot]=item}},nil,true))) end
end
-- The look of an arrow in flight. It burns, freezes or drips like the bow of its source. Without a shot, it is an arrow that sticks in the ground.
local heads={plain=0xd4dcea,flame=0xff9a3a,mist=0x8ae8ff,venom=0x9aff5a}
local arrows={}
function H.arrow(shot)
  local q=shot and shot.source
  local look=q and (q.hero and H.look(q) or q.look)
  local m,o=look and look.m or {},shot and shot.o or {}
  local id=m.held and m.held.style=='cross' and 'bolt' or 'arrow'
  local hot=(m.drip or o.poison) and 'venom' or (m.flame or o.fire) and 'flame' or (m.mist or o.cold) and 'mist' or 'plain'
  local key=shot and id..hot or 'stuck'
  if not arrows[key] then arrows[key]=lit(M.look('lying',{weapon=id,shape=id,metal=heads[hot],[hot]=true,stuck=not shot})) end
  return arrows[key]
end
return H

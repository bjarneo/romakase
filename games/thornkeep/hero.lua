-- The look of the hero follows the style and the gear.
local M,C,X,Arms,Plates,Clothes=require 'models',require 'cast',require 'data',require 'arms',require 'plates',require 'clothes'
local Rig,Faces=require 'rig',require 'faces'
local H={}
local min,floor=math.min,math.floor
H.skins={0xf0c8a4,0xe6b088,0xc98a5e,0xa06a44,0x8f5a3c,0x5f3a28}
-- The natural colours of hair. The number of a colour is in the saves, so a new one goes to the end.
H.hairs={0x2a1a1a,0x5a3a22,0xa8562c,0xd9a34a,0xe8e8f0,0x7a2430,0x3a5a7a,0x141018,0x7a4a28,0xf0d088,0xc8a060,0x8a8a92}
H.shirts={0x9a6a3c,0x4a6a8a,0x5a8a4a,0x9a3a4a,0x7a4a8a,0x4a4a54,0xd8d0c0}
-- The names of the hair and of the beards, in the order of the lists in clothes.lua.
H.faces,H.eyes=Faces.list,Faces.eyes
H.cuts,H.beards={},{}
for i,id in ipairs(Clothes.styles) do H.cuts[i]=Clothes.label[id] end
for i,id in ipairs(Clothes.beards) do H.beards[i]=Clothes.label['beard_'..id] end
-- Return the numbers of the hair and of the beard. A hero from before the beards had their own row has them in one number:
-- 4 was short hair with a beard, and 5 was long hair with a beard.
function H.hair(st)
  local cut,chin=st.cut or 1,st.beard
  if not chin then if cut==4 or cut==5 then cut,chin=cut-3,3 else chin=1 end end
  return cut,chin
end
-- Return the colour of the hair, and the one of the shirt. hue and tint are the dyes that the player chose for them.
local function paint(id,c) local q=id and X.dyes and X.dyes[id] return q and q.c+(Rig.finish[q.finish] or 0)*16777216 or c end
function H.hairOf(st) return paint(st.hue,H.hairs[st.hair or 1]) end
function H.shirtOf(st) return paint(st.tint,H.shirts[st.shirt or 1]) end
local metals={copper=0xd98a4e,iron=0xb9c4d6,silver=0xe8f0ff,ember=0xff8a4a,frost=0x8ae0ff}
-- The guard and the pommel have a second metal, and the streak behind a blade shows its metal from far away.
-- The sign on a shield is light on its dark field.
local fittings={copper=0x6a5a62,iron=0xc8963c,silver=0xf0b93a,ember=0x54404c,frost=0x4a78c0}
local crests={copper=0xf0bc84,iron=0xe0a83c,silver=0xf0b93a,ember=0xffc04a,frost=0xcdeeff}
local streaks={copper=0xff9466,iron=0xffffff,silver=0xb4ccff,ember=0xff8420,frost=0x6ad4ff}
-- A metal of a pack brings its own colours.
for _,m in ipairs(X.metals) do if m.hue then metals[m.id],fittings[m.id],crests[m.id],streaks[m.id]=m.hue,m.fit,m.fit,m.streak end end
local venom=0x86f04a
-- A burning weapon and a cold one give light by night: the colour and the size.
local lights={flame={255,104,32,58,fire=true},mist={70,150,255,54},ember={255,120,48,30}}
local function tone(it) return metals[it.mat or 'iron'] end
-- The form of a piece gives its shape. An item without a form has the name of its form.
-- A guise gives an item the form of another item for the same slot.
local names={greathelm='great',drakehelm='dragon'}
local function guise(it) local d=X.items[it.guise] return d and d.slot==X.items[it.id].slot and it.guise or it.id end
local function shape(it) local id=guise(it) return X.items[id].form or names[id] or id end
-- Return the part and the form of a piece of armour in plates.lua. Another item returns nothing.
local parts={body='body',head='head',hands='hands',legs='shins',feet='feet',steed='barding'}
function H.form(it)
  local part=parts[X.items[it.id].slot]
  local form=part and shape(it)
  if form and Plates.forms[part][form] then return part,form end
end
-- The part of the body that a slot dresses, for the forms in clothes.lua.
local sewn={body='body',legs='shins',over='over',hands='hands',feet='feet',cloak='mantle',head='head'}
-- The items of the first version that are cloth, but have no form in clothes.lua.
local plain={robe='body',cloth='body',cloak='mantle'}
-- Return the part that an item of cloth dresses. Armour, weapons and jewels return nil.
function H.cloth(it)
  local part=sewn[X.items[it.id].slot]
  local id=shape(it)
  return part and (Clothes.forms[part][id] or plain[id]==part) and part or nil
end
-- Return the dye of an item, how much of it the item takes, and if the item is metal. Cloth takes the whole dye, leather most of it
-- and metal the least. A rare dye covers leather and metal better. An item with a guise takes the dye like the item that it looks like.
function H.dye(it)
  local q=it.dye and X.dyes and X.dyes[it.dye]
  if not q then return end
  local metal=not H.cloth(it) and (X.items[it.guise] or X.items[it.id]).metal
  local k=H.cloth(it) and 1 or metal and .6 or .72
  return q,q.rare and (1+k)/2 or k,metal
end
-- Return a colour with the dye of an item. A rare dye also gives its finish. whole is true for paint, such as the field of a shield.
local function dyed(it,c,whole)
  local q,k,metal=H.dye(it)
  if not q then return c end
  local d=q.c
  if whole then k=1 elseif metal then
    -- The dye lies on metal like glass, so bright steel becomes red and not pink.
    local x,y,z=floor(c/65536)%256*floor(d/65536),floor(c/256)%256*(floor(d/256)%256),c%256*(d%256)
    d=Clothes.mix(d,floor(x/255)*65536+floor(y/255)*256+floor(z/255),.5)
  end
  return Clothes.mix(c%16777216+(Rig.finish[q.finish] or 0)*16777216,d,k)
end
H.dyed=dyed
-- The options of the mount with this number. cloth is the number of a cloth in X.cloths below the saddle, or nil.
-- The recorded picture of a mount belongs to its table of options, so each mount has one table for each cloth.
local tacks={}
function H.tack(mount,cloth)
  local o,q=C.mounts[X.mounts[mount].id],cloth and X.cloths[cloth]
  if not q then return o end
  local list=tacks[mount] or {}
  tacks[mount]=list
  if not list[cloth] then
    local t={}
    for k,v in pairs(o) do t[k]=v end
    -- A dragon wears its cloth on top. The other mounts have it below the leather.
    if o.model=='dragon' then t.saddle,t.trim=q.c,q.trim else t.saddle,t.cloth,t.trim=o.saddle or 0x60321f,q.c,q.trim end
    list[cloth]=t
  end
  return list[cloth]
end
-- The options of the mount with this number for the hero h: its saddle, the cloth of the steed p, and the armour of a steed.
-- H.barded(options,item) adds that armour, when the game has it. Only the chosen steed wears it.
local function dressed(h,mount,p)
  local o=H.tack(mount,p and p.cloth)
  local it=(not p or h.steed==p.mob) and h.gear and h.gear.steed
  return it and H.barded and H.barded(o,it) or o
end
-- fallen describes the body that the hero leaves behind. mount is the number of the mount, and 0 is the look on foot of a hero who rides.
function H.options(h,mount,fallen)
  local st=h.style
  local shirt=H.shirtOf(st)
  local cut,chin=H.hair(st)
  local hair=H.hairOf(st)
  local o={skin=H.skins[st.skin or 1],shirt=shirt,legs=0x4a4238,hair=Clothes.styles[cut]~='bald' and hair or nil,style=Clothes.styles[cut],beard=chin>1 and hair or nil,whiskers=Clothes.beards[chin],belt=0x4a2a1a,face=st.face or 1,eye=Faces.eyes[st.eye or 1][2]}
  local gear=h.gear or {}
  local function hot(it) return (it.mat=='ember' or it.mat=='frost') and true or nil end
  -- Give a piece of armour its option, such as helm. helmc is its colour and helmf its second metal. Without them, the form has its own colours.
  -- An unknown form changes nothing, so the body below it shows.
  local function wear(part,it,form)
    local row,name=Plates.forms[part][form],Plates.option[part]
    if not row then return end
    o[name]=form
    if it.dye or not row.c then o[name..'c']=dyed(it,row.c or tone(it)) end
    if not row.f then o[name..'f']=fittings[it.mat or 'iron'] end
  end
  local b=gear.body
  if b then
    local id=shape(b)
    if id=='robe' then o.robe,o.trim=dyed(b,shirt),0xf0c850 o.shirt=o.robe
    elseif id=='cloth' then o.armor,o.armorc,o.armorf='shirt',dyed(b,shirt),0xe8dfc8
    else wear('body',b,id) end
  end
  for part,slot in pairs{hands='hands',shins='legs',feet='feet'} do local it=gear[slot] if it then wear(part,it,shape(it)) end end
  local c=gear.head
  if c then
    wear('head',c,shape(c))
  end
  -- A cloak can have a colour of its own in the field hue of its row.
  if gear.cloak and shape(gear.cloak)=='cloak' then o.cloak=dyed(gear.cloak,X.items[gear.cloak.id].hue or 0xc12129) end
  -- The pieces of clothes.lua. A dye changes the cloth, and the second colour of the piece must stand out from it.
  for slot,part in pairs(sewn) do
    local it=gear[slot]
    local id=it and shape(it)
    local row=id and Clothes.forms[part][id]
    if row and not (slot=='head' and o.helm) then
      local name=part=='body' and 'armor' or part=='head' and 'helm' or part
      o[Clothes.option[part]]=id
      -- A hood without a dye has the colour of the shirt.
      o[name..'c']=dyed(it,id=='hood' and shirt or row.c)
      o[name..'f']=it.dye and row.f and Clothes.trim(o[name..'c'],row.f) or row.f
    end
  end
  for _,it in pairs(gear) do if it.dye and X.dyes and (X.dyes[it.dye] or {}).finish=='ember' then o.embers=true end end
  local q=gear.shield
  if q then
    local id=guise(q)
    o.board=X.items[id].shape or id
    o.shield,o.rim,o.crest,o.rimGlow=dyed(q,Arms.guard(o.board).field,true),tone(q),crests[q.mat or 'iron'],hot(q)
    o.wards=0
    for _ in pairs(q.marks or {}) do o.wards=min(3,o.wards+1) end
    -- A torch that lies on the ground does not burn.
    o.out=q.out or fallen or nil
  end
  local w=gear.weapon
  if w and (fallen or not h.shade) then
    local d=X.items[w.id]
    local mat,marks=w.mat or 'iron',w.marks or {}
    o.weapon,o.shape=d.style,d.shape or w.id
    -- A guise changes the shape, but not the way to fight.
    local other=X.items[w.guise]
    if other and other.style==d.style then o.shape=other.shape or w.guise end
    local row=Arms.find(d.style,o.shape)
    -- Wood and crystal keep their colour. Only the metal of heat and cold changes them.
    o.metal=not hot(w) and row.stuff or tone(w)
    o.fit=dyed(w,fittings[mat])
    o.flame,o.mist=(mat=='ember' or marks.fire) and true or nil,(mat=='frost' or marks.cold) and true or nil
    o.glow=o.flame or o.mist
    o.runes=0
    for _ in pairs(marks) do o.runes=min(3,o.runes+1) end
    o.venom=(h.venom or 0)>0 or nil
    if not d.ammo then o.tip,o.streak=row.tip,o.venom and venom or d.style=='staff' and o.metal or row.streak or streaks[mat] end
    if d.ammo then o.quiver=true end
  end
  if (mount or 0)>0 then o.mount=dressed(h,mount,h.steeds and h.steeds[X.mounts[mount].mob]) end
  return o
end
-- Put the armour it on a mount with the options q. The look of a mount belongs to its table of options, so each pair has one table.
-- Only the plan beast has a place for the plates, and they cover its saddle, its bags and its bristles.
local barded=setmetatable({},{__mode='k'})
function H.barded(q,it)
  if not it or (q.model or 'beast')~='beast' then return q end
  local list=barded[q] or {}
  barded[q]=list
  local form,mat=X.items[guise(it)].form or 'steel',it.mat or 'iron'
  local key=form..mat..(it.dye or '')
  if not list[key] then
    local o={}
    for k,v in pairs(q) do o[k]=v end
    o.saddle,o.pack,o.reins,o.fur,o.ridge=nil,nil,nil,nil,nil
    o.barding=form
    local row=Plates.forms.barding[form] or Plates.forms.barding.steel
    if it.dye or not row.c then o.bardc=dyed(it,row.c or tone(it)) end
    if not row.f then o.bardf=fittings[mat] end
    o.plated=true
    list[key]=o
  end
  return list[key]
end
-- Give a look the light of its weapon or of its burning cloth. The row of a weapon can have a light of its own.
-- A look without one keeps the light of the mount.
local function lit(look,it) look.light=it and X.items[it.id].light or look.m.flame and lights.flame or look.m.mist and lights.mist or look.o.embers and lights.ember or look.light return look end
-- Keep one look on foot and one for each mount, and the same looks with venom on the blade. A change of gear or of the realm clears them.
local looks={}
local function key(h,mount) return (mount or 0)+((h.venom or 0)>0 and .5 or 0) end
function H.look(h,mount)
  if h.dirty then h.dirty=nil looks={} end
  mount=mount or h.mount
  local k=key(h,mount)
  local look=looks[k]
  if not look then look=lit(M.look('human',H.options(h,mount)),h.gear and h.gear.weapon) looks[k]=look end
  return look
end
-- Record the look on a mount before the hero rides it. Return false when it is ready.
function H.ready(h,mount)
  if h.dirty or looks[key(h,mount)] then return false end
  H.look(h,mount)
  return true
end
-- The look of a steed of the hero h on the ground. It wears its saddle, and nobody holds the reins.
local led={}
function H.led(h,p)
  local o=dressed(h,X.creatures[p.mob].ride,p)
  if not led[o] then
    local q=o
    if o.ridden then q={} for k,v in pairs(o) do q[k]=v end q.ridden=nil end
    led[o]=M.look(o.model or 'beast',q)
  end
  return led[o]
end
-- Record the look of a steed on the ground before it comes. Return false when it is ready.
function H.leading(h,p)
  if led[dressed(h,X.creatures[p.mob].ride,p)] then return false end
  H.led(h,p)
  return true
end
function H.fallen(h) return M.look('human',H.options(h,nil,true)) end
-- The options of one item without a person.
function H.alone(item)
  local slot=X.items[item.id].slot
  return slot=='steed' and H.barded({},item) or H.options({style={},gear={[slot]=item}},nil,true)
end
-- The look of a weapon, a shield, a piece of armour or a piece of cloth that lies on the ground. Other items have no model, so they show their icon.
function H.lying(item)
  local slot=X.items[item.id].slot
  if slot=='weapon' or slot=='shield' then return lit(M.look('lying',H.alone(item)),slot=='weapon' and item) end
  local plate,part=H.form(item),H.cloth(item)
  if not plate and not part then return end
  local o=H.alone(item)
  o.piece,o.alone=plate,not plate and part or nil
  return M.look(plate and 'piece' or 'folded',o)
end
-- The look of an arrow in flight. It burns, freezes or drips like the bow of its source. Without a shot, it is an arrow that sticks in the ground.
local heads={plain=0xd4dcea,flame=0xff9a3a,mist=0x8ae8ff,venom=0x9aff5a}
local arrows={}
function H.arrow(shot)
  local q=shot and shot.source
  local look=q and (q.hero and H.look(q) or q.look)
  local m,o=look and look.m or {},shot and shot.o or {}
  -- Some bodies keep a number in held.
  local id=type(m.held)=='table' and m.held.style=='cross' and 'bolt' or 'arrow'
  local hot=(m.drip or o.poison) and 'venom' or (m.flame or o.fire) and 'flame' or (m.mist or o.cold) and 'mist' or 'plain'
  local key=shot and id..hot or 'stuck'
  if not arrows[key] then arrows[key]=lit(M.look('lying',{weapon=id,shape=id,metal=heads[hot],[hot]=true,stuck=not shot})) end
  return arrows[key]
end
return H

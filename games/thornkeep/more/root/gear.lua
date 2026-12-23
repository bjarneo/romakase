-- The powers of two rewards. The Rootwood Plate closes wounds while its wearer stands still, and roots hold his feet in the ground.
-- The Green Staff grows a leaf for each spell. The fifth leaf heals the hero and his friends near him.
local V={leaves=0}
local min,abs=math.min,math.abs
function V.game(G,C,R)
  local X,World=C.X,C.World
  R.gear=V
  local spell,mana,x,y,still
  local function worn(slot,k) local it=G.hero.gear and G.hero.gear[slot] local d=it and X.items[it.id] return d and d[k] end
  local function heal()
    local h=G.hero
    local n=22+h.stat.wit*.35
    G.heal(n)
    for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and (m.pet or m.def.kind=='ally') and C.far(m,h.x,h.y)<6 and m.hp<m.max then m.hp=min(m.max,m.hp+n) G.float(m,'+'..math.floor(n),C.GOOD) end end
    G.burst(h.x,h.y,h.z+26,22,170,230,110,1.8,{up=-4,life=1.3}) G.sound('heal')
  end
  G.on('update',function(dt)
    local h=G.hero
    local c=h.casting
    if c then if c~=spell then spell,mana=c,h.mana end
    elseif spell then
      -- A spell that breaks costs no mana, and it grows no leaf.
      if h.mana<mana-1 and worn('weapon','leafing') then
        V.leaves=V.leaves+1
        if V.leaves>=5 then V.leaves=0 heal() end
      end
      spell=nil
    end
    if V.leaves>0 and not worn('weapon','leafing') then V.leaves=0 end
    if x==h.x and y==h.y and not h.shade and not h.mount and h.hp>0 then still=(still or 0)+dt else still=0 end
    x,y=h.x,h.y
    if still>1 and h.hp<h.max and (h.poisonT or 0)<=0 and worn('body','rooted') then
      local calm=G.quiet>5 and 1 or .25
      h.hp=min(h.max,h.hp+dt*((.35+(h.sum.regen or 0)*.4)*(.4+calm)+1.2))
    end
  end)
  local function clear() V.leaves,spell,still=0,nil,0 end
  G.on('new',clear) G.on('load',clear)
end
return V

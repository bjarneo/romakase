-- The bow of the hero. A kappa that greets him must bow too, and an elf likes a guest with good manners.
-- Anywhere else, the hero bows with button A while he sneaks and no foe is near.
-- G.salute() makes the hero bow. The moment bow tells it: G.on('bow',function(h,m) end). m is the one before him, or nil.
local B={}
local C=require 'more.east.core'
local G
B.TIME=1.15                    -- The time of the bow. The head is at its lowest place at the half of it.
B.FAR=5                        -- From here, a kappa sees the bow.
local wait=0
-- A rider can bow too, but he leaves the saddle first.
function B.ready(h) return not (h.shade or h.boat or h.wings or h.casting or h.gather or h.fishing or (h.roll or 0)>0 or h.rollX) and G.time>=wait end
function B.can(h) return not h.mount and B.ready(h) end
function B.bow(m)
  local h=G.hero
  if not B.can(h) then return false end
  wait=G.time+B.TIME
  if m then G.face(h,m.x,m.y) end
  h.cool,h.sneak=math.max(h.cool or 0,B.TIME*.7),nil
  G.act(h,'bow',B.TIME)
  C.stillT=0
  G.sound('east_cloth',h)
  G.tell('bow',h,m)
  return true
end

-- Bow to m. A rider gets down and then bows.
function B.greet(m)
  local h=G.hero
  if not h.mount then return B.bow(m) end
  if not B.ready(h) or B.later or not G.getOff() then return false end
  B.later={m=m,t=G.time+1.2}
  return true
end

-- The elves of Lindenhall. The first bow of a day gives 1 favour, and each elf answers one time in a day.
local answers={'A guest with manners. How rare.','You bow well. Your back does it, not your hat.','The Linden sees you.','Sun on your road.','My grandmother bowed like that. She was 600.','Nobody taught you that in Rowanmere.'}
local function elf(m) return m.npc and not m.pet and not m.dead and type(m.npc.role)=='string' and m.npc.role:sub(1,4)=='elf_' end
function B.elf(f)
  local m,h=f.mob,G.hero
  if not B.bow(m) then return end
  m.eastBow=C.day()
  m.ai,m.wx=4,nil
  B.reply={m=m,t=G.time+B.TIME*.55}
end
function B.game(g)
  G=g
  G.salute=function() return B.bow() end
  local function fresh() wait,B.reply,B.later=0,nil,nil end
  G.on('new',fresh) G.on('load',fresh)
  G.on('update',function()
    local l=B.later
    if l then
      local h=G.hero
      if G.time>l.t or h.shade or l.m.dead or l.m.gone then B.later=nil
      elseif not h.mount and not h.seat then B.later=nil B.bow(l.m) end
    end
    local q=B.reply
    if not q or G.time<q.t then return end
    B.reply=nil
    local m,h=q.m,G.hero
    if m.dead or m.gone then return end
    G.face(m,h.x,h.y)
    -- A tall lady does not have the movement of a greeting, so she nods.
    local acts=type(m.look)=='table' and m.look.acts
    G.act(m,acts and acts.greet and 'greet' or 'look',1.5)
    G.speak(m,answers[math.random(#answers)])
    if (C.flag 'bow_day' or -1)~=C.today() then
      C.set('bow_day',C.today()) C.set('bow_elves',(C.flag 'bow_elves' or 0)+1)
      if G.addRep then G.addRep('elf',1,'You bow, and the elf bows back.') end
    end
  end)
end
function B.deeds()
  local row={kind='east',label='Bow',run=B.elf}
  G.on('focus',function(h,offer,f)
    if not B.can(h) then return end
    if G.target and not G.target.dead and G.hostile(G.target,h) then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if elf(m) and m.eastBow~=C.day() then
        local d=G.dist(m,h)
        -- Closer than this, the button talks.
        if d>2 and d<4.2 and C.front(h,m.x,m.y)>.8 then
          row.mob,row.x,row.y,row.name=m,m.x,m.y,m.name
          offer(d+1,m.x,m.y,row)
          return
        end
      end
    end
  end)
end
return B

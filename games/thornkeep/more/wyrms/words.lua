-- What the hero does with the things of this pack, the talk of the hunters, and the signs on the map.
local V={}
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
function V.deeds(M,kit,P)
  local World,G,X,D=require 'world',require 'game',require 'data',require 'defs'
  local do_,labels=M.do_,kit.labels
  local L,T,O=P.rules.lair,P.rules.stair,P.rules.orm
  local deny,work=kit.deny,kit.work
  labels.wyrm_find,labels.wyrm_fuel='Search','Put in a log'
  -- Without the rule of light, each hero carries a flint.
  if not labels.kindle then
    labels.kindle='Light'
    function do_.kindle(f)
      local lit=f.thing.lit
      if not lit then return deny('This needs a flame.') end
      work(.6,function() World.swap(f.tx,f.ty,lit,900) G.focusT=0 return false end,{still=true})
    end
  end
  function do_.wyrm_fuel(f)
    if not T.fuel then return end
    local ok,why=T.fuel(f.tx,f.ty)
    if not ok then return deny(why) end
  end
  function do_.wyrm_find(f) if T.find then T.find(f.thing.name,f.tx,f.ty) end end
  function do_.wyrm_ring() T.ring() end
  function do_.wyrm_stone() L.throw() end

  -- The hunters ---------------------------------------------------------------------------------
  -- Return the direction from one place to another. The north of the map is the corner with small numbers.
  local names={'east','south-east','south','south-west','west','north-west','north','north-east'}
  function V.side(ax,ay,bx,by) return names[floor((math.atan2(by-ay,bx-ax)/math.pi*4+.5)%8)+1] end
  local kin={rime_wyrm='The Rime Wyrm',blind_wyrm='The Blind Wyrm',gloam_wyrm='The Gloam Wyrm'}
  local lands={rime_wyrm='Frostmark',blind_wyrm='Amber Reach',gloam_wyrm='The Blight'}
  local rules={rime_wyrm={'It wears ice, and the ice takes half of each blow.','Bring fire: a burning blade, a spell, or a mark of fire on your weapon. When the ice breaks, the skin below it is soft.','It goes below the snow and comes up under you. The snow shows a mark first.'},
    blind_wyrm={'It has no eyes. It lies below the sand and hears steps.','Sneak, and it does not find you. Run, and it does.','Throw a stone. It bites the stone, and then it lies on the sand and wonders. That is your moment.'},
    gloam_wyrm={'The dark takes most of your blow, so fight it in the light of a fire.','It puts fires out. Light them again, and keep a torch in your hand.','You find it only at night. In the cave below Frostmark, it is always night.'}}
  -- Tell where a trail starts today, and put it on the map.
  local function trail(id,from)
    local b=L.bed(id)
    if not b then return end
    local h=G.hero
    local n=#b.trail
    local x,y=b.trail[n-1],b.trail[n]
    if not G.bossReady(id) then return kin[id]..' is dead. Another one takes its bed in some days.' end
    h.flags['wyrms_day_'..id]=L.day()
    return kin[id]..' moved in the night. Its fresh trail starts on a road '..V.side(from.x,from.y,x,y)..' of here, in '..lands[id]..'. I put a sign on your map. The sign is good for today.'
  end
  V.trail=trail
  function V.hunter(m)
    local h=G.hero
    local own=m.npc.x<260 and 'rime_wyrm' or 'blind_wyrm'
    local met=h.flags.wyrms_met
    local t={}
    if not met then
      h.flags.wyrms_met=true
      t[#t+1]='You look at my cloak. It is wyrm. It was not a gift.'
      t[#t+1]='A wyrm changes its bed each day. It leaves a furrow in the ground, and the furrow leads to it. Sharp edges are from today. Round edges are from yesterday.'
    end
    t[#t+1]=trail(own,m.npc)
    if not met or L.day()%2==0 then for _,s in ipairs(rules[own]) do t[#t+1]=s end end
    if G.night() and own=='rime_wyrm' or h.bosses and h.bosses[own] then t[#t+1]=trail('gloam_wyrm',m.npc) for _,s in ipairs(rules.gloam_wyrm) do t[#t+1]=s end end
    local cave=World.places.dungeons[(World.places.wyrms or {}).cave or 0]
    if cave then
      if h.flags.wyrms_orm then t[#t+1]='You came back from the Ring Hall. I tell this in each inn, and now I am in the story too.'
      else
        h.flags.wyrms_told=true
        t[#t+1]=own=='rime_wyrm' and 'All small wyrms have one father. A skull lies in the ice, '..V.side(m.npc.x,m.npc.y,cave.ex,cave.ey)..' of Whitepike. Its throat is a stair. Orm the Elder lies at the end of it.'
          or 'My sister hunts in Whitepike. She says that a stair goes down in the throat of a skull, and that Orm the Elder lies at its end.'
        t[#t+1]='When he closes a ring around you, look for the red link. Every ring has one place where it began.'
      end
    end
    G.open('say',{who=m.name,text=t})
    return true
  end
  local talk=do_.talk
  do_.talk=function(f)
    local m,h=f.mob,G.hero
    -- A letter comes before the talk about wyrms.
    local letter=false
    for _,q in ipairs(h.quests) do if q.kind=='deliver' and m.npc and q.to==m.npc.name and G.count('letter')>0 then letter=true end end
    if m.npc and m.npc.role=='wyrm_hunter' and not m.pet and not h.shade and not letter then
      G.face(m,h.x,h.y) m.ai=5 m.wx=nil
      if V.hunter(m) then return end
    end
    return talk(f)
  end
end

-- The map shows the start of a trail that a hunter told, and the door of the cave.
function V.ui(U,kit,P)
  local World,G=require 'world',require 'game'
  local L=P.rules.lair
  local goals=U.goals
  if not goals then return end
  function U.goals(...)
    local l=goals(...)
    local h=G.hero
    local f=h.flags or {}
    local function add(x,y,name,c)
      if not World.together(x,y,h.x,h.y) then return end
      l[#l+1]={x=x,y=y,name=name,c=c}
    end
    for id,name in pairs{rime_wyrm='Trail of the Rime Wyrm',blind_wyrm='Trail of the Blind Wyrm',gloam_wyrm='Trail of the Gloam Wyrm'} do
      if f['wyrms_day_'..id]==L.day() and G.bossReady(id) then local b=L.bed(id) if b then add(b.trail[#b.trail-1],b.trail[#b.trail],name,'9fe8dc') end end
    end
    local d=World.places.dungeons[(World.places.wyrms or {}).cave or 0]
    if d and f.wyrms_told and not f.wyrms_orm then add(d.ex,d.ey,d.name,'9fe8dc') end
    return l
  end
end
return V

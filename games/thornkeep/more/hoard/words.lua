-- What the people of the Gold Road and of Redgate Isle say, and the news about both places.
-- The journal and the page in the Book of Deeds are here too.
-- No line here tells about a thing in C.secrets. The rules test looks for that.
local C=require 'more.hoard.core'
local N={}
local min=math.min
local GOLD,GOOD,BAD=C.GOLD,C.GOOD,C.BAD
N.hints={'ledge','scale','weight','beard','knock','paper lamp','lamp of paper','cove','seven gates','all the gates'}
local talk={
  hoard_elder={'The rails still run. The carts do not know that the war is over.','Stand on the rails for a rest, and you rest for a long time.','Light blinds us. The sun does worse things.','My father swung a hammer here. My grandfather too. I hold a lamp.','A helmet of terror, we call it. When it hums, run early or lie low.','He was a person. Say that to him if you want to see him angry.'},
  hoard_smith={'Cold tongs, hot iron, short words.','A ring is a small thing until you want it back.','He melts gold with his breath. I use coal. Coal is honest.','Three carts still run. Two of them listen to the lever.'},
  hoard_head={'We are five. The boat brings news, and the news is mostly rain.','The red gates? Our grandparents built them. Wood, red paint and a good reason.','I keep the lamp of the shrine. It belongs to nobody, so everybody looks after it.','Close the shutters at dusk. Open them at dawn. That is the whole law here.'},
  hoard_child={'One, two, three. See? I can count.','I hit it on the head with a stone. One. The same place, two. Then I ran.','It has a plate on its head. A mark stays there, but only for a little time.','Grandfather says that an arrow with fire counts as one more. He never tried.'},
  hoard_old={'Sixty years of fish. I do not even like fish.','It winds itself around things. Around a mast, once. The mast was old, and it fell. You should have heard the screams.','Old wood and old stone have one thing in common. Three good blows.','My knees tell the weather. My ears tell the rest.'},
  hoard_nets={'Rags, oil, rope and fish. That is the whole shop.','Wind an oiled rag around an arrow, and it burns.','A net has more holes than string. People forget that.','The valley behind the wood is closed. Eight knots. Nobody here can open one of them.'}}
N.talk=talk
local rumours={
  'An old road of the dwarfs opens its gate below Copper Pass. People hear carts, and nobody drives them.',
  'The dwarfs of the Gold Road hate the light. A torch makes them cover their eyes, and the sun makes them stone.',
  'A wyrm lies on the gold below Copper Pass. Arrows fall off its back. An old dwarf there knows better places.',
  'Two rows of lights come down the mountain of Redgate Isle at night. The isle lies in the west, near the Lantern Isles.',
  'A child on Redgate Isle counts to three all day. The grown people should listen.',
  'Someone wore a ring from the hoard of Fafnir at the inn. In the morning he had no ring, no purse and no boots.'}
N.rumours=rumours
local town={
  miner={'Below the pass, the old rails sing at night.','A dwarf paid me with a gold band. In the morning he stood at the gate, all stone.'},
  sailor={'North of Tidewick the water glows. No, I do not go there at night.','Redgate Isle has good fish and bad evenings.'},
  smith={'The dwarfs of the old road put marks into iron. I would give a finger to see how. A small one.'},
  adventurer={'I hit a wyrm for an hour. Now I own half a sword.','A cart took me through a mountain. I paid with a tooth.'}}

-- The birds ------------------------------------------------------------------------------
-- Who tastes the blood of the wyrm hears what the birds say. They talk about what they see from above.
local birds={
  {'ledge','The iron way ends in the air. On the far side, gold sits in the dark. We saw it through a crack.'},
  {'scale','Two pans, one fat, one hungry. The food of the hungry one lies in a far room. It is round and has a ring.'},
  {'beard','The stone men sleep in the sun. We look for crumbs in their beards. One of them keeps something shiny.'},
  {'cove','South side of the red isle, below the wall. Sand. A box. No way down for feet.'},
  {'knock','The grey stone in the red wood talks back. It likes the number of the child.'},
  {'paperlamp','A bird of light flies over the sea at night. It is paper. It lands on the east sand.'},
  {'gates','Seven red arms over the way. Walk below them in the dark, from the low one to the high one. Do not hurry, do not stop.'}}
local idle={'Worm. Worm. Worm.','The big one with the sword listens. Say nothing.','Rain comes. Tell the others.','Your hat has our colour.','Who sleeps on gold gets cold.','A cat lives in that town. Remember its name.'}
local singer={hen=true,hawk=true,gull=true,crow=true,vulture=true,owl=true,raven=true,duck=true,goose=true}
N.birds,N.singer=birds,singer
local birdT,said=0,{}
function N.listen(dt)
  if not C.flag 'birds' then return end
  birdT=birdT-dt
  if birdT>0 then return end
  birdT=1
  local G=C.G
  local h=G.hero
  for i=1,#G.mobs do local m=G.mobs[i]
    if singer[m.mob] and not m.dead and (m.x-h.x)^2+(m.y-h.y)^2<49 then
      birdT=26+math.random()*24
      local open={}
      for _,b in ipairs(birds) do if not C.flag(b[1]) and not said[b[1]] then open[#open+1]=b end end
      if #open==0 then for k in pairs(said) do said[k]=nil end end
      local b=#open>0 and math.random()<.7 and open[math.random(#open)]
      if b then said[b[1]]=true G.speak(m,b[2]) else G.speak(m,idle[math.random(#idle)]) end
      G.voice(m,'call',.7)
      return
    end
  end
end

function N.data(X)
  local T=X.talk
  local function more(role,l) T[role]=T[role] or {} for _,s in ipairs(l) do T[role][#T[role]+1]=s end end
  for role,l in pairs(talk) do more(role,l) end
  for role,l in pairs(town) do if T[role] then more(role,l) end end
  for _,s in ipairs(rumours) do X.rumours[#X.rumours+1]=s end
  X.shops.hoard_smith={sell={'warhammer','greataxe','mace','plate','helm','greathelm','kite','pickaxe','iron','ember_ore'},buy={'weapon','armor','tool','good','jewel'},teach={'smithing','mining','hafted'}}
  X.shops.hoard_nets={sell={'oil_rag','arrow','dried_fish','rod','fabric','bow','bandage'},buy={'good','use','ammo'},teach={'fishing','archery'}}
  for _,role in ipairs{'hoard_smith','hoard_nets'} do local l=X.shops[role].sell for i=#l,1,-1 do if not X.items[l[i]] then table.remove(l,i) end end end
  -- The Book of Deeds gets a page.
  X.book=X.book or {}
  local function has(k) return function() return C.flag and C.flag(k) and true or false end end
  local rows={
    {id='hoard_friend',name='Friend of the Gold Road',icon='i_hoard_band',text='You gave a band of the hoard back.',have=has 'friend'},
    {id='hoard_belly',name='The way of the belly',icon='i_wyrm_blood',text='You struck Fafnir from below.',have=has 'belly'},
    {id='hoard_fafnir',name='The end of a long night',icon='i_last_ring',text='Fafnir lies still on his gold.',have=has 'fafnir'},
    {id='hoard_three',name='One, two, three',icon='i_red_plate',text='Your third hit went through her plate.',have=has 'three'},
    {id='hoard_pillar',name='Old stone',icon='i_gate_charm',text='A pillar fell, and she was on it.',have=has 'pillar'},
    {id='hoard_lamps',name='A dark mountain',icon='i_moon_pearl',text='No lights come down to Tidewick.',have=function() return C.flag and (C.flag 'lamps' or 0)>=2 end}}
  for _,s in ipairs(C.secrets) do rows[#rows+1]={id='hoard_'..s[1],name=s[3],icon='i_map',text='A secret of '..s[2]..'.',have=has(s[1])} end
  X.book[#X.book+1]={id='hoard',name='The Gold and the Lamps',rows=rows}
end

-- People with a task ----------------------------------------------------------------------
C.folk['Mother Osa']=function(m,h)
  local n=C.flag 'lamps' or 0
  if n==0 then
    return C.say(m,{'A guest. Then sit down before the dark does.','At night, two rows of small lights come down the mountain. They are not lamps. They are feet.','Everything that we throw at her falls off. Pip says that he knows how. Nobody listens to Pip.','The cave lies at the end of the climb, behind the last gate.'},{yes='I go up',ask=function() C.set('lamps',1) C.G.say('Find out what carries the lights. The cave lies above Tidewick.',GOLD) end})
  elseif n==2 then
    return C.say(m,{'We sat outside last night. All five. We had forgotten the stars.','My mother shot fish with this bow, from the pier, with a lamp on each arrow.','It is too large for Pip, and I am too old for it. Take it.'},{done=function() C.set('lamps',3) h.honour=h.honour+20 h.fame=h.fame+25 C.hand(C.G.relic('lamplight_bow')) C.G.sound('triumph') end})
  end
end
C.folk['Pip Halyard']=function(m,h)
  if C.flag 'pip' then return end
  return C.say(m,{'I can count to three. One. Two. Three.','That is how it goes with her. Hit the plate on her head, and a mark stays. One. Hit the same place again. Two.','The third hit goes through. But count fast. The mark closes when you wait.','And grandfather says that an arrow with fire counts as one more.'},{done=function() C.set('pip',true) C.G.say('Pip counts to three. Your journal keeps his words.',GOLD) end})
end

function N.deeds(M)
  C.M=M
  local talkTo=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,C.G.hero
    local fn=m.npc and not m.pet and not h.shade and C.folk[m.npc.name]
    if fn then C.G.face(m,h.x,h.y) m.ai=5 m.wx=nil if fn(m,h) then return end end
    return talkTo(f)
  end
end

-- The journal ------------------------------------------------------------------------------
function N.tasks()
  local l={}
  local function add(done,text,q,name) l[#l+1]={done=done,text=text,x=q[1],y=q[2],name=name} end
  local n=C.flag 'lamps' or 0
  if n==1 then add(false,'Two rows of lights come out of a cave above Tidewick.',C.P.nest,'The Hundred Lamps') elseif n==2 then add(true,'Tell Mother Osa in Tidewick that the mountain is dark.',{42,392},'Mother Osa') end
  if C.flag 'orri' and not C.flag 'fafnir' then add(false,'Fafnir lies at the end of the Gold Road.',C.P.bed,'The Gold Road') end
  if not C.flag 'friend' and C.G.count('hoard_band')>0 and C.flag 'orri' then add(true,'Show the band of the hoard to Orri Lastlamp.',C.P.camp,'Orri Lastlamp') end
  return l
end
function N.ui(U)
  local white,dim='f0e8f8','a89cc0'
  local menu,goals=U.make.menu,U.goals
  local function open() local f=C.G.hero.flags if f then for k in pairs(f) do if type(k)=='string' and k:sub(1,6)=='hoard_' and k~='hoard_oil' then return true end end end end
  function N.page()
    local l={{'The gold and the lamps',GOLD}}
    for _,t in ipairs(N.tasks()) do l[#l+1]={t.text,t.done and GOOD or white} end
    if C.flag 'orri' or C.flag 'belly' then l[#l+1]={'Fafnir: plates above, a soft belly below. A trench crosses his way.','c8a0ff'} end
    if C.flag 'pip' or C.flag 'three' then l[#l+1]={'Omukade: three hits on the same mark of her forehead.','c8a0ff'} end
    if C.flag 'friend' then l[#l+1]={'The dwarfs of the Gold Road trust you.',GOOD} end
    if C.flag 'birds' then l[#l+1]={'You hear what the birds say.','c8a0ff'} end
    l[#l+1]={'Secrets: '..C.known()..' of '..#C.secrets,C.known()==#C.secrets and GOOD or dim}
    return l
  end
  if menu then U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and open() then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The gold and the lamps',hoard=N.page,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.hoard then return r.hoard() end return detail(r) end
    return w
  end end
  -- The door on the land of the cave of a place. In a cave it returns nothing.
  local function door(x,y,h)
    if h.y>=C.LAND then return end
    if C.World.door then return C.World.door(x,y) end
    local d=C.World.level(x,y)
    if d then return d.ex,d.ey end
  end
  if goals then function U.goals()
    local l,h=goals(),C.G.hero
    -- On the land, a goal in a cave shows at the door of the cave. In a cave, only a goal of the same level shows.
    for _,t in ipairs(N.tasks()) do
      local x,y=t.x,t.y
      if x and not C.World.together(x,y,h.x,h.y) then x,y=door(x,y,h) end
      if x then l[#l+1]={x=x,y=y,name=t.name,c=t.done and GOOD or 'ffb060'} end
    end
    return l
  end end
end
function N.fresh() birdT=0 for k in pairs(said) do said[k]=nil end end
return N

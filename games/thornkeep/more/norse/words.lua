-- What the stones, the people and the news say about the old tales of the north. Each creature has a text near its home that
-- teaches its rule. The pages of the Book of Names, the page of the Book of Deeds and the page of the journal are here too.
local C=require 'more.norse.core'
local N={}
local GOLD,GOOD,PALE=C.GOLD,C.GOOD,C.PALE

-- The rune stones. The key is the name of the find on the map, and learn is the flag that the reader gets.
N.runes={
  barrow={who='Rune stone',learn='know_draugr',text={'HERE THEY LIE. THEY DO NOT LIKE IT.','WHO FALLS IN THIS HILL STANDS UP AGAIN BEFORE YOU COUNT TO SEVEN.','FIRE KEEPS HIM DOWN. SO DOES THE LAST BLOW, WHEN YOU MEAN IT.'}},
  yard1={who='Rune stone',learn='know_draugr',text={'WHITE EYES IN THE GRASS ARE NOT FLOWERS.','BRING A TORCH. HOLD IT TO HIM WHILE HE LIES.'}},
  yard2={who='Rune stone',learn='know_draugr',text={'WE BURIED ORM THREE TIMES.','THE FOURTH TIME WE BROUGHT A TORCH.'}},
  yard3={who='Rune stone',learn='know_draugr',text={'THEY SLEEP UNTIL YOU COME CLOSE.','THREE QUICK BLOWS. THE THIRD ONE BREAKS HIM.'}},
  hall={who='Rune stone, blue with frost',learn='know_giant',text={'WHEN HIS BEARD RATTLES, STAND BEHIND STONE.','STONE BEARS ONE LOOK. THEN IT FALLS TO HIS SIDE.','WE STOOD CLOSE TO HIM. THE PILLAR FELL ON HIS BACK. WE WON THAT DAY.'}},
  vault={who='Rune stone, blue with frost',learn='know_giant',text={'HIS HEAD IS ICE. ARROWS DIE ON IT.','STRIKE HIS LEGS. STRIKE HIS BACK.','ONE LOOK CRACKS A SHIELD. TWO LOOKS TAKE IT.'}},
  pass1={who='Rune stone',learn='know_troll',text={'ONE BELLY, THREE OPINIONS.','THE RED NOSE STRIKES NEXT. LEFT SHOUTS. MIDDLE THROWS. RIGHT SMELLS YOU.','RING THE BELL. KEEP HIM HERE UNTIL MORNING.'}},
  pass2={who='Rune stone',learn='know_troll',text={'DO NOT HIDE. THE THIRD HEAD KNOWS WHAT YOU HAD FOR SUPPER.','THE SUN MAKES HIM STONE. HE FORGETS THE TIME WHEN HE FIGHTS.','THE BELL WORKS ONCE. THEN THEY PUT MOSS IN THEIR EARS.'}},
  weald={who='Stone at the lake',learn='know_horse',text={'NO RAIN FELL, BUT ITS MANE IS WET. DO NOT SIT ON IT.','WHO KNOWS ITS NAME CAN RIDE IT FOR ONE DAY.','The second half of the last line broke off. You read: KEL...'},half=1},
  fen={who='Stone at the lake',learn='know_horse',text={'IT ASKS YOU TO RIDE. IT DOES NOT ASK TWICE.','THREE BREATHS TO SAY ITS NAME. THEN THE LAKE HAS YOU.','The first half of the last line lies in the mud. You read: ...DA'},half=2}}
local H
local function halves(q)
  C.set('half'..q.half,true)
  if C.flag 'half1' and C.flag 'half2' then
    if not C.G.knowsName 'water_horse' then C.G.learnName('water_horse',H.NAME) C.G.say('KEL and DA. The grey horse is Kelda.',GOLD) end
  else C.once('half_told','Half of a name. The other lake must have the rest.',PALE) end
end
C.acts.read={label='Read',r=2,wide=.4,use=function(f)
  local q=N.runes[f.find.key]
  C.set(q.learn,true)
  C.G.open('say',{who=q.who,text=q.text,done=q.half and function() halves(q) end or nil})
end}

-- People ------------------------------------------------------------------------------------
N.REED='Marit Reedhand'
N.talk={norse_reed={'I cut reeds. The lake lets me. We have a rule: I stay on my side.','It is a beautiful horse. My brother said that too.','No wind, and still there are rings on the water.','Look at the mane. Then look at the sky. Then think.'}}
C.folk[N.REED]=function(m,h)
  local G=C.G
  if C.flag 'horse_drowned' and not G.knowsName 'water_horse' then
    return C.say(m,{'You are wet, and you are alive. You sat on it.','My brother sat on it too. He knew its name, but he was too proud to say it.','It is Kelda. Say it before the water, loud. It hates that, and it obeys.'},{done=function() G.learnName('water_horse',H.NAME) end})
  end
  if C.once('reed_met') then
    C.set('know_horse',true)
    return C.say(m,{'Do you see the grey horse? Do not get on. You cannot get off.','It wears its mane wet on dry days. That is how you know it.','It has a name, and it must obey the name. Two stones have it, one half each. One stands here. The other one stands at the lake in Night Fen.'})
  end
  if H.serves() then G.speak(m,'You ride it. And you are dry. My brother would hate you.') return true end
end
local town={
  inn={'A guest from the north asked for a bell with his supper. He slept with it, too.','They say that the grey horse of the Weald takes one rider each year.'},
  smith={'A dwarf woman at Copper Pass opens her forge when I close mine. Good work. Strange hours.','A shield with ice cracks? Go north by night and ask Bruni.'},
  miner={'We ring a bell when we go over the pass at night. It is not for the donkeys.','Three voices up on the pass. One pair of feet.'},
  adventurer={'I killed the same dead man four times. Then I bought a torch.','He looked at me, and my shield was gone. The giant, I mean.','Hide behind a pillar, they say. Nobody says how long.'},
  heal={'Cold burns, frost burns, and one man who fell from a horse into a lake. A strange week.'}}
N.rumours={
  'The dead in the Old Barrow do not stay down. An old man says that a torch ends the matter.',
  'A troll with three heads sits at Copper Pass at night. Another one sits in Frostmark. They cannot bear a bell.',
  'Travellers in Frostmark hide behind old pillars when they hear a beard of ice rattle.',
  'A grey horse waits at the lake of the Elder Weald. Its mane drips, and it did not rain.',
  'A dwarf smith at Copper Pass works only at night. By day a statue stands at her anvil.'}

-- The pages ------------------------------------------------------------------------------------
-- A row of X.names has the form of a row of X.book. sign and against are the sign of the creature and what helps against it, as short texts.
local function known(k) return function() return C.G and (C.flag('know_'..k) or C.flag('seen_'..k)) and true or false end end
N.names={id='norse',name='Old Tales of the North',rows={
  {id='draugr',name='Draugr',look='draugr',text='A dead man who guards his grave. He stands up 6 seconds after he falls. Fire or a heavy last blow keeps him down.',sign='White eyes that stay lit on the ground',against='Fire, or the last blow of a row',have=known 'draugr'},
  {id='stone_dwarf',name='Stone Dwarf',look='stone_dwarf',text='He works in the dark. A strong light blinds him, and the sun makes him stone until night.',sign='A beard of gravel, and a hand before his eyes when a light comes',against='Light',have=function() return C.G and (C.flag 'know_dwarf' or C.flag 'seen_dwarf' or C.G.hero.flags.hoard_orri) and true or false end},
  {id='rime_giant',name='Rime Giant',look='rime_giant',text='His beard rattles, and then his look breaks stone, trees and shields. His head is ice. A pillar falls to his side.',sign='Seven icicles that rattle for one breath',against='A pillar on his back',have=known 'giant'},
  {id='three_troll',name='Three-Headed Troll',look='three_troll',text='The head with the red nose strikes next. A bell stops all three for 3 seconds. The morning makes him stone for good.',sign='Three voices and one pair of feet',against='A bell, and the morning',have=known 'troll'},
  {id='water_horse',name='Water Horse',look='water_horse',text='Who mounts it cannot get off. Who says its name before the water rides it for one day.',sign='A mane that drips on a dry day',against='A learned name',true_name=function() return C.G.knowsName 'water_horse' and H.NAME end,have=known 'horse'}}}
function N.data(X)
  H=require 'more.norse.horse'
  local T=X.talk
  local function more(role,l) T[role]=T[role] or {} for _,s in ipairs(l) do T[role][#T[role]+1]=s end end
  for role,l in pairs(N.talk) do more(role,l) end
  for role,l in pairs(town) do if T[role] then more(role,l) end end
  more('norse_smith',{'Hot iron, cold night. That is the right order.','One more bell. The passes eat bells.','I heard three voices. Two of them were wrong.','Morning comes too early. It always did.'})
  for _,s in ipairs(N.rumours) do X.rumours[#X.rumours+1]=s end
  X.names=X.names or {}
  X.names[#X.names+1]=N.names
  X.book=X.book or {}
  local function has(k) return function() return C.G and C.flag(k) and true or false end end
  X.book[#X.book+1]={id='norse',name='Old Tales of the North',rows={
    {id='norse_burned',name='He stays down',look='draugr',text='You held fire to a draugr on the ground.',have=has 'draugr_burned'},
    {id='norse_watch',name='A lamp under the coat',look='stone_dwarf_guard',text='The night watch of Copper Pass talked with you.',have=has 'watch_met'},
    {id='norse_smith',name='The night shift',look='stone_dwarf_smith',text='You met the smith who works only at night.',have=has 'smith_met'},
    {id='norse_pillar',name='Old stone, cold back',look='rime_giant',text='A pillar fell on a rime giant.',have=has 'giant_crushed'},
    {id='norse_bell',name='Six ears',icon='i_troll_bell',text='A bell stopped a troll.',have=has 'troll_bell_used'},
    {id='norse_stone1',name='The stone of Copper Pass',look='three_troll_stone',text='The morning found him in the south.',have=has 'stone1'},
    {id='norse_stone2',name='The stone of Frostmark',look='three_troll_stone',text='The morning found him in the north.',have=has 'stone2'},
    {id='norse_horse',name='Three breaths',look='water_horse',text='You said its name before the water.',have=has 'horse_tamed'}}}
end

-- A hero who sees a creature knows its page. The test runs one time in each second.
local kinds={draugr='seen_draugr',draugr_chief='seen_draugr',norse_watch='seen_dwarf',stone_dwarf='seen_dwarf',rime_giant='seen_giant',three_troll='seen_troll',troll_stone='seen_troll',norse_horse='seen_horse',norse_horse_true='seen_horse'}
local wait=0
function N.look(dt)
  wait=wait-dt
  if wait>0 then return end
  wait=1
  local G=C.G
  local h=G.hero
  for i=1,#G.mobs do
    local m=G.mobs[i]
    local k=kinds[m.mob]
    if k and not C.flag(k) and (m.x-h.x)^2+(m.y-h.y)^2<64 then C.set(k,true) end
  end
end

-- The journal ------------------------------------------------------------------------------------
-- One short line for each creature: what helps against it. The Book of Names tells the rest.
function N.lines()
  local G=C.G
  local l={{'Old tales of the north',GOLD}}
  for _,r in ipairs(N.names.rows) do
    if r.have() then l[#l+1]={r.name..': '..r.against:sub(1,1):lower()..r.against:sub(2)..'.','f0e8f8'} end
  end
  if G.knowsName 'water_horse' then l[#l+1]={'The name of the grey horse is '..H.NAME..'.',GOOD} elseif C.flag 'half1' or C.flag 'half2' then l[#l+1]={'You have half of the name of the grey horse: '..(C.flag 'half1' and 'KEL' or 'DA')..'.','c8a0ff'} end
  if H.serves() then l[#l+1]={H.NAME..' serves you for '..math.ceil((C.flag 'serve'-G.clock)/60)..' more hours. '..(G.key and G.key 'r2' or 'R2')..' calls it.',GOOD} end
  local n=C.flag 'stones' or 0
  if n>0 then l[#l+1]={n==1 and 'One troll of stone stands on a pass.' or 'Two trolls of stone stand on two passes.','c8a0ff'} end
  return l
end
function N.ui(U)
  local menu=U.make.menu
  if not menu then return end
  local function open() for _,r in ipairs(N.names.rows) do if r.have() then return true end end end
  U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and open() then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='Old tales of the north',norse=N.lines,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.norse then return r.norse() end return detail(r) end
    return w
  end
end
return N

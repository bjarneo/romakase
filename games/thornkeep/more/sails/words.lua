-- What people say about the sea, the news at the harbours, and the pages of the two books.
local N={}
local L=require 'more.sails.lanes'
local G
local function flag(k) return function() return G and G.hero.flags['sails_'..k] and true or false end end
-- The news of each harbour. A row teaches the rule of one danger, and sets a flag for the map or for a book.
-- price is what the harbour master wants for the story. learn is a true name.
N.news={
  gull={{id='pirates',title='Black sails',text='They sail in three sizes. Iron breaks the hull, chain tears the sails, and grape sweeps the deck. When the sails hang down, throw the hooks. The captain waits at his wheel.'},
    {id='widow',title='The Red Widow',hint='widow',text='Red sails, and quick. She throws fire. Do not run from her in a straight line, and keep an eye on your own deck. Someone must put it out.'},
    {id='wreck',title='Three masts in the sea',text='East of the Amber Reach three masts stand in the open water. The ship of the Drowned Queen hangs below them. Whoever dives there needs a charm of breath. Tidewick sells one.'}},
  pike={{id='tooth',title='The Hungry Tooth',hint='tooth',text='Orcs with a jaw of iron on the bow. First you hear a horn. Then you see her line on the water. Turn out of it. After her run she is slow, and hooks hold her.'},
    {id='pirates',title='Black sails',text='Chain first. A pirate without sails is only a house with angry people in it.'}},
  reed={{id='kraken',title='Dark water',text='When the sea turns dark and the fish jump out of it, they know something. Leave the dark circle. Who stays gets six arms and then a mouth.'},
    {id='flag',title='The black flag',text='Raise a black flag in your cabin and the pirates let you pass. The harbours see it too. Nobody sells bread to it.'}},
  tide={{id='black',title='The still sea',text='At night, in the strait before our pier, the waves stop. Count to three. Then a black head comes up. Watch where the hand hangs, and do not stand there. Wet leaves in the fire basket shut its eyes.'},
    {id='breath',title='The charm of breath',text='A shell that breathes. My grandmother dived with one. I have one more, and it costs what it costs. Look at my goods.'}},
  oakes={{id='name',title='The oldest name',price=60,learn={'kraken','Hafgufa'},text='The thing in the deep had a name before we had ships. Hafgufa. Say it from the wheel, and it goes down again. You get nothing for it. You also keep your ship.'},
    {id='lantern',title='The pale lamp',hint='lantern',text='At night a fog comes without wind, and a ship with one pale lamp. The dead on her ask for a ladle. Give them a whole one, and they fill your ship with it. So knock the bottom out first.'}},
}
N.rumours={
  'A ship with red sails burned the Honest Meg to the water. Nobody told the insurance.',
  'The orcs sail now. They ate the man who taught them.',
  'My cousin gave a ladle to a dead man at sea. He says that one should first look at the ladle.',
  'When the fish jump into your boat, that is no luck. They run from something.',
  'North of the Lantern Isles the sea goes quiet at night. The boatmen of Tidewick carry wet leaves for it.',
  'Three masts stand in the open sea east of the Amber Reach. The rest of the ship is below them.',
  'Salt from Gullhaven is worth twice as much in Reedholm. That is how my brother got fat.'}
N.talk={
  harbour={'Dry goods to the left, wet goods to the fish.','The sea takes one ship out of ten. The other nine pay me.','Each harbour wants what it does not have. That is the whole secret.','Read the news on my table. It is cheaper than a funeral.'},
  sailor={'Chain for the sails, grape for the crew. Iron for the insurance.','I sleep better when the captain looks at the water and not at the map.','If it gets quiet, wake me. If it gets very quiet, do not.'},
  inn={'Two captains argued here about the price of salt. One of them has a hook now.'},
  boat={'I can put a swan on your bow. Or a lion, if you want to look brave.','Long cannons, brass cannons, a dry hull. In my yard you leave as another captain.'},
  heal={'Wet leaves? Sailors buy them. They say that smoke shuts the eyes of the sea.'}}
N.names={id='sails',name='Tales of the Open Sea',rows={
  {id='kraken',mob={'kraken_head'},name='The Kraken',look='kraken_head',price=4,named='Hafgufa',text='Sailors took it for an island and lit a fire on it. It has six arms and one mouth.',sign='The water turns dark, and the fish jump',against='Cut four arms, then fire at the head. A learned name sends it down.',have=flag 'won_kraken'},
  {id='black_head',name='The Black Head',look='black_head',price=3,text='It rises when the sea is still, and it wants to see who made the noise.',sign='The waves and the wind stop for three breaths',against='Smoke of wet leaves in the fire basket. It shuts its eyes.',have=flag 'smoked'},
  {id='pale_captain',mob={'pale_captain','pale_sailor'},name='The Dead of the Pale Lantern',look='pale_captain',price=2,text='They drowned together, and they want one more ship for company. They ask for a ladle to fill it.',sign='Fog without wind, and one pale lamp',against='A ladle without a bottom',have=flag 'ladle'},
  {id='tooth_captain',name='The Orcs of the Hungry Tooth',look='tooth_captain',text='Nobody showed them how to stop a ship. So they use other ships.',sign='A deep horn over the water',against='Turn out of her line. Strong wine helps on her deck.',have=flag 'won_tooth'},
}}
function N.data(X,kit)
  local T=X.talk
  for role,l in pairs(N.talk) do T[role]=T[role] or {} for _,s in ipairs(l) do T[role][#T[role]+1]=s end end
  for _,s in ipairs(N.rumours) do X.rumours[#X.rumours+1]=s end
  X.names=X.names or {} X.names[#X.names+1]=N.names
  X.book=X.book or {}
  local function sum(id,n) return function(h) local s=G and h.sails return s and s.count and (s.count[id] or 0)>=n or false end end
  X.book[#X.book+1]={id='sails',name='Black Sails',rows={
    {id='sails_boarded',name='Over the rail',look='sea_captain',text='A pirate captain fell at his own wheel.',have=flag 'boarded'},
    {id='sails_flag',name='Another flag',icon='i_black_flag',text='You took down a black flag.',have=flag 'flag'},
    {id='sails_spared',name='Fair wind',look='pirate_deckhand',text='You let the crew of a beaten ship sail home.',have=sum('spared',1)},
    {id='sails_contract',name='Dry and complete',icon='i_town_goods',text='You brought a load to another harbour in time.',have=flag 'contract'},
    {id='sails_escort',name='The slow friend',look='merchant',text='A trader reached the harbour because of you.',have=sum('escort',1)},
    {id='sails_trader',name='Salt and silk',icon='gold',text='You earned 2000 gold with goods.',have=flag 'trader'},
    {id='sails_widow',name='The Red Widow',look='widow_captain',text='Her fire shot is yours now.',have=flag 'won_widow'},
    {id='sails_tooth',name='The Hungry Tooth',look='tooth_captain',text='The jaw bit no more.',have=flag 'won_tooth'},
    {id='sails_ladle',name='Not one drop',icon='i_ladle_open',text='The dead poured the whole night, and your ship stayed dry.',have=flag 'ladle'},
    {id='sails_kraken',name='Six arms and a mouth',look='kraken_head',text='The Kraken went down for good. That is what they said last time, too.',have=flag 'won_kraken'},
    {id='sails_name',name='The oldest name',icon='tome',text='You called the Kraken by its name.',have=flag 'named_kraken'},
    {id='sails_black',name='The still sea',look='black_head',text='You beat the black head.',have=flag 'won_black'},
    {id='sails_smoke',name='Smoke in its eyes',icon='i_wet_leaves',text='Four fires of wet leaves, and it went home.',have=flag 'smoked'},
    {id='sails_purser',name='What the sea owes',look='drowned_purser',text='You closed the ledger in the hold of the Drowned Queen.',have=flag 'purser'}}}
end
function N.game(g) G=g end
-- Tell one piece of news. Return the row, or nil when the hero cannot pay.
function N.hear(q)
  local f=G.hero.flags
  if q.price and not f['sails_news_'..q.id] then
    if G.hero.gold<q.price then G.say('You need '..q.price..' gold.','ff6a7a') G.sound('deny') return end
    G.hero.gold=G.hero.gold-q.price G.sound('coin')
  end
  f['sails_news_'..q.id]=true
  if q.hint then f['sails_hint_'..q.hint]=true end
  if q.learn and G.learnName then G.learnName(q.learn[1],q.learn[2]) end
  G.hero.dirty=true
  return q
end
return N

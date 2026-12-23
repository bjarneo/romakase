-- What the signs, the people and the books say about the old tales of the bamboo land and the lantern isles.
-- Each creature has a rule. A player can see the rule in the creature, and a sign or a person near its home says it in words.
local N={}
local C=require 'more.east.core'
local GOLD,GOOD,BAD,PALE=C.GOLD,C.GOOD,C.BAD,C.PALE
N.signs={
  hill={'THE HILL OF NAMES. Open until the sun goes down. After that, do not be here.','He is stiff, so he hops. He bends his knees first.','He cannot see you. He hears you breathe. STAND STILL.'},
  road={'TRAVELLERS: Count the coffins beside the road. When one is open, count your red beans.','Lay them around it while he is away. He must count them, and he is bad at it.','Then the rooster calls, and he has no bed.'},
  bark1={'DO NOT CUT THE OLD CAMPHOR.','One blow, and the tree is angry. Two blows, and it weeps red.','Whoever stops then has a friend here. Whoever does not stop has a dog here.'},
  bark3={'My father cut one of these trees. The dog has no tail and a pale face.','It did not bark. It looked at him as if he had sat down on its bed.','Two blows, son. Never three.'},
  gate1={'THE BLUE RAM OF DUSTWALL. It is older than the wall.','It knows a liar. Its horn shines when it looks into you.','Good people have nothing to fear. All others: the other gate has no ram.'},
  gate2={'GULLHAVEN. No fish on the road. No swords in the hall. No lies before the ram.','It scrapes the ground before it runs. This is polite, in its way.'},
  brook={'THE CUCUMBER BROOK. Swim at your own risk.','It stamps and opens its arms. That is a greeting. Greet it back, as you greet a teacher.','Its strength is in the water on its head. And it does love cucumbers.'},
  market={'NIGHT MARKET. On each fourth evening, from half past 5 until midnight.','Food, lanterns, masks and a dance. Bring gold and good feet.','Do not ask the stranger about her tail.'},
  rock={'KEEP OFF. The drum you hear is not for you.','He lifts the club with both hands. Go to the side, not back. The crack is 4 tiles long.','One of us threw beans into his face. We all came home. Bring beans.'},
  shore2={'BEACH CLOSED. The thing with horns does not bite you. It licks your shadow.','Look where your shadow lies, and take it away from the line.','I was hot for 20 seconds, and no bandage helped.'},
  shore3={'Fishers of the south shore: put one open jar of STRONG WINE on the sand.','It drinks, and it is friendly until the next day. It is cheaper than a new net.'},
  cave={'SALT MOUTH. In there, your shadow falls away from its eyes.','It has eight legs and a temper. The wine is for it, not for you.'},
  rain={'Lost: one umbrella. It has one eye. It left me in the rain.','In wet nights they hop. Three hops, then they open. Then arrows are of no use, and they cannot turn.','Go behind it. The paper is only in front.'}}
local rumours={
  'On the old road below Cloudstair, some coffins stand open at night. Nobody forgot to close them.',
  'A stiff man hopped past me. I held my breath, and he forgot me.',
  'In Elder Weald stands a tree that is older than the Weald. Woodcutters walk around it in a wide circle.',
  'The blue ram at the gate looked at my brother for a long time. He gave the spoons back on the same day.',
  'Take a cucumber to the brook on the Lantern Isles. Do not eat it. Trust me.',
  'You hear a drum on the south sea? That is Drum Rock. The people there have horns, and they borrow boats.',
  'Red beans. Take red beans. I do not know what you plan, but take red beans.',
  'The night market comes to the Lantern Isles on each fourth evening. Buy a mask there.',
  'It licked my shadow and I had a fever. No, I did not drink. IT drank, later.',
  'An umbrella followed me home in the rain. I had no umbrella when I left.'}
local town={
  guard={'The blue ram looked at me once. I gave the apple back.','Pirates want gold. The ones with horns want the boats, the gold and the pier.'},
  goods={'Red beans go fast before each full market. Half of Cloudstair sleeps with a bag below the pillow.','Cucumbers! For salad. Or for the thing in the brook.'},
  heal={'A fever that no bandage heals? Then something licked your shadow. A cure potion ends it.'},
  adventurer={'When he lifts the club with both hands, run to the side. My shield ran straight back. It was a good shield.','I shot four arrows at an umbrella. It opened. Now I shoot at umbrellas from behind.'},
  folk={'On market evenings the whole isle smells of soup and paper.'},
  east_cook={'Hot soup! Fish on a stick! The stick is free!','You are too thin for a hero. Eat.','I cook on each fourth evening. On the other three I sleep.'},
  east_lampman={'Each lantern has one fold that is wrong. That is how the light gets out.','A mask is the only honest face on this isle.','Do not wear the oni mask near Drum Rock. Or do, and tell me.'},
  east_farmer={'My best customer lives in a brook and pays with fish.','Straight ones for the soup, bent ones for the brook. It likes the bent ones.'},
  east_stranger={'A tail? What tail? It is a scarf.','I pay well, and I never ask where it comes from. I can smell it.','I come from the hills behind Cloudstair. I walk fast.','Geese? No. No, I did not see your geese.'},
  east_drummer={'I play until midnight! My mother said half past 9!','Eight beats, then you can stop. Nobody stops.'},
  east_dancer1={'Left, left, right, right, clap!'},east_dancer2={'The oni on the rock dance too. They are not bad.'},east_dancer3={'It is only paint on the dish. Look, I can bow.'},east_dancer4={'I lost my shoe two rounds ago.'}}
function N.data(X)
  local function more(role,l) X.talk[role]=X.talk[role] or {} for _,s in ipairs(l) do X.talk[role][#X.talk[role]+1]=s end end
  for role,l in pairs(town) do if X.talk[role] or role:sub(1,5)=='east_' then more(role,l) end end
  for _,s in ipairs(rumours) do X.rumours[#X.rumours+1]=s end
  local function has(k,n) return function() return C.flag and ((C.flag(k) or 0)>=(n or 1)) end end
  X.names=X.names or {}
  X.names[#X.names+1]={id='east',name='Tales of the Lanterns',rows={
    {id='jiangshi',name='The Stiff Man',look='jiangshi',mob={'jiangshi','jiangshi_old'},have=has 'seen_jiangshi',
      text='A dead man in an old coat. He is too stiff to walk, so he hops, and he drinks the breath of the living.',
      sign='An open coffin beside the road.',against='Stand still, and he loses you. Red beans around his coffin, and then the rooster.',source='An old Chinese tale. The beans at the coffin are ours.'},
    {id='penghou',name='The Penghou',look='penghou',have=has 'seen_penghou',
      text='A black dog without a tail and with a pale face. It is the soul of a very old tree.',
      sign='Red drops on the bark after the second blow.',against='Put the hatchet away. It never forgets a friend.',source='An old Chinese book. The gift is ours.'},
    {id='xiezhi',name='The Xiezhi',look='xiezhi',have=has 'seen_xiezhi',
      text='A blue ram with one straight horn of gold. It sees who is guilty, and it rams the right one.',
      sign='A blue ram at the gate of a town.',against='An honest life. A hero with low honour takes the other gate.',source='An old Chinese tale of the first judges.'},
    {id='kappa',name='The Kappa',look='kappa',have=has 'seen_kappa',
      text='A small green wrestler of the streams. The water on its head is its strength, and its manners are its weakness.',
      sign='A stamp, and two open arms.',against='Bow, and it bows too. Or bring a cucumber.',source='An old Japanese tale. The trick for bones is in it too.'},
    {id='oni',name='The Oni',look='oni_red',mob={'oni_red','oni_blue','oni_chief'},have=has 'seen_oni',
      text='A giant with horns, tusks and an iron club. The ground cracks where he strikes, 4 tiles far.',
      sign='A drum on a rock in the sea.',against='Red beans in his face. He covers his eyes for 2 seconds.',source='An old Japanese tale. In spring, children still throw beans.'},
    {id='ushi_oni',name='The Ushi-oni',look='ushi_oni',have=has 'seen_ushi_oni',
      text='A spider with the head of an ox. It licks shadows, and the owner of the shadow gets the fever.',
      sign='A line on the sand that misses you.',against='Move your shadow. A jar of strong wine keeps it calm for one day.',source='An old Japanese tale of the beaches. The wine is ours.'},
    {id='karakasa',name='The Karakasa',look='karakasa',mob={'karakasa','karakasa_friend'},have=has 'seen_karakasa',
      text='An umbrella that somebody forgot for 100 years. It has one leg, one eye and no patience.',
      sign='Three hops in the rain.',against='Its back. The open paper stops arrows, and it cannot turn. Or repair one.',source='An old Japanese tale of things that wake up.'}}}
  X.book=X.book or {}
  X.book[#X.book+1]={id='east',name='Tales of the Lanterns',rows={
    {id='east_rest',name='Good night',icon='i_red_beans',text='A stiff man fell before your beans, and he rests.',have=has 'rested'},
    {id='east_rest3',name='The road is quiet',icon='i_jade_cicada',text='All 4 coffins are shut for good.',have=has('rested',4)},
    {id='east_tree',name='Two blows, never three',icon='i_bark_charm',text='You stopped before a very old tree.',have=has 'stopped'},
    {id='east_thief',name='Only one purse',icon='i_east_purse',text='The blue ram found a thief, and you helped.',have=has 'thieves'},
    {id='east_bow',name='Good manners',icon='i_cucumber',text='You bowed, and a kappa lost its water.',have=has 'bowed'},
    {id='east_bones',name='A trick for bones',icon='i_bandage',text='A kappa taught you how arms go in again.',have=has 'bones'},
    {id='east_beans',name='In his face',icon='i_red_beans',text='You threw beans at an oni.',have=has 'beaned'},
    {id='east_chief',name='No drum tonight',icon='i_oni_club',text='You beat the chief of Drum Rock.',have=has 'chief'},
    {id='east_raid',name='The pier stands',icon='i_oni_club',text='You broke a raid of the oni.',have=has 'raid_won'},
    {id='east_wine',name='Cheaper than a net',icon='i_strong_wine',text='An ushi-oni is calm because of your wine.',have=has 'ushi_calm'},
    {id='east_umbrella',name='One eye and one leg',icon='i_old_paper',text='You repaired an old umbrella.',have=has 'umbrella'},
    {id='east_dance',name='Eight beats',icon='i_fox_mask',text='You danced at the night market.',have=has 'danced'}}}
end
function N.game(G)
  local P=C.P
  C.acts.read={r=1.9,wide=.5,label='Read',use=function(f)
    local k=f.find.key
    C.set('read_'..k,true)
    G.sound('book')
    local text=N.signs[k]
    -- The sign of the market tells the days that are left.
    if k=='market' then
      local d=require('more.east.market').days()
      text={text[1],text[2],text[3],d==0 and 'Somebody wrote below it with chalk: TODAY.' or 'Somebody wrote below it with chalk: '..d..(d==1 and ' day' or ' days')..' to go.'}
    end
    G.open('say',{who='A sign',text=text})
  end}
  -- A creature gets its page when the hero comes close to it.
  local pages={jiangshi='seen_jiangshi',jiangshi_old='seen_jiangshi',penghou='seen_penghou',xiezhi='seen_xiezhi',kappa='seen_kappa',oni_red='seen_oni',oni_blue='seen_oni',oni_chief='seen_oni',ushi_oni='seen_ushi_oni',karakasa='seen_karakasa',karakasa_friend='seen_karakasa'}
  local slow=0
  G.on('update',function(dt)
    slow=slow-dt
    if slow>0 then return end
    slow=.6
    local h=G.hero
    if h.shade then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      local k=pages[m.mob]
      if k and not C.flag(k) and not m.dead and G.dist(m,h)<8 and C.World.sight(h.x,h.y,m.x,m.y) then C.set(k,true) end
    end
  end)
  C.folk['Greta Vane']=function(m,h)
    if C.flag 'greta' then return end
    return C.say(m,{'You go west, over the brook? Then listen. Something green lives in it, and it wrestles.','It stamps and it opens its arms. That is its greeting. Bow to it, and it must bow too. Its manners are better than its temper.','And here, two cucumbers from the garden. Do not ask. You will see.','On the beach, look at your shadow and not at your feet.'},
      {done=function() C.set('greta',true) C.hand(G.item('cucumber',2)) end})
  end
  C.folk['Osme Tarn']=function(m,h)
    if C.flag 'osme' or not C.flag 'seen_jiangshi' and not G.night() then return end
    return C.say(m,{'You came on the old road? And nobody hopped behind you? Good. Sit down.','When one hops behind you, stand still. No step, no word, no breath. He forgets you like an old bill.','Take these beans. Lay them around his box while he is out. He cannot step over them, and the rooster does the rest.'},
      {done=function() C.set('osme',true) C.hand(G.item('red_beans',4)) end})
  end
end
-- The journal ------------------------------------------------------------------------------------
function N.tasks()
  local l,P={},C.P
  local function add(done,text,x,y,name) l[#l+1]={done=done,text=text,x=x,y=y,name=name} end
  local J=require 'more.east.jiangshi'
  if (C.flag 'seen_jiangshi' or C.flag 'read_road' or C.flag 'osme') and (C.flag 'rested' or 0)<#P.coffins then
    local best,q=1e12
    for _,c in ipairs(J.coffins) do local d=C.far(c,C.G.hero) if not J.done(c) and d<best then best,q=d,c end end
    if q then add(q.beans,q.beans and 'Red beans lie around the coffin. Wait for the rooster.' or 'At night, lay red beans around an open coffin. '..(C.flag 'rested' or 0)..' of '..#P.coffins..' rest.',q.x,q.y,'A coffin') end
  end
  if (C.flag 'greta' or C.flag 'read_brook' or C.flag 'seen_kappa') and not C.flag 'bones' then add(C.flag 'kappa',C.flag 'kappa' and 'The kappa of the brook wants to show you something.' or 'Something green lives in the brook on the Lantern Isles. It greets first. It likes cucumbers.',P.brook.shore[1],P.brook.shore[2],'The Cucumber Brook') end
  if C.flag 'read_rain' and not C.flag 'umbrella' then local q=require('more.east.karakasa').place add(false,'A broken umbrella lies near the brook. It needs 2 Fabric and 1 Log.',q.x,q.y,'An old umbrella') end
  if (C.flag 'read_market' or C.flag 'seen_kappa') and not C.flag 'danced' then local d=require('more.east.market').days() add(d==0,d==0 and 'The night market is today, from half past 5 until midnight.' or 'The night market comes in '..d..(d==1 and ' day.' or ' days.'),P.market.x,P.market.y,'The night market') end
  if C.flag 'raids' and not C.flag 'chief' then add(false,'The oni of the raids live on Drum Rock, in the sea east of the Lantern Isles.',P.rock.x,P.rock.y,'Drum Rock') end
  return l
end
local rules={{'hushed','Jiangshi: stand still, and he loses your breath.'},{'rested','Jiangshi: red beans around his coffin, then the rooster.'},{'stopped','Penghou: stop after the second blow.'},{'judged','Xiezhi: it never touches an innocent hero.'},{'dish','Kappa: bow when it greets you. It is weak for 6 seconds.'},{'kappa','Kappa: a cucumber ends the fight.'},{'beans_oni','Oni: red beans make him cover his eyes for 2 seconds.'},{'tongue','Ushi-oni: keep your shadow out of the line.'},{'ushi_wine','Ushi-oni: strong wine keeps it calm for one day.'},{'arrow','Karakasa: the open paper stops arrows. Go behind it.'}}
N.rules,N.rumours=rules,rumours
function N.page()
  local l={{'Old tales of the Lantern Isles',GOLD}}
  for _,t in ipairs(N.tasks()) do l[#l+1]={t.text,t.done and GOOD or 'f0e8f8'} end
  for _,q in ipairs(rules) do if C.flag(q[1]) then l[#l+1]={q[2],'c8a0ff'} end end
  return l
end
function N.ui(U)
  local menu,goals=U.make.menu,U.goals
  local function open() if #N.tasks()>0 then return true end for _,q in ipairs(rules) do if C.flag(q[1]) then return true end end end
  if menu then U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and open() then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='Old tales of the Lantern Isles',east=N.page,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.east then return r.east() end return detail(r) end
    return w
  end end
  if goals then function U.goals()
    local l,h=goals(),C.G.hero
    if h.y>=C.LAND then return l end
    for _,t in ipairs(N.tasks()) do if t.x then l[#l+1]={x=t.x,y=t.y,name=t.name,c=t.done and GOOD or 'ffb060'} end end
    return l
  end end
end
return N

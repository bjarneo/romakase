-- The texts of Alvey: talk, greetings, the letter, the places of the isle and the page in the book.
return function(X,A)
  local W={}
  A.words=W
  -- Each role says these lines when the hero is near. The job of the elves can replace a row.
  local talk={
    elf_elder={'The linden is older than the first king. It remembers each name.','The Star Pool asks for nothing. Drink when you are tired.','A door lies below the roots. My mother saw it open once.','At dusk we sing at the lake. Stay and listen.','You walk like a storm and speak like a friend. That is rare.'},
    elf_smith={'Your steel is loud. Ours sings.','I heat the iron with fallen leaves. They burn blue.','A good blade is thin, light and patient.','The forge of Copperholt is hot. Mine is warm.'},
    elf_bowyer={'I ask the tree before I cut. It says no more often than yes.','A bow of yew forgives a slow hand.','Hold your breath, then let the string go.','My arrows find their way home. Yours need a map.'},
    elf_weaver={'This thread is spider silk. The spider was asked.','I weave the morning mist into a cloak. It takes a whole spring.','Red fades. Green stays.','The needle is quick. The pattern is slow.'},
    elf_herbalist={'Bluebells for sleep, goldfern for fever.','Sit down. Your wounds talk louder than you.','The green steam is safe. The blue steam is not.','Drink this. Do not ask what is in it.'},
    elf_scholar={'Each book here is one leaf of the linden.','I read the tale of your town. It has only two chapters yet.','The stars above the pool are not the stars above your home.','Quiet, please. The books listen.'},
    elf_innkeeper={'The honey cake is fresh. The song starts at dusk.','Our beds are leaves. Nobody wakes up tired here.','Guests are rare. So the soup is good.','Leave your boots at the door and your worries too.'},
    elf_stable={'Beasts know a kind hand. Hold yours out flat.','The gryphons of the cliff come and go. I only bring the fish.','Your beast tells me that you walk too fast.','Hay for the horse, a story for the rider.'},
    elf_ferry={'The white boat knows its way. It needs no hand.','The mist is old. It keeps the isle for its friends.','Calm water today. It is calm on most days.','I count the waves. There is always one more.'},
    elf_messenger={'I carry one letter. I have walked for nine days.','Your streets are loud. How do you sleep?','A leaf fell on my hand and it had your name on it.','The sea in the north corner has a wall of mist. Behind it lies a home.'},
    elf_guard={'Walk softly. The bluebells are asleep.','I see far, but I hear farther.','No blade leaves its sheath in the town.','The west wood is not our friend this year.','The arch hums at night. It likes company.'},
    elf_child={'I climbed to the third lantern. Do not tell my mother.','Are your ears small because you do not listen?','The swan bit me. I said sorry to it.','Can you catch a petal before it lands?','My brother says that a horse lives in the lake in the west.'},
    elf_singer={'La, la, the leaf falls down.','A song is a road that you cannot see.','Sing the low part with me.','The bell in the lake knows the last verse.'},
    elf_gardener={'The lindens bloom twice this year. That is a sign.','Mind the seedlings, please.','Moss is a slow river.','A tree that you greet grows straight.','I water the roots with starlight on the longest night.'},
    elf_hunter={'The deer here are not afraid. Keep it so.','Spiders came into the west wood. They are larger each moon.','I follow tracks and I leave none.','White stones stand in the north of the isle. Go there at sunrise and be quiet.'}}
  for role,l in pairs(talk) do X.talk[role]=X.talk[role] or l end
  -- No rumour names the isle. The hero finds it with the letter.
  for _,s in ipairs{'A messenger with pointed ears waits in Whitepike. She asks for a hero who walks between the towns.','Sailors speak of a wall of mist in the north corner of the sea. Boats go in and come out at the same place.','On a clear night a gold light shines far out in the north sea. No lamp burns so high.'} do X.rumours[#X.rumours+1]=s end

  W.greet={
    elf_elder={'Light of the leaf to you.'},elf_child={'Look, a guest.','Hello. Hello.','You are so tall.'},elf_singer={'A guest. Now I sing better.','Welcome under the crown.'},elf_guard={'Walk in peace.','The town sees you.'},
    elf_gardener={'Spring to you.','Mind the bluebells, friend.'},elf_hunter={'Soft steps, stranger.','Good hunting, and little of it.'},elf_ferry={'The boat is ready.','Fair water to you.'},elf_messenger={'You there. I have a letter for you.'},
    other={'Welcome, guest.','Light of the leaf to you.','May your road be green.','Good day, traveller.','A new face. How fine.'}}
  W.night={'The lanterns are awake, and so are we.','A soft night to you.','Listen. The lake sings back.','The stars are close tonight.'}
  W.letter={'To the one who walks between the towns.','The great linden has bloomed out of season. It does so only when it calls a guest. This year it calls you.','Come to Lindenhall on the isle Alvey. It lies in the north corner of the sea. A ferry waits at the new pier on the north coast of Frostmark.','Your own boat finds the way too. Carry this leaf, and the mist lets you pass.','Ithrene Goldbough, elder of Lindenhall'}
  W.messenger={'You are the one. The leaf turned toward you when you came through the gate.','I am Veery. I carry a letter from the elder of my home. It is for you alone.'}
  W.elder={'So the linden was right. It called, and you came.','I am Ithrene. My people live here since the first spring, behind the mist, and we seldom open the door.','But something stirs below the roots, and the west wood grows dark. We need a friend with strong hands.','Take this vial. The Star Pool fills it with light. And the arch in the east of the town knows you from now on.','Walk through the isle. White stones, a drowned bell, a wood of gold: see them all, and come back to me.'}
  W.all={'You have seen the stones, the golden wood, the cliff, the still lake, the bell and the door.','Few of my own people can say that. Wear this charm. It holds a seed of the great linden.'}
  -- The places that the elder names. x and y come from the map, and r is the distance at which the hero finds a place.
  -- The page in the book shows the creature mob of a place, or an icon.
  W.places={
    {id='stones',at='stones',r=6,mob='unicorn',name='the White Stones',text='Nine white stones stand in a ring. The unicorns graze there at sunrise.',say='You found the White Stones. The grass between them is short and clean.'},
    {id='gold',at='fox',r=7,mob='fox_nine',name='the Golden Wood',text='The leaves of this wood fall all year and never end. A fox with nine tails lives here.',say='You found the Golden Wood. Somebody watches you from between the trees.'},
    {id='cliff',at='cliff',r=6,mob='gryphon',name='the Nest Cliff',text='Two calm gryphons nest on this cliff above the north sea.',say='You found the Nest Cliff. The nests are as wide as a cart.'},
    {id='horse',at='horse',r=8,mob='water_horse',name='the Still Lake',text='An old water horse lives in this lake. It has carried nobody for a hundred years.',say='You found the Still Lake. No wind moves its water.'},
    {id='bell',at='bell',r=5,icon='i_pearl',name='the Drowned Bell',text='The tower of an old town stands on the ground of the lake. Its bell rings at night, and no hand moves it.',say='You found the Drowned Bell. Its tower goes down deep.'},
    {id='root',at='root',r=5,name='the Hollow Root',text='A round door of stone lies below the great linden. It is shut.',say='You found a door below the great linden. It is shut.'}}
  W.book={{id='town',name='Lindenhall',icon='i_alvey_letter',text='The town of the elves lies around a lake, below the great linden.',flag='alvey_found'},{id='pool',name='The Star Pool',icon='i_star_vial',text='The pool gives back health and mana and cures poison.',flag='alvey_pool'}}
  for _,p in ipairs(W.places) do W.book[#W.book+1]={id=p.id,name=p.name:gsub('^the ','The '),icon=p.icon or 'i_map',look=p.mob and X.creatures[p.mob].look,text=p.text,flag='alvey_'..p.id} end
  local rows={}
  for i,q in ipairs(W.book) do rows[i]={id=q.id,name=q.name,icon=not q.look and q.icon or nil,look=q.look,text=q.text,have=function(h) return h.flags[q.flag]==true end} end
  X.book=X.book or {}
  X.book[#X.book+1]={id='alvey',name='Alvey',rows=rows}
end

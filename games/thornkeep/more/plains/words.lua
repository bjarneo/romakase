-- What the people say: the herd, the guests of the garden, the travellers who heard of them, and the rumours.
local W={}

-- The herd. A line of a level comes back also at a higher level.
W.herd={
  chief={
    first={'I am Horrun Longmane. I run first, so I see the dust of nobody.','You came on two feet and with your blade down. That is rare here.','The rule of this fire is short. Strike nobody, and you are a guest. Eat, trade, sleep.','Swift Ylva runs with guests who are bored. Dorrec trades with guests who are rich.'},
    [2]={'The young ones ride far out. They look for a fight, and I look for the young ones.','When a hoof scrapes three times, step aside. We are proud of many things, and a turn is not one of them.','The hyenas laugh. They laugh because they wait. Do not let them see you weak.'},
    [3]={'You smell like the herd now. It is the smoke. It does not wash out.','I ran against the queen below the well once. She has a bad temper and a good memory.'},
    [4]={'When I am old, somebody must run first. Do not look at me like that. You have two feet.','The herd sleeps better when your fire is near.'},
    wine={'Is that strong wine? Say no. I ask you, say no.','One jar, one herd. You know what comes next. We hit harder, and nobody holds a shield.'},
    thanks={'To two feet!','To the guest! To the well! To the other well!','My legs are four, and I count six.'},
    duel={'You look at my trunk. The trunk looks back.','We can run against each other, you and I. When one of us has enough, it ends. Nobody dies, and nobody talks about it. Everybody talks about it.'},
    won={'Enough. I sit down before I fall down.','You stood where a tree falls. Few people do that, and fewer do it two times.'},
    lost={'Enough! Sit down. Drink something. Your knees are not made for this.'},
    horn={'Take this horn. My father blew it, and then I came.','Blow it on open ground. Three of us come and charge beside you. Give us five minutes before the next time. We eat a lot.'},
    foal={'Pim is gone again. He follows each smell to its end.','The hyenas follow him, and he thinks that it is a game. Look south, where the grass is dark.'}},
  mare={
    [1]={'Talk to Horrun first. He is old, and he likes to be asked.'},
    [2]={'I ran against a hawk once. The hawk calls it a draw.','A bow in a gallop is easy. Wait until all four feet are in the air.'},
    [3]={'You run better now. Your face runs better too.','Dorrec sells my old bows. Tell him that he is too cheap.'},
    ask={'Four posts, and back to the fire. The one with the red cloth is first, then the white, the blue and the yellow.','Come on your feet or on a horse. I look at your legs and I run a little faster. No wings.'},
    won={'You won. You won!','I say it again tomorrow, and then I say it never.'},
    prize={'My bow. No, take it. I have a second one, and it is better.'},
    lost={'You run like a person. That is a start.','I had time to comb my tail. Come again tomorrow.'}},
  trader={
    [1]={'Horrun speaks with strangers first. Then I speak with their gold.'},
    [2]={'Hides, horns, feathers. I buy what the steppe gives.','This shield? We polish it with sand and wine. The wine is for me.'},
    [3]={'For you I look for the good jar.','People go to the temple isle and do not come back. The clever ones buy a shield that shines first.'}},
  guard={
    [1]={'Blade down, two feet. The old one with the trunk is Horrun.','Walk slowly. My spear is new.'},
    [2]={'Three scrapes. The first one is polite.','A guest eats before he talks. You are too thin to talk.'},
    [3]={'I held the south side last night. It did not move.','You are the one with two feet. We have a song about you. It is short.'}},
  foal={{'Are you a horse that lost the rest?','I am fast. Look. Did you see it? I was fast.','Ylva says I may carry a spear when I can carry a spear.'}},
  lost={'Are the big dogs your dogs? They laugh at all my jokes.','You know the way home? I know it too. You go first.'},
  home={'Pim! There you are. There he is. Did you eat?','You brought him back, and you did not even complain. The herd remembers this.','Pim found a shield in the grass. It shines, and it is too large for him. Take it.'},
  warn={'Put that down. The next blow makes us enemies.','That was a mistake. Tell me that it was a mistake.'},
  feud={'Strike a host? Herd! To your spears!'},
  greet={'Two feet at the fire!','You again. Good.','Sit. You cannot fold your legs, but sit.'},
  outer={'A guest of Horrun. Run well.','We look for a fight. Not with you.'},
  start={'Three.','Two.','One. Run!'}
}

-- The three guests of the garden. look is what the hero sees before he wakes one, and wake is the story.
W.stones={
  {key='trader',name='Orsin Vale',title='the trader',still='A trader of stone. He holds his bag with both arms. The bag is stone too, and it is open.',
    wake={'My bag. Where is my bag? It is open. It is empty. I know who did that.','I had a coin from a realm that has no name now. A thief took it in Redcliff Landing, and I rented a boat, and I am not a person who rents boats.','A knight wanted to help me. She said: do not look at the lady. So I looked.','What year is it? No, tell me the price of salt first.'},
    home={'I sell what I had in my other bag. The prices are old. I was stone, and nobody told me the new ones.','Never rent a boat for a coin. Rent it for two.'}},
  {key='knight',name='Dame Corra Vey',title='the knight',still='A knight of stone. Her shield is up, and she looks past it. That was the mistake.',
    wake={'Is the trader safe? Is the thief here? Good. In that order.','I gave my word that I bring both of them home. I raised my shield, and then I looked past it, because I heard a voice that was so tired.','My shield is dull. A shield that shines throws her gaze back. I had time to think about that.','A vow does not end because somebody is stone. Take my ring. It kept me company.'},
    home={'I polish my shield each morning now. I see an old friend in it.','The trader and the thief play cards. I hold the coin. It is better so.'}},
  {key='thief',name='Quick Benna',title='the thief',still='A thief of stone. She already runs, and she looks back over her shoulder.',
    wake={'I did not take it. What did I not take? Who are you?','All right. I took a coin, I took a boat, and I took the wrong isle. I heard two people behind me, and I looked back. She stood there.','She did not look angry. She looked like somebody who hopes that a guest stays.','Here is the coin. It wins each throw. It did not win this one.'},
    home={'I do not steal now. I only look. Looking is what went wrong, so I do it from the side.','Orsin pays me to watch his bag. It is the safest bag of the coast.'}}}
W.free3={'Three stones, and three people. The boat has room for all of them.','Orsin counts his money, Corra counts the people, and Benna counts the steps to the door.','They are at Redcliff Landing now. Somebody waits there with a drink for you.'}
W.medusa={
  wake={'Another guest. Please do not look up.','You brought a blade. They all bring a blade. Nobody brings bread.'},
  gaze={'Look at me.','Only once.','Do not turn away. They all turn away.'},
  shy={'Take it away!','Not that face!'},
  stone={'Now you stay.','So quiet. So polite.'}}

function W.data(A,X)
  A.words=W
  local r=X.rumours
  for _,s in ipairs{
    'The herd camps in the south-east of the Bonewind Steppe. Strike nobody there, and you eat well.',
    'A centaur scrapes the ground three times, and then it runs in a straight line. It cannot turn.',
    'Strong wine pulls each centaur to it. After that they hit harder, and none of them holds up a shield.',
    'Hyenas wait until you are weak. A full plate and a red potion are better than a sword there.',
    'Do not sleep beside the Quiet Well. The sand there is warm for a reason.',
    'A tiger with wings hunts east of the red cliffs. Watch its shadow, and roll when it grows.',
    'The gryphons of the red cliffs fight only for their eggs. Do not be an egg.',
    'On the temple isle in the south stands a garden with statues. The statues are very well made. Too well.',
    'A shield that shines throws an evil gaze back to its owner. The herd of the steppe polishes such shields.'} do r[#r+1]=s end
  for _,k in ipairs{'folk','dust_folk'} do
    local l=X.talk[k]
    if l then
      l[#l+1]='A foal of the herd ran past us, and ten hyenas ran past us. The foal had fun.'
      l[#l+1]='When all the antelopes run, do not ask why. Run.'
      l[#l+1]='Three people took a boat to the temple isle last spring. The boat came back.'
    end
  end
end
return W

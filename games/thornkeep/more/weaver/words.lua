-- The texts of the pack weaver: talk, rumours, the first meeting with a weaver, and what people say about clothes.
-- An own table for each part keeps the rules free of texts. {name} is the name of the hero.
return function(X,A)
  local W={}
  A.words=W
  local function speak(role,...) X.talk[role]=X.talk[role] or {} for _,s in ipairs{...} do X.talk[role][#X.talk[role]+1]=s end end
  speak('weaver','A thread is patient. Be like the thread.','Three redcaps make a red that no rain takes.','Blue and gold make green. My mother hit me when I mixed them the wrong way.','Bring me any two hats. You leave with one hat and a secret.',
    'Wool holds a dye better than you hold your word.','Nobody looks at a hero in grey. Some heroes like that.')
  speak('tailor','A drover wants one hat for his whole life. I sell him two.','Dust is a colour too. I do not charge for it.')
  speak('folk','The weaver has a new red. Half of the street wears it now.','I had one good coat. Then I met a boar.','Flax flowers for one morning. Then it is work.')
  speak('guard','A black hood after sunset is a question. I ask it.')
  speak('noble','Cloth speaks before you do.','One can forgive a poor sword. One cannot forgive poor sleeves.')
  speak('mage','A Mage Coat holds mana as wool holds water.')
  speak('adventurer','I laughed at sandals. Then I saw a mage in sandals cast nine bolts.')
  for _,s in ipairs{
    'A weaver has a house in Rowanmere, in Saltmarket and in Gullhaven. The tailor of Dustwall dyes too.',
    'A weaver gives your plate the look of a tunic. The plate stays as hard as before.',
    'Boil three herbs of one kind in a cauldron. That is a pot of dye.',
    'Grimbrand paints his hall with a dye that glows. Now and then he leaves a pot.',
    'When a Gloam Tide closes, the night itself runs into a jar. It happens one time in four.',
    'Old kings hid their gold as powder. A treasure map can lead to a pot of it.',
    'A Rime Fiend keeps a white that never gets dirty.',
    'The Pale Knight polishes his armour with something that shines like the moon.',
    'A Blightwood was a green tree once. Now and then a drop of that spring is still below the bark.',
    'Traders give better prices to a fine robe. The robe pays for itself, they say.',
    'Flax grows on the farms around Rowanmere, and cotton grows near Saltmarket.',
    'Shears do not hurt a sheep. A sword does.'
  } do X.rumours[#X.rumours+1]=s end

  W.first={'Come in, come in. Do not lean on the wet ones.','I sell clothes, and I dye what you own. A pot of dye and 15 gold, and your coat has a new colour. Without a pot you pay for mine.',
    'I can also give one piece the look of another. Your helm looks like a straw hat, and it is still a helm. That costs 100 gold and the hat.','The loom is free for guests. Bring wool, flax or cotton.'}
  W.again={'Welcome back. That colour suits you.','You again. What happened to your sleeves?','Feel this one. Go on.','The tubs are warm, {name}.'}

  -- What a noble says to a fine robe, and to plain clothes.
  W.fine={'At last, somebody with sleeves. An honour, {name}.','Your tailor deserves a title. You may have one too.','Please, walk beside me. People should see us.','{name}. I told the court about that robe.'}
  W.plain={'The door for deliveries is at the back.','You are standing on my shadow.','Is that mud, or is it a pattern?'}
  -- What a guard says to a black hood.
  W.halt={'You in the black hood. A word.','Stop there, black hood.','Black hood. Come here.'}
  W.better='That is better. Go on.'
  W.hood={'A black hood in my street. Show me your face.','Thieves like that colour. I like to know who is below it.'}
  W.face={'I know that face. Go on, {name}.','Ah, it is you, {name}. Wear a red one next time.'}
  W.fine2='I know that face, and I do not like it. The fine is 15 gold.'
  W.refuse='Then I keep an eye on you.'
  -- What anybody can say about one piece. The key is the form that people see. of names the roles, and without it each role says the line.
  W.notice={
    flowercrown={'Flowers. Now I feel better.','A crown that nobody has to die for.'},strawhat={'Good hat. The sun is a thief too.','You farm? You do not have the hands for it.'},
    magecoat={'Do not turn me into a frog, please.','Is it true that the coat hums at night?'},widehat={'That hat enters a room before you do.'},apron={'You make things? Good. Too many people break them.'},
    furcloak={'Who was it, before it was a cloak?','That looks warm. I hate you a little.'},tricorn={'Ahoy. That is what you people say, yes?'},featherhat={'The bird looks better on you.'},
    longdress={'What a dress. Turn around once.'},finerobe={'My lord. My lady. Both. Sorry.'},kilt={'Is it not cold below that?'},surcoat={'Which lord is that? Yours?'},tabard={'The colours of a town. Then the town pays you, I hope.'},
    circlet={'I bow, just to be sure.'},hoodcloak={'I did not hear you come.'},sandals={'You walked here in those?'},doublet={'So many buttons. So little time.'}
  }
  W.dyes={
    ember_glow={'Your clothes smoulder. I only wanted to say it.','Do not stand near the hay.'},deep_night={'There are stars in your clothes.','I looked at your cloak and lost an hour.'},
    old_gold={'Is that gold? Do you sleep in it?'},frost_white={'You are cold to stand beside.','Snow. In my street. In this month.'},
    moon_silver={'You shine. The lamp is out, and you shine.'},spring_green={'You smell of rain.'}
  }
  -- The dress jobs: who asks, and why. The family of the dye comes from the day.
  W.jobs={'A couple marries on the bridge. The guests wear one colour.','The players need it for the last act. The hero dies in it.','A widow wants to dance again, and not in black.','The guild walks in the parade. One coat is missing.',
    'My sister turns sixteen. She talks about one colour only.','A captain lost a bet. Now he must wear it for a month.','The band has seven drums and six coats.'}

  -- The colour of each family, for a hero who does not know the names of the dyers.
  W.hues={madder='That is a red.',walnut='That is a brown.',saffron='That is a yellow.',moss='That is a green.',lagoon='That is a blue green, like shallow water.',woad='That is a blue.',heather='That is a violet.',ash='That is a grey, from soot to linen.',
    scarlet='That is a red that shouts.',flame='That is an orange.',sun='That is a loud yellow.',lime='That is a yellow green.',emerald='That is a green like glass.',aqua='That is a light blue green.',azure='That is a blue like a summer noon.',royal='That is a deep, clear blue.',violet='That is a loud violet.',magenta='That is a red violet.',rose='That is a hot pink.'}

  -- The page in the Book of Deeds.
  X.book=X.book or {}
  local rows={}
  local function row(id,name,icon,text,flag) rows[#rows+1]={id=id,name=name,icon=icon,text=text,have=function(h) return h.flags[flag] and true or false end} end
  for _,q in ipairs(A.sets) do row(q.id,q.name,'i_'..q.pieces[1],q.source,'armoury_'..q.id) end
  for _,q in ipairs(A.rare) do row(q.id,X.dyes[q.id].name,'i_dye_'..q.id,q.way,'weaver_'..q.id) end
  row('look','A New Look','i_shears','Let a weaver give a piece the look of another piece.','weaver_look')
  row('job','The Right Colour','i_longdress','A notice board asks for clothes in one colour. Bring them.','weaver_job')
  X.book[#X.book+1]={id='weaver',name='Cloth and Dye',rows=rows}
end

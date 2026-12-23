-- The Book of Names in the library of Lindenhall: a page for each creature of the old tales, with its sign, its weakness and its name.
-- A guest reads a page for leaves. After a victory the hero writes what he knows, and the scholar lets him read another page for it.
--
-- Another pack adds a page of its own to X.names, a list of {id=,name=,rows={...}}. A row has these fields:
--   id, name, look   The creature. id is its name in X.creatures, so the book sees a victory over it.
--   text             What the tale says.          sign, against   The sign of the creature and what helps against it, as short texts.
--   price            The leaves for the page. The normal price is 2.
--   named            The true name. The hero learns it when he reads the page. true_name(hero) can return a name that he learned in another way.
--   have(hero)       True when the hero knows the page without a payment, for example after he met the creature.
--   mob              A list of creatures for the victory, when id is not enough.
-- G.knowsName(id) tells if the hero knows the true name of a creature, and G.learnName(id,name) teaches it.
local N={}
function N.data(A,X)
  X.names=X.names or {}
  local isle={id='elves',name='Tales of the Isle',rows={
    {id='blight_beetle',name='Blight Beetle',look='beetle_blight',text='It came up through the roots, and it still thinks that each tree is a root.',sign='A furrow through the moss, as straight as a string',against='A dead tree or a rock behind you. It stuns itself.'},
    {id='rotten_treant',name='Rotten Treant',look='rotten_treant',text='It was a tree of the elves. Something else wears it now.',sign='A dead tree with two violet lights in it',against='Fire or a light near it. In the dark its wounds close.'},
    {id='dark_stag',name='The Dark Stag',look='dark_stag',price=4,text='It has no eyes for you. It hears your feet, your blade and your breath.',sign='Hooves at night, and no birds',against='Stand still or sneak, and strike when it listens. Its name stops it.',named='Eskerin'},
    {id='unicorn',name='Unicorn',look='unicorn',text='It comes at sunrise and takes the poison out of the grass.',sign='White hair on a thorn',against='Nothing. Do not look for something.'},
    {id='fox_nine',name='Fox with Nine Tails',look='fox_nine',text='It gets one tail for each hundred years. It counts them each morning.',sign='A small flame that walks',against='Good manners. It is older than you.'}}}
  local old={id='old',name='Tales of the Old Realm',rows={
    {id='ogre',name='Ogre',look='ogre',text='It counts to three, and it forgets the two.',sign='Bones with toothmarks as wide as a hand',against='Strong wine. It cannot walk past a jar, and it sleeps.'},
    {id='ettin',name='Ettin',look='ettin',text='One head wants to eat you now. The other one wants salt first.',sign='Two voices and one shadow',against='Strong wine. Both heads drink.'},
    {id='troll',name='Troll',look='troll',text='Its cuts close while you look at them.',sign='A smell of wet stone',against='Strong wine, and then fast blows.'},
    {id='imp',name='Imp',look='imp',text='It is a spark that learned bad words.',sign='Small burnt feet on a table',against='Red beans. It runs, and nobody can say why.'},
    {id='gloamling',name='Gloamling',look='gloamling',text='A piece of the dark that got hungry.',sign='A shadow without a body',against='Light. It hurts more there. It runs from red beans too.'},
    {id='rime_fiend',name='Rime Fiend',look='rime_fiend',price=3,text='The winter sent it, and the winter does not want it back.',sign='Your breath turns white in summer',against='A flame in your hand keeps its cold away.'}}}
  for _,p in ipairs{isle,old} do
    for i=#p.rows,1,-1 do if not X.creatures[p.rows[i].id] then table.remove(p.rows,i) end end
    X.names[#X.names+1]=p
  end
end

function N.game(A,G,kit)
  local X=require 'data'
  local F=A.favour
  local GOLD,GOOD,BAD='ffda48','9ae05a','ff6a7a'
  local B={}
  A.names=B
  local function flags() return G.hero.flags end
  -- All pages in one list. The same creature stands there only one time. The other packs have added their pages now.
  function B.pages()
    if B.list then return B.list end
    local l,seen={},{}
    B.row={}
    for _,p in ipairs(X.names) do
      local q={id=p.id,name=p.name,tab=p.tab,rows={}}
      for _,r in ipairs(p.rows) do if not seen[r.id] then seen[r.id]=true q.rows[#q.rows+1]=r B.row[r.id]=r end end
      if #q.rows>0 then l[#l+1]=q end
    end
    B.list=l
    -- A victory over one of these creatures lets the hero write.
    B.foe={}
    for id,r in pairs(B.row) do if r.mob then for _,m in ipairs(r.mob) do B.foe[m]=id end else B.foe[id]=id end end
    return l
  end
  if not G.knowsName then
    function G.knowsName(id) return flags()['elves_name_'..id]~=nil end
    function G.learnName(id,name)
      if G.knowsName(id) then return false end
      flags()['elves_name_'..id]=true
      G.hero.fame=G.hero.fame+4
      G.say('You learn a name: '..name..'.',GOLD) G.sound('elves_name')
      return true
    end
  end
  function B.price(r) return F.price(r.price or 2) end
  function B.free() return flags().elves_free or 0 end
  function B.knows(r) return flags()['elves_r_'..r.id]==true or r.have and r.have(G.hero) and true or false end
  function B.beaten(r) return flags()['elves_k_'..r.id]==true end
  function B.wrote(r) return flags()['elves_w_'..r.id]==true end
  -- The hero can write one time about each creature that he defeated.
  function B.canWrite(r) return B.beaten(r) and not B.wrote(r) end
  function B.trueName(r) if r.true_name then return r.true_name(G.hero) end return r.named and G.knowsName(r.id) and r.named or nil end
  local function know(r)
    flags()['elves_r_'..r.id]=true
    if r.named then G.learnName(r.id,r.named) end
  end
  function B.read(r)
    if B.knows(r) then return false end
    if F.level()<F.GUEST then return A.deny('The book opens for a Guest of the elves.') end
    if B.free()>0 then flags().elves_free=B.free()-1>0 and B.free()-1 or nil
    elseif not F.spend(B.price(r)) then return false end
    know(r)
    G.sound('elves_page')
    return true
  end
  function B.write(r)
    if not B.canWrite(r) then return false end
    local h=G.hero
    flags()['elves_w_'..r.id]=true
    know(r)
    flags().elves_free=B.free()+1
    h.fame,h.dirty=h.fame+6,true
    G.sound('rank') G.say('You write what you know about the '..r.name:gsub('^The ','')..'. Another page is free for it.',GOLD)
    G.tell('names',r)
    return true
  end
  function B.count()
    local n,all=0,0
    for _,p in ipairs(B.pages()) do for _,r in ipairs(p.rows) do all=all+1 if B.knows(r) then n=n+1 end end end
    return n,all
  end
  G.on('kill',function(m,_,mine)
    if not mine or not m.mob then return end
    B.pages()
    local id=B.foe[m.mob]
    if id and not flags()['elves_k_'..id] then flags()['elves_k_'..id]=true if flags().elves_r_book then G.say('The Book of Names has a line for you to write.',GOLD) end end
  end)
  A.onDeeds[#A.onDeeds+1]=function(M,o)
    o.labels.elves_names='Read'
    M.do_.elves_names=function() flags().elves_r_book=true G.open('elfnames') end
  end
end
return N

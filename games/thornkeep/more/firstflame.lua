-- The court of the First Fire. Each file in the folder firstflame holds one part of it:
--   fire.lua       The tongues of flame, the great sword and the chain, which other files use.
--   body.lua       The feet and the blow of the two great bodies.
--   surtar.lua     Surtar, the First Fire.
--   props.lua      His sword and his chain as bodies of their own, and an iron chain.
--   guard.lua      The Bale Guard with his shield.
--   gloamlord.lua  The Gloam Lord with six arms.
--   priest.lua     The Ash Priest.
--   captive.lua    The captives of the Chain Works.
-- Each file tells above its function cast how long its movements last and when their blows land. G.act takes these two times.
local P={}
local files={'surtar','props','guard','gloamlord','priest','captive'}
function P.models(M,kit) for _,name in ipairs(files) do require('more.firstflame.'..name).models(M,kit) end end
function P.cast(add,C)
  for _,name in ipairs(files) do require('more.firstflame.'..name).cast(add,C) end
  -- The shadow and the rings follow the hips of a body that falls or flies over its place.
  local trunks=require 'models'.trunks
  if trunks then for _,plan in ipairs{'surtar','bale_guard','gloam_lord','ash_priest','captive'} do trunks[plan]=1 end end
end
function P.motion(T)
  for _,name in ipairs(files) do
    local f=require('more.firstflame.'..name)
    if f.motion then f.motion(T) end
  end
end
-- A scene for the speed test: Surtar and four Bale Guards in a cave. The scene lends their rows when the game does not have them.
function P.trial(T)
  T.scene('firstflame','Surtar and 4 Bale Guards in a cave',function()
    local G,X=require 'game',require 'data'
    local function lend(id,o)
      if X.creatures[id] then return end
      local c={}
      for k,v in pairs(X.creatures.daemon) do c[k]=v end
      c.id,c.look,c.shot,c.shot2=id,id,nil,nil
      for k,v in pairs(o) do c[k]=v end
      X.creatures[id]=c
    end
    lend('surtar',{name='Surtar',size=7,body=1,reach=3})
    lend('bale_guard',{name='Bale Guard',size=4,body=.6,reach=2})
    T.cave('The Ember Stair',3) T.alone()
    T.creatures('surtar',1) T.creatures('bale_guard',4)
    -- Each body plays its movements in turn, so the scene also shows the largest pictures.
    local plays={surtar={{'heavy',2,1},{'sweep',2,1},{'lash',2,1},{'wing',2,1},{'stomp',2,1},{'roar',2,.6}},bale_guard={{'heavy',1.5,.7},{'bash',1.3,.6},{'sweep',1.5,.7}}}
    local fight,at,n=T.fight(),0,0
    return function(t)
      fight(t)
      if t<at then return end
      at,n=t+2.2,n+1
      for i,m in ipairs(G.mobs) do
        local l=plays[m.mob]
        if l then local q=l[(n+i)%#l+1] G.act(m,q[1],q[2],q[3]) end
      end
    end
  end)
end
return P

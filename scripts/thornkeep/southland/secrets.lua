-- The things that nobody tells the hero about. places.finds holds the place of each one, and the pack holds the rules.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
return function(kit,L,X)
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local at,rnd,hash,fbm,put,wet=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout,build,rid=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout,kit.build,kit.rid
  local flat,prop,set,house,ring,place=X.flat,X.prop,X.set,X.house,X.ring,X.place
  local spawn,chest,person=kit.spawn,kit.chest,kit.person
  places.finds={}
  -- No tree and no plant grows within 2 tiles, because it takes the button from the secret thing.
  local function quiet(x,y) for v=y-2,y+2 do for u=x-2,x+2 do local i=at(u,v) if keepout[i]==0 then keepout[i]=1 end end end end
  local function find(key,x,y,o) local q=o or {} q.key,q.x,q.y=key,x,y places.finds[#places.finds+1]=q quiet(x,y) end
  local S={find=find}
  -- A dry isle in the mire or a beach.
  local function islet(cx,cy,rx,ry,top,seed)
    for y=cy-ry-3,cy+ry+3 do for x=cx-rx-3,cx+rx+3 do
      local i=at(x,y)
      local d=1-sqrt(((x-cx)/rx)^2+((y-cy)/ry)^2)+(fbm(x/4,y/4,seed)-.5)*.3
      if keepout[i]<2 then
        if d>0 then hf[i]=9+min(top,d*9) terrain[i]=d<.16 and T.mud or T.bog things[i]=0 keepout[i]=1
        elseif d>-.35 and terrain[i]~=T.water then hf[i]=8 terrain[i]=T.murk things[i]=0 end
      end
    end end
    kit.settle(cx-rx-4,cy-ry-4,cx+rx+5,cy+ry+5)
  end
  S.islet=islet

  -- Bonewind Steppe -----------------------------------------------------------------
  function S.steppe()
    -- The bell of the city, the great skull, and the beach in the gorge.
    find('bell',685,109,{gx=688,gy=113})
    find('skull',674,85)
    local cx=L.cove
    local cy=floor(L.gorge[cx]-6.4)
    set(cx,cy,{-4,-1,'crate',-3,-2,'barrel',-2,-2,'crate',2,-2,'tent',2,1,'campfire',4,1,'logs',-6,1,'boat',0,-3,'bones',7,0,'creel'})
    chest(cx-1,cy-2,4)
    for y=cy-3,cy+3 do for x=cx-7,cx+8 do local i=at(x,y) if keepout[i]==0 then keepout[i]=1 end end end
    find('cove',cx,cy,{r=6})
  end

  -- Cloudstair --------------------------------------------------------------------------
  function S.hills()
    find('pool',694,240,{r=5})
    local lamps={{655,294},{671,294},{655,306},{671,306}}
    for _,l in ipairs(lamps) do put(l[1],l[2],'coldlamp') quiet(l[1],l[2]) keepout[at(l[1],l[2])]=2 end
    find('names',663,300,{lamps=lamps})
    -- A hut in the bamboo. No road leads to it.
    local hx,hy=585,205
    flat(hx-2,hy-2,hx+8,hy+9,{soft=4,ground='jade'})
    house(hx,hy,6,6,{wall='reedwall',roof='thatch',side='y',back={'bed','shelf','','hearth'},set={{4,4,'table'}},who={'hermit','ranger','Quill','who lives alone',x=3,y=3}})
    set(hx,hy,{-1,7,'herbrack',7,2,'logs',7,6,'well',-1,2,'stonelamp'})
    ring(hx+3,hy+4,9.5,34,'bamboo',{gap=function(x,y) return x>hx+9 and abs(y-hy-9)<2 end}) ring(hx+3,hy+4,11,40,'bamboo',{turn=.1,gap=function(x,y) return x>hx+9 and abs(y-hy-10)<2 end})
    find('hut',hx+3,hy+7,{r=5})
  end

  -- Lantern Mire ------------------------------------------------------------------------
  function S.mire()
    -- A tree with many lanterns on an isle that only a boat can reach.
    islet(680,389,6,5,3,1601)
    prop('lanterntree',679,387)
    set(680,389,{3,2,'stele',-3,3,'candles',2,-3,'creel'})
    find('tree',680,390,{r=3})
    -- The star on the floor of the mage. It is no secret, but the pack keeps its place in the same list.
    find('star',L.star[1],L.star[2])
    -- A boat that sank beside a small isle.
    islet(648,392,5,4,2.4,1602)
    set(648,392,{3,3,'reeds',-3,-1,'bones',0,-2,'mangrove'})
    find('wreck',646,394,{r=2})
    -- Green fireflies lead to a chest.
    -- Each point lies on dry ground, because the hero follows them on foot.
    local way={{664,348},{668,340},{664,330},{672,326},{683,324},{690,326}}
    for _,q in ipairs(way) do quiet(q[1],q[2]) end
    find('flies',664,348,{way=way})
  end

  -- Redpan ------------------------------------------------------------------------------
  function S.valley()
    -- The floor picture shows a loose stone when the sun stands high.
    find('floor',656,456,{r=1.6})
    -- A scarecrow with a key in its coat, and the cellar of the old inn.
    put(698,465,'scarecrow') keepout[at(698,465)]=2
    find('scarecrow',698,465)
    put(635,458,'hatch') keepout[at(635,458)]=2
    find('cellar',635,458)
  end
  -- The five stones that sing at the bottom of the mine, and the people of the upper level.
  function S.mine(mine)
    local hall=mine.levels[3].hall
    local hx,hy=hall[1],hall[2]
    for k,q in ipairs{{-4,1},{-3,-2},{0,-4},{3,-3},{4,1}} do
      local x,y=hx+q[1],hy+q[2]
      put(x,y,'songstone')
      find('song'..k,x,y,{note=k})
    end
    find('choir',hx,hy,{r=3})
    local x,y=kit.spot('The Singing Mine',1,nil,nil,8) person('dust_folk','foreman',x,y,{name='Dag Holloway',title='the foreman of the mine',roam=3})
    local up=mine.levels[1].up
    x,y=kit.spot('The Singing Mine',1,up[1],up[2],5) person('miner','drover',x,y,{name='Nell Tapper',title='who digs copper',roam=4})
  end
  return S
end

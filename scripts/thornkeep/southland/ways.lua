-- The ways of the Long Land: roads, travel arches, the caves and the gates in the sea. Coordinates are tiles.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
return function(kit,L,X)
  local Y={}
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local at,rnd,hash,fbm,put=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put
  local hf,terrain,floors,things,keepout=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout
  local road,flat,prop,set=X.road,X.flat,X.prop,X.set

  function Y.roads()
    local name='The Long Road'
    -- From the landing in the north to the bridge, and from the bridge to the round gate.
    road(name,'dirt',{{599,70},{609,82},{609,86},{626,106},{650,179}})
    road(name,'dirt',{{626,106},{662,112}}) road(name,'dirt',{{626,106},{611,124}}) road(name,'dirt',{{626,106},{640,95}})
    road(name,'cobble',{{650,199},{640,268},{640,270}})
    -- From the round gate down through the wall of the hills to Reedholm, through the mire, and through the pass to Dustwall.
    road(name,'cobble',{{640,275},{629,300}}) road(name,'dirt',{{629,300},{637,366}},{bridge=22})
    road(name,'dirt',{{607,401},{655,410},{655,433}},{bridge=22})
    -- Small ways.
    local trail='A trail of the Long Land'
    local thin={wide=.9,bridge=22}
    road(trail,'dirt',{{599,64},{566,38}},thin) road(trail,'dirt',{{584,40},{674,52}},thin)
    road(trail,'dirt',{{636,150},{656,150}},thin) road(trail,'dirt',{{640,152},{630,153}},thin)
    road(trail,'jade',{{640,268},{617,259}},thin) road(trail,'cobble',{{645,274},{660,293}},thin) road(trail,'cobble',{{664,293},{675,290}},thin)
    road(trail,'jade',{{652,220},{635,214}},thin) road(trail,'jade',{{653,232},{688,241}},thin)
    road(trail,'dirt',{{637,352},{690,352}},thin) road(trail,'dirt',{{655,411},{664,406}},thin)
  end

  -- The mouth of a cave at the foot of a wall of rock. It opens to the south, and the hero arrives 3 tiles before it.
  local function mouth(x,y,o)
    o=o or {}
    local h=flat(x-3,y-1,x+4,y+5,{h=o.h,soft=o.soft or 2,ground=o.ground})
    if o.rock then
      for v=y-6,y-2 do for u=x-6,x+5 do
        local i=at(u,v)
        if keepout[i]<2 then hf[i]=max(hf[i],h+o.rock*(v<y-3 and 1 or .86)+(fbm(u/3,v/3,1501)-.5)*4) terrain[i]=T.greyrock things[i]=0 keepout[i]=1 end
      end end
      kit.settle(x-7,y-7,x+7,y+1)
    end
    put(x,y,'cavemouth') keepout[at(x,y)]=2
    return h
  end
  -- The stones of the old road builders: pale walls, pale floors and still water.
  local pale={floor='palestone',wall='palewall',rim='marble',natural=false,pool='waterpool',dark={.17,.24,.33},lamp='firebowl',cover='palecolumn',decor={'palecolumn','rubble','brokenwall','rubble','creel'}}
  local function with(o) local q={} for k,v in pairs(pale) do q[k]=v end for k,v in pairs(o) do q[k]=v end return q end
  local POOL=2
  -- A road below the sea: two walks beside a channel with two bridges, and three chambers.
  local function underroad(b)
    b.area(32,32,26,6.5)
    b.area(32,32,19.5,2,POOL)
    b.bridge({{22.5,28},{22.5,36}},3) b.bridge({{41.5,28},{41.5,36}},3)
    b.room(18,17,5,4,'side') b.room(46,17,5,4,'side') b.room(32,49,7,5,'side')
    b.way({{18.5,17},{18.5,27}},3) b.way({{46.5,17},{46.5,27}},3) b.way({{32.5,49},{32.5,37}},3)
    b.up,b.down={8,32},{56,32}
    b.look,b.guard={56,35},{53,28}
    for x=12,52,5 do for _,y in ipairs{26,37} do if abs(x-32)>2 and abs(x-18)>2 and abs(x-46)>2 then b.cover[#b.cover+1]={x,y} end end end
    b.far,b.turn,b.passage=6,false,true
  end
  function Y.caves()
    local gate=L.ids[4]
    -- The Low Road: the short way below the sea, from the south coast of the old land to the valley of Dustwall. It is safe.
    mouth(591,443,{h=16,soft=2,rock=20})
    local low=kit.dungeon{name='The Low Road',title='An old road goes below the sea',tier=2,ex=362,ey=449,path=true,tune='southland_deep',dark={.17,.24,.33},
      doors={{level=1,ex=591,ey=443,door=false}},levels={{plan=underroad,title='The Road Below the Sea',look=with{},mobs={}}}}
    Y.low=low
    -- The Bell Halls: the long way. The old city sank, and somebody still rings its bell. The stair lies in the south chamber of the road.
    local one=low.levels[1]
    local sx,sy=one.x0+33,one.y0+51
    local halls=kit.dungeon{name='The Bell Halls',title='The old city lies here, below the mire',tier=4,ex=sx,ey=sy,below={'The Low Road',1},boss='bell_warden',bossTime=1800,tune='southland_deep',dark={.13,.24,.27},
      levels={
        {plan='halls',title='The Broken Stair',look=with{floor='flag',wall='brick',rim='marble',dark={.17,.23,.27},decor={'rubble','creel','bones','brokenwall','palecolumn'}},mobs={'drowned','rat','slime'},guard={'drowned',2},tier=3},
        {plan='gorge',title='The Street Below',look=with{lamp='mirelamp'},mobs={'drowned','skeleton','mire_viper'},guard={'wraith',1},tier=3},
        {plan='pit',title='The Choir Steps',look=with{floor='palestone',lamp='stonelamp',decor={'palecolumn','statue','rubble','brokenwall','candles'}},mobs={'drowned','wraith','bog_slime','skeleton_archer'},guard={'golem',1}},
        {plan='arena',title='The Bell Floor',look=with{lamp='firebowl',rim='starfloor'},mobs={'drowned','skeleton','wraith'}}}}
    Y.halls=halls
    -- A man sits beside the broken stair and explains both ways.
    local px,py=kit.spot('The Low Road',1,one.x0+30,one.y0+47)
    kit.person('toll','drover',px,py,{name='Hark Bellamy',title='who counts heads',roam=1.5})
    -- A rope goes from the treasure of the last level up to the ruin of a bell tower in the mire. Nobody finds it from above.
    local v=halls.levels[4].vault
    local rx,ry=kit.spot('The Bell Halls',4,v[1],v[2])
    local tx,ty=649,346
    flat(tx-4,ty-4,tx+4,ty+4,{h=12,soft=3,ground='bog'})
    X.pave(tx-3,ty-3,tx+3,ty+3,'palestone',.3)
    set(tx,ty,{-4,-4,'palecolumn',4,-4,'palecolumn',-4,4,'palecolumn',0,-4,'brokenwall',-2,-4,'brokenwall',-4,0,'brokenwall',-4,-2,'brokenwall',4,-1,'brokenwall',3,3,'rubble',-3,2,'rubble'})
    put(tx,ty,'shaft') keepout[at(tx,ty)]=2 put(rx,ry,'rope')
    halls.row.ropes={{level=4,x=rx,y=ry,to=0,tx=tx,ty=ty}}
    X.place('belfry','The Drowned Belfry',tx,ty,7,'Only the upper part of a bell tower stands above the mire.')
    -- The mine below the keep of Dustwall. The first level lies inside the guard, so new miners learn there. No creature comes up to it.
    mouth(640,451,{h=15,soft=0})
    set(640,451,{-3,0,'crate',-4,1,'barrel',4,0,'logs',5,1,'cart',-2,0,'lamp',3,0,'lamp',-6,0,'iron_rock',7,0,'copper_rock'})
    local mine=kit.dungeon{name='The Singing Mine',title='The rock sings here at night',tier=2,ex=640,ey=451,door=false,tune='southland_mine',dark={.28,.23,.2},
      levels={
        {plan='warren',title='The Upper Drift',look='mine',mobs={},decor={'iron_rock','copper_rock','iron_rock','logs','silver_rock','crate','cart'},rare=9},
        {plan='gorge',title='The Deep Drift',look='mine',mobs={'bat','spider','rat'},guard={'golem',1},decor={'iron_rock','silver_rock','rubble','copper_rock','boulder','logs'}},
        {plan='arena',title='The Stone Choir',look='cave',mobs={'bat','spider','gargoyle'},tier=3,dark={.26,.22,.36},decor={'stalagmite','silver_rock','crystal','boulder','stalagmite'}}}}
    Y.mine=mine
  end
  -- The camp of the rustlers in the wood north of the pass. They keep the red cows of Dustwall in a pen.
  function Y.camp()
    local cx,cy=672,407
    flat(cx-7,cy-5,cx+7,cy+5,{soft=4,ground='grass',shore=2})
    for y=cy-5,cy+5 do for x=cx-7,cx+7 do local d=sqrt(((x-cx)/7)^2+((y-cy)/5)^2)+(fbm(x/3,y/3,1511)-.5)*.7 local i=at(x,y) if d<.72 then terrain[i]=T.dirt end end end
    set(cx,cy,{0,0,'campfire',-5,-3,'tent',-1,-4,'tent',4,-3,'tent',-6,1,'cart',-3,2,'logs',2,2,'crate',-4,-1,'barrel',5,0,'banner',6,3,'hay',-1,3,'bones'})
    kit.chest(cx+6,cy-2,3)
    local spawn=kit.spawn
    spawn('rustler',cx-3,cy+1,2,{r=3,t=240}) spawn('rustler',cx+3,cy+3,2,{r=3,t=240}) spawn('red_tolly',cx+1,cy-1,1,{lord=true,t=1800,r=1})
    spawn('cow_red',cx+5,cy+5,3,{r=3,t=300})
    X.place('rustlers','The Rope Camp',cx,cy,10,'Tents, ropes and red cows with the sign of Dustwall.')
  end
  -- Two pairs of stone serpents stand in the sea. A word carries a boat from one pair to the other one.
  function Y.gates()
    kit.late('The Serpent Gate',476,392,496,418) kit.late('The Serpent Gate, east',520,360,540,382)
    for _,q in ipairs{{486,398,'serpent_b'},{486,412,'serpent_a'},{530,364,'serpent_b'},{530,378,'serpent_a'}} do prop(q[3],q[1],q[2],{water=true,h=8}) end
    kit.chase(476,394,496,416) kit.chase(520,360,540,382)
    places.seagates={{x=486.5,y=405.5,tx=533,ty=371.5,r=6.5},{x=530.5,y=371.5,tx=484,ty=405.5,r=6.5}}
  end
  function Y.arches()
    kit.arch('Redcliff Arch',616,76,{to={609,82}})
    kit.arch('Cloudstair Arch',630,262,{to={640,268}})
    kit.arch('Reedholm Arch',641,376,{to={638,366}})
    kit.arch('Dustwall Arch',646,488,{to={655,482}})
  end
  return Y
end

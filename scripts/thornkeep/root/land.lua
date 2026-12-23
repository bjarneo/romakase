-- The places of the pack root on the land: the isle of the hydra in the Lantern Mire, the serpent in the closed valley of Redgate Isle, and
-- calm ground around the pier of Frostmark.
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
return function(kit)
  local places,floors,things,terrain,region,hf,keepout,at,put,T,K,fbm,hash=kit.places,kit.floors,kit.things,kit.terrain,kit.region,kit.hf,kit.keepout,kit.at,kit.put,kit.T,kit.K,kit.fbm,kit.hash
  local spawn=kit.spawn
  local q=places.root

  -- The hydra. Her isle lies south of the Drum Isle, and a row of tussocks leads there.
  do
    local cx,cy,rx,ry=703,377,12,10.4
    local x0,y0,x1,y1=cx-rx-3,cy-ry-3,cx+rx+3,cy+ry+3
    x0,y0,x1,y1=floor(x0),floor(y0),floor(x1)+1,floor(y1)+1
    kit.chase(x0-4,y0-4,x1+4,y1+4)
    kit.late('The Isle of Necks',x0-1,360,x1+1,y1+1)
    for y=y0,y1 do for x=x0,x1 do
      local i=at(x,y)
      local d=1-sqrt(((x-cx)/rx)^2+((y-cy)/ry)^2)+(fbm(x/4,y/4,1701)-.5)*.22
      if keepout[i]<2 then
        if d>0 then hf[i]=9+min(2,d*9) terrain[i]=d<.14 and T.mud or fbm(x/5,y/5,1702)>.6 and T.mud or T.bog things[i]=0 keepout[i]=2
        elseif d>-.4 and terrain[i]~=T.water then hf[i]=8 terrain[i]=T.murk things[i]=0 end
      end
    end end
    -- The tussocks: a way of mud with three tiles.
    for y=360,floor(cy-ry)+3 do
      local mx=cx-1+floor(2*math.sin(y*.7)+.5)
      for x=mx-2,mx+2 do
        local i=at(x,y)
        if keepout[i]<2 or terrain[i]==T.murk then
          if terrain[i]==T.murk or terrain[i]==T.bog then hf[i]=9 terrain[i]=abs(x-mx)==2 and T.bog or T.mud end
          things[i],keepout[i]=0,2
        end
      end
    end
    kit.settle(x0-2,358,x1+2,y1+2)
    local h={x=cx+.5,y=cy+.5,r=8.6,rocks={}}
    q.hydra=h
    -- Two frames of old trees with a rock on ropes. The post of the rope stands on the outer side of its frame, so the rock hangs between the
    -- hero at the post and the hydra. The hero cuts the rope with a blow, an arrow or fire.
    for _,p in ipairs{{cx-7,cy-3,cx-7,cy-3},{cx+4,cy+1,cx+6,cy+3}} do
      local x,y=p[1],p[2]
      for j=0,2 do for i=0,2 do local k=at(x+i,y+j) things[k]=0 if i==0 and j==2 or i==2 and j==0 then put(x+i,y+j,'root_block') end keepout[k]=2 end end
      put(p[3],p[4],'rope_post')
      h.rocks[#h.rocks+1]={x=x+1.5,y=y+1.5,frame={x,y},post={p[3],p[4]}}
    end
    -- What is left of other hunters, and reeds at the shore.
    for _,p in ipairs{{-9,3,'bones'},{8,5,'bones'},{2,-7,'bones'},{-3,7,'bones'},{0,8,'logs'},{-10,-1,'reeds'},{10,1,'reeds'},{-7,-6,'reeds'},{7,-6,'reeds'},{-6,6,'reeds'},{6,7,'reeds'}} do
      local x,y=cx+p[1],cy+p[2]
      if K[p[3]] and things[at(x,y)]==0 and terrain[at(x,y)]~=T.murk then put(x,y,p[3]) end
    end
    spawn('hydra',cx,cy,1,{lord=true,t=1800,r=1})
    -- Wick Fenn waits with his torch at the first tussock.
    h.wait={cx-1+.5,362.5}
    -- A small camp shows where he waits.
    for _,p in ipairs{{-4,1,'campfire'},{4,1,'logs'}} do local x,y=cx-1+p[1],361+p[2] if K[p[3]] and things[at(x,y)]==0 and not kit.wetTile(x,y) then put(x,y,p[3]) end end
  end

  -- The serpent lies in the middle of the closed valley. The valley opens when Mother Osa tells about it.
  do
    local v=places.eight_valley
    local cx,cy=floor(v.cx),floor(v.cy)
    for y=cy-3,cy+3 do for x=cx-3,cx+3 do local i=at(x,y) if things[i]>0 and K[things[i]].name~='tub' then things[i]=0 end keepout[i]=2 end end
    -- Nothing solid stands between the hill and the barrels.
    for y=v.y0+3,v.y1-3 do for x=v.x0+3,v.x1-3 do local i=at(x,y) local t=things[i]>0 and K[things[i]] if t and t.solid and t.name~='tub' and (x-cx)^2+(y-cy)^2<81 then things[i]=0 end end end
    spawn('eight_serpent',cx,cy,1,{lord=true,t=1800,r=1})
    q.serpent={x=cx+.5,y=cy+.5,r=10}
    kit.skip(cx,cy,'the closed valley')
  end

  -- The west wood of Alvey heals after the fall of Nidhogg. A spawn with the field on asks a rule of the pack.
  do
    local l=places.spawns
    local n=0
    for _,s in ipairs(l) do
      if s.k=='blight_beetle' and not s.on then s.on='root_sick' n=n+1 elseif s.k=='rotten_treant' and not s.on then s.on='root_rotten' n=n+1 end
    end
    q.sick=n
    -- The wood is sick to its roots: its oaks and its willows are dead, until the hero ends the hunger below.
    for y=49,90 do for x=16,55 do
      local i=at(x,y)
      local t=things[i]>0 and region[i]==places.alvey.wood and K[things[i]].name
      if t=='oak' or t=='willow' then things[i]=kit.ids and kit.ids.deadtree or 0 if things[i]==0 then put(x,y,'deadtree') end end
    end end
    for _,p in ipairs{{24,70},{30,80},{19,63}} do
      -- The closest open tile takes the deer.
      local best,bd
      for y=p[2]-4,p[2]+4 do for x=p[1]-4,p[1]+4 do
        local d=(x-p[1])^2+(y-p[2])^2
        if (not bd or d<bd) and things[at(x,y)]==0 and not kit.wetTile(x,y) then best,bd={x,y},d end
      end end
      if best then spawn('deer',best[1],best[2],2,{on='root_healed',r=5}) end
    end
  end

  -- The ferry of Alvey: nothing hunts near the pier of Frostmark.
  do
    local p=places.alvey and places.alvey.north or {x=124,y=60}
    local l=places.spawns
    local hunts={skeleton=true,white_bear=true,ettin=true,sea_serpent=true,frost_wolf=true,wolf=true,bandit=true,zombie=true,ice_golem=true,wraith=true,drowned=true,orc=true,troll=true}
    local n=0
    for i=#l,1,-1 do local s=l[i] if hunts[s.k] and not s.lord and (s.x-p.x)^2+(s.y-p.y)^2<19^2 then table.remove(l,i) n=n+1 end end
    q.calm={x=p.x,y=p.y,r=19,n=n}
  end
end

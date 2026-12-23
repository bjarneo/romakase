-- The ways out of The First Fire: the three doors of The Dark Gallery, and the door in the hills beside Rowanmere at the end of the way up.
return function(kit,cave,q)
  local at,put=kit.at,kit.put
  -- The doors stay closed until the ember of their cave opens them from inside. The rules hold them.
  q.ways={}
  for i,host in ipairs{{'The Silk Deeps',4},{'The Winterway',5,281,858},{'The Wyrm Stair',5}} do
    local d=q.doors[i]
    local x,y=kit.spot(host[1],host[2],host[3],host[4],host[3] and 0 or 5)
    kit.link(d.x,d.y,x,y,'ff_way','ff_way')
    q.ways[i]={x=x,y=y,cave=host[1]}
  end
  local x,y=kit.near(1,302,236,6)
  kit.field(x,y,4,{name='The Morning Door',soft=7})
  kit.path(x,y+3,{name='The Morning Door, path',min=4})
  kit.link(q.top[1],q.top[2],x,y,'ff_dawn_in','ff_dawn')
  q.morning={x=x,y=y}
end

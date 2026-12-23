-- The Ashkai. A mask or a crown tells the role: the heron leads the scouts, the lizard its riders, and roots with branches the singers.
-- The people of Reedholm take the places of the stand-ins in southland.lua, and the rider takes the saddle of the ridge lizard.
return function(add,C)
  local tan,brown,deep,dark,umber=0xb87a4c,0x8a5636,0x6c4028,0x4f2f22,0x9a6440
  local black,grey,snow=0x241a1e,0x8a8488,0xeceaf0
  local blue,ochre,clay=0x3f86c8,0xe0a040,0x9a5a34
  local function ashkai(name,o,w,h) if C[name] then C[name].others=nil end add(name,'ashkai',o,w or 46,h or 50) return o end
  local function other(name,as,o)
    local c=C[name]
    add(as,'ashkai',o,c.w,c.h)
    c.others=c.others or {}
    c.others[#c.others+1]=as
  end
  local function like(o,more) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(more) do t[k]=v or nil end return t end
  local cream,moss,sand,night=0xf0e6c8,0x7a8a4a,0xd8c48a,0x34428a
  local hunter=ashkai('ashkai_hunter',{skin=deep,hair=black,style='ridge',paint=1,armor='grasswrap',shins='leafkilt',over='shellguard',feet='reedwraps',wraps=true,helm='fincap',weapon='spear',shape='reed_spear',turtle=0x6a8a5a})
  ashkai('ashkai_huntress',{woman=true,breast=true,skin=brown,hair=black,style='shells',paint=2,armor='grasstop',armorc=cream,shins='leafkilt',shinsc=0x4a7a8a,shinsf=ochre,feet='reedwraps',wraps=true,helm='beetlecrown',weapon='bow',shape='reed_bow',quiver=true})
  ashkai('ashkai_scout',{skin=dark,hair=black,mask=true,paint=3,armor='grasswrap',armorc=moss,armorf=cream,shins='reedskirt',shinsc=0x5a6a3c,short=true,mantle='reedcloak',helm='heronmask',weapon='staff',shape='blowpipe',few=true},50,54)
  ashkai('ashkai_singer',{woman=true,breast=true,skin=umber,hair=black,mask=true,paint=4,armor='grasstop',armorc=cream,armorf=ochre,shins='reedskirt',shinsc=0x9a4a34,shinsf=0xf0dca0,flap=blue,helm='rootmask',drum=true},50,58)
  local rider={skin=brown,hair=black,mask=true,paint=2,armor='grasswrap',armorc=0xe8c878,armorf=0x2f7a7a,shins='leafkilt',shinsc=0x4f8a7a,over='shellguard',helm='lizardmask',weapon='knife',shape='throw_rope'}
  ashkai('ashkai_rider_foot',rider,50,54)
  ashkai('ashkai_rider',like(rider,{mount=C.mounts.ridge_lizard}),100,96)
  ashkai('reed_rider',C.ashkai_rider.o,100,96)
  ashkai('ashkai_elder',{skin=brown,hair=snow,style='shells',whiskers='full',beard=snow,paint=1,armor='grasswrap',armorc=0xf4eedc,shins='reedskirt',shinsc=0x3a6a9a,helm='lilycrown',beads=true,weapon='staff',shape='heron_staff',few=true})
  other('ashkai_elder','ashkai_elder_2',{woman=true,breast=true,skin=dark,hair=snow,style='pair',ribbon=ochre,paint=3,armor='grasstop',armorc=0xf4eedc,armorf=ochre,shins='reedskirt',shinsc=0x3f7a6a,helm='lilycrown',helmc=0x4f8a6a,beads=ochre,weapon='staff',shape='heron_staff',few=true})
  local carver=ashkai('ashkai_carver',{skin=umber,hair=grey,style='cloud',whiskers='full',beard=grey,paint=2,armor='grasswrap',armorc=0xf4eedc,armorf=blue,shins='reedskirt',short=true,shinsc=0x4a7a8a,helm='shellcap',beads=ochre,weapon='axe',shape='carving_adze',few=true,carver=true,wide=1.08})
  local cook=ashkai('ashkai_cook',{woman=true,breast=true,skin=deep,hair=black,style='cloud',paint=1,armor='grasstop',armorc=0xe8b04a,armorf=cream,shins='reedskirt',shinsc=0x8a3f34,shinsf=0xf0dca0,flap=cream,sash=cream,helm='reedcrown',weapon='staff',shape='big_spoon',few=true,wide=1.16})
  ashkai('ashkai_child',{skin=deep,hair=black,style='cloud',paint=3,armor='grasswrap',armorc=0xe8c878,shins='leafkilt',shinsc=0x4a7a8a,age=2,head=1.2,k=.76},38,38)
  other('ashkai_child','ashkai_child_2',{woman=true,skin=tan,hair=black,style='pair',ribbon=ochre,paint=1,armor='grasstop',armorc=cream,armorf=ochre,shins='reedskirt',shinsc=0x9a4a34,flap=ochre,age=1,head=1.3,k=.68})
  other('ashkai_child','ashkai_child_3',{skin=dark,hair=black,style='ridge',paint=2,armor='grasswrap',armorc=moss,armorf=cream,shins='leafkilt',helm='reedcrown',age=3,head=1.08,k=.87})

  -- Reedholm -------------------------------------------------------------------------
  ashkai('reed_man',{skin=deep,hair=black,style='ridge',paint=2,armor='grasswrap',shins='reedskirt',short=true,shinsc=0x4a6a5a,net=true})
  other('reed_man','reed_man_2',{skin=umber,hair=grey,style='shells',whiskers='full',beard=grey,paint=3,armor='grasswrap',armorc=0x6a8a9a,armorf=cream,shins='leafkilt',helm='reedcrown',creel=true})
  other('reed_man','reed_man_3',{skin=tan,hair=black,style='cloud',paint=4,armor='grasswrap',armorc=cream,armorf=ochre,shins='reedskirt',shinsc=0x9a4a34,short=true,beads=true})
  ashkai('reed_woman',{woman=true,breast=true,skin=brown,hair=black,style='pair',paint=1,armor='grasstop',armorc=cream,shins='reedskirt',beads=true})
  other('reed_woman','reed_woman_2',{woman=true,breast=true,skin=dark,hair=black,style='cloud',paint=3,armor='grasstop',armorc=0xe0a040,armorf=cream,shins='reedskirt',shinsc=0x3f7a6a,flap=cream,creel=true})
  other('reed_woman','reed_woman_3',{woman=true,breast=true,skin=tan,hair=0x4a2a20,style='shells',paint=2,armor='grasstop',armorc=0x7aa09a,armorf=cream,shins='reedskirt',shinsc=0x7a4a5a,helm='reedcrown'})
  ashkai('boatwright',like(carver,{skin=dark,hair=black,style='ridge',whiskers=false,beard=false,helm=false,armorc=0x6a8a9a,armorf=cream,paint=4,wide=1.14}))
  other('boatwright','boatwright_2',{woman=true,breast=true,skin=umber,hair=black,style='ridge',paint=1,armor='grasstop',armorc=0xe8c878,armorf=clay,shins='leafkilt',shinsc=0x4a7a8a,beads=true,weapon='axe',shape='carving_adze',few=true,carver=true})
  ashkai('eel_cook',cook)
  ashkai('reed_guard',like(hunter,{armorc=0x5a8a9a,armorf=cream,helmc=0x3f6a7a,fin=0x6fc0a8,turtle=0x3f6a7a}))
  other('reed_guard','reed_guard_2',like(hunter,{woman=true,breast=true,skin=umber,style='shells',paint=3,armor='grasstop',armorc=0x5a8a9a,armorf=cream,helmc=0x3f6a7a,fin=0x6fc0a8,turtle=0xb8884a}))
  -- The one who reads the stars wears the night: dark blue cloth with pale points.
  ashkai('star_mage',{woman=true,breast=true,skin=dark,hair=snow,style='shells',paint=3,armor='grasstop',armorc=night,armorf=0xf0c850,shins='reedskirt',shinsc=night,shinsf=0xf0c850,flap=0xf4eedc,mantle='reedcloak',mantlec=0x2a3468,mantlef=0x4a62b0,helm='beetlecrown',helmc=0xe8b040,helme=0x34428a,helmf=0x7a90e0,wing2=0xfffbe0,weapon='staff',shape='heron_staff',metal=0xf0c850,few=true,beads=ochre})
  -- The keeper of the bank wears a collar of shells and the green cloth of the lagoon.
  ashkai('reed_banker',{skin=brown,hair=black,style='cloud',whiskers='chin',beard=black,paint=2,armor='grasswrap',armorc=0x3f7a6a,armorf=0xf0c850,shins='reedskirt',shinsc=0x2f5a5a,shinsf=0xf0c850,flap=cream,over='shellguard',helm='shellcap',wide=1.1})
  -- The people of Reedholm with a name of their own. The others take the looks in turn.
  C.persons=C.persons or {}
  for name,look in pairs{
    ['Ysolde Marsh']='reed_woman',['Maeve Sallow']='reed_woman_2',['Mirth Osier']='reed_woman_3',['Petra Rill']='reed_woman_2',['Iva Tallow']='reed_woman_3',['Old Nessa Fenn']='ashkai_elder_2',
    ['Wim']='ashkai_child_3',['Aldo Teasel']='reed_man',['Jonne Sedge']='reed_man_3',['Pip Cattail']='reed_man_3',['Stig Eelgrass']='reed_man_2',['Bo Ferrow']='reed_man',
    ['Dorrek Umber']='boatwright',['Hanne Umber']='boatwright_2',['Tobin Lark']='reed_banker',['Ilka Heron']='ashkai_huntress',
    ['Harl Bulrush']='reed_guard',['Orsa Finn']='reed_guard_2',['Gunnar Mire']='reed_guard',['Teo Lath']='reed_guard',['Sigrid Weir']='reed_guard_2'} do C.persons[name]=look end
end

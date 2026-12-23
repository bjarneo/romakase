-- The look of the marks on the ground: the sheet with their patterns and shapes, and the part of the scene shader that draws them.
-- scripts/make-thornkeep-marks.lua draws the sheet. marks.lua holds the rules that the shader follows.
local A={W=512,H=880,CELL=128,count=0}
-- The patterns fill the top of the sheet. One cell holds one kind and covers 4 by 4 tiles.
A.kinds={'slam','fire','frost','thorns','venom','shadow','storm','holy','water','blood','silk','wind'}
-- The shapes that rise at a blow. v is the number of variants, which stand side by side. foot is the room below the foot.
A.shapes={}
local function shape(name,v,x,y,w,h,foot) A.shapes[name]={v=v,x=x,y=y,w=w,h=h,foot=foot} A.count=A.count+v end
shape('stone',3,0,384,64,96,12) shape('ice',3,192,384,64,96,12) shape('dart',2,384,384,64,96,12)
shape('thorn',3,0,480,64,96,12)
shape('flash',3,0,576,64,192,10) shape('beam',1,192,576,64,192,14)
-- These shapes are films, and the variants are their pictures.
shape('shade',4,256,576,64,96,12) shape('splash',8,0,768,64,96,16)
-- A rock that turns in the air, an arrow with its point at the foot, and what holds the feet of a body.
shape('rock',8,192,480,40,40,20) shape('arrow',1,256,672,24,64,4) shape('bind',4,192,520,80,56,20)
-- A burning ball for bolts and for a breath. Its red channel holds the heat, and the shader gives it the colours of a kind.
shape('ball',4,284,672,56,56,28)
A.heat={ball=true,splash=true}
local PX,PY=0,866          -- The place of the colours.
-- The records for the renderer. Its texture coordinates of the sheet start at 2, or at 34 for a shape that holds heat.
-- The red part of the tint of such a sprite is the number of the kind.
-- One pixel at each side of a shape stays out, because a scaled sprite also reads half a pixel over its border.
function A.sprites(list)
  for name,r in pairs(A.shapes) do for v=1,r.v do
    local x,y,w,h=r.x+(v-1)*r.w+1,r.y+1,r.w-2,r.h-2
    local u=A.heat[name] and 34 or 2
    list[#list+1]={'mark_'..name..'_'..v,u+x/A.W,y/A.H,u+(x+w)/A.W,(y+h)/A.H,w/2,h/2,w/4,(h+1-r.foot)/2}
  end end
end
-- Read the sheet and add the colours of the kinds: the body, the rim and the movement of the pattern.
function A.load(kinds)
  local data=love.image.newImageData('marks.png')
  for i,k in ipairs(kinds) do
    local m=k.move or {}
    local rows={k.color,k.hot,{(m[1] or 0)*255,(m[2] or 0)*255,(m[3] or 0)*255,m[4] or 0}}
    for j,c in ipairs(rows) do for y=0,3 do for x=0,3 do data:setPixel(PX+(i-1)*4+x,PY+(j-1)*4+y,c[1]/255,c[2]/255,c[3]/255,c[4] or 1) end end end
  end
  local image=love.graphics.newImage(data)
  image:setFilter('linear','linear')
  return image
end
-- The distance to the edge has the same lines as in marks.lua, because the picture must show exactly the ground that hurts.
-- The colour of a vertex holds the progress, the two measures of the form and the strength.
A.shader=([[
    extern Image signs;
    extern LOVE_HIGHP_OR_MEDIUMP number beat;
    vec4 heat(vec4 c) {
      vec4 p=Texel(signs,VaryingTexCoord.xy-vec2(34.0,0.0));
      number x=($x+2.0+floor(c.r*255.0+0.5)*4.0)/$w;
      vec3 body=Texel(signs,vec2(x,($y+2.0)/$h)).rgb, hot=Texel(signs,vec2(x,($y+6.0)/$h)).rgb;
      vec3 k=mix(body*(0.25+p.r*2.0),hot,smoothstep(0.42,0.82,p.r));
      return vec4(mix(k,vec3(1.0),smoothstep(0.86,1.0,p.r)),p.a*c.a);
    }
    vec4 mark(vec4 c) {
      LOVE_HIGHP_OR_MEDIUMP vec2 at=floor(VaryingTexCoord.xy/64.0);
      LOVE_HIGHP_OR_MEDIUMP vec2 p=VaryingTexCoord.xy-at*64.0-32.0;
      LOVE_HIGHP_OR_MEDIUMP number l=length(p), s=abs(p.y), r=c.g*15.9375, d, f;
      // The row holds the form, then 4 for a mark of a friend, then 8 for each step of a cut.
      number form=mod(at.y,4.0), kind=at.x-1.0, mine=step(3.5,mod(at.y,8.0)), cut=floor(at.y*0.125);
      if (form<0.5) { d=l-r; f=l/r; }
      else if (form<1.5) { LOVE_HIGHP_OR_MEDIUMP number q=c.b*15.9375; d=max(l-r,q-l); f=(l-q)/(r-q); }
      else if (form<2.5) { LOVE_HIGHP_OR_MEDIUMP number h=c.b*3.14159265; d=max(l-r,s*cos(h)-p.x*sin(h)); f=l/r; }
      else { d=max(s-c.b*7.96875,max(p.x-r,-p.x)); f=p.x/r; }
      if (d>0.09) return vec4(0.0);
      // The colours and the movement of the kind.
      number x=($x+2.0+kind*4.0)/$w;
      vec3 body=Texel(signs,vec2(x,($y+2.0)/$h)).rgb, hot=Texel(signs,vec2(x,($y+6.0)/$h)).rgb;
      vec4 move=Texel(signs,vec2(x,($y+10.0)/$h));
      LOVE_HIGHP_OR_MEDIUMP vec2 q=p;
      if (move.b>0.0) { LOVE_HIGHP_OR_MEDIUMP number w=beat*move.b*2.0-l*0.45; q=vec2(q.x*cos(w)-q.y*sin(w),q.x*sin(w)+q.y*cos(w)); }
      q.x-=beat*move.r*4.0;
      if (move.g>0.0) q+=floor(beat*move.g*30.0)*vec2(1.37,2.61);
      vec2 cell=vec2(mod(kind,4.0),floor(kind*0.25));
      vec4 t=Texel(signs,(cell+clamp(fract(q*0.25),0.004,0.996))*vec2($c/$w,$c/$h));
      number v=floor(c.r*255.0+0.5), rim=smoothstep(-0.13,-0.10,d), near=clamp(1.0+(d+0.1)*1.9,0.0,1.0), a;
      vec3 k;
      // The pattern has no room in a narrow line.
      if (form>2.5) t.r*=smoothstep(0.25,0.75,c.b*7.96875);
      // The trace of a charge lies behind the creature, and the mark is still full in front of it.
      if (form>2.5 && cut>0.5) v=f<v/200.0 ? 215.0 : 200.0;
      if (v<200.5) {
        // Before the blow. The filling grows from the centre or from the source, and it reaches the edge with the blow.
        number u=v/200.0, e=u-f+(t.a-0.5)*0.09*min(1.0,(1.0-u)*5.0);
        number full=step(0.0,e), front=max(0.0,1.0-abs(e)*r*3.2), last=smoothstep(0.7,1.0,u);
        number shine=last*(0.5+0.5*sin(beat*38.0));
        number lines=t.r*(0.32+0.62*full);
        k=mix(body*(0.7+0.55*t.g),hot,min(1.0,lines+0.75*t.b*full));
        a=max(mix(0.24+0.08*t.g,0.5+0.16*t.g,full),lines*0.92);
        k=mix(k,hot,front*0.85); a=max(a,front*0.92);
        k=mix(k,hot,shine*0.32*full); a=min(1.0,a+shine*0.14*full);
        // A band of strong colour lies inside the rim. A thin line of dashes runs around in it.
        near*=near;
        // In a narrow line the band would hide all of the ground.
        if (form>2.5) near*=0.35+0.65*smoothstep(-0.3,-0.12,d);
        k=mix(k,body,near*0.85); a=max(a,near*0.82);
        if (form>2.5) {
          // Arrows run along a line and show the direction of the blow.
          number g=fract((p.x+s)*0.75-beat*1.7);
          g=(1.0-mine)*smoothstep(0.0,0.05,g)*smoothstep(0.27,0.2,g)*smoothstep(-0.2,-0.24,d);
          k=mix(k,hot,g*0.9); a=max(a,g*0.92);
        }
        if (d>-0.36) {
          LOVE_HIGHP_OR_MEDIUMP number way=form>2.5 ? p.x : (form>1.5 && l-r<d-0.001 ? l : atan(p.y,p.x)*l);
          number dash=form>2.5 ? 0.0 : (1.0-mine)*smoothstep(0.055,0.03,abs(d+0.265))*step(0.45,fract(way*0.8-beat*0.7));
          k=mix(k,hot,dash*0.8); a=max(a,dash*0.85);
          k=mix(k,mix(hot,vec3(1.0),shine*0.7),rim); a=mix(a,1.0,rim);
          // A mark of the hero or of a friend is calm, and its rim has gaps.
          if (mine>0.5) a*=mix(0.5,0.9*step(0.4,fract(way*1.2)),rim);
        }
        // A dark line keeps the rim clear on snow and on sand.
        if (d>0.0) { k=body*0.1; a=0.78-0.78*mine; }
      } else {
        // After the blow the ground flashes. A wave runs to the edge, and then the trace of the blow fades in pieces.
        number q0=min(1.0,(v-201.0)/14.0), left=1.0-q0, fade=max(0.0,(v-215.0)/40.0), front=q0*1.2, tail=0.0, ahead=0.0;
        number lines=t.r, soft=t.g;
        if (cut>0.5) {
          // A wide swing goes from one side to the other. A blade leaves one cut, and claws leave three.
          f=atan(p.y,p.x)/(c.b*6.2831853)+0.5;
          ahead=step(front,f)*step(0.01,left);
          tail=(1.0-ahead)*max(0.0,1.0-(front-f)*1.5)*min(1.0,left*2.5);
          if (cut>1.5) {
            number q1=l/r+(t.a-0.5)*0.035, near1=cut<2.5 ? abs(q1-0.78) : (q1>0.5 ? abs(fract(q1*6.0)-0.5)/6.0 : 1.0);
            number thick=(cut<2.5 ? 0.05 : 0.036)*sin(clamp(f,0.0,1.0)*3.14159)*(0.9+left);
            t.r=1.0-smoothstep(thick*0.5,thick+0.004,near1); t.g*=0.25;
          }
        }
        number wave=max(0.0,1.0-abs(f-front)*3.0)*left*1.6, keep=smoothstep(fade-0.12,fade+0.02,t.a*0.86+0.12*t.r);
        k=mix(body*(0.22+0.3*t.g),mix(hot,body,min(1.0,0.3+fade*2.2+move.a)),t.r);
        k=mix(k,body*0.14,t.r*move.a);
        a=(0.22+0.24*t.g+0.62*t.r)*keep*min(1.0,-d*4.0+0.3);
        // The first moment is the brightest one, and the pattern stays clear in it.
        number burst=max(cut>0.5 ? tail*0.8 : left*left,min(1.0,wave));
        vec3 light=mix(mix(body*1.1,hot,0.2+0.5*t.g),vec3(1.0),min(1.0,max(t.r*left,max(rim*left,wave*0.75))));
        k=mix(k,light,min(1.0,burst*1.25));
        a=max(a,max(burst*(0.8+0.18*max(t.r,rim)),min(1.0,left*1.6)*0.95*max(t.r,rim)));
        if (cut>1.5) k=mix(k,vec3(1.0),t.r*min(1.0,left*1.7));
        // The swing has not come here yet.
        if (ahead>0.5) { k=mix(mix(body*(0.7+0.55*soft),hot,lines*0.94),hot,rim); a=max(0.55+0.16*soft,max(lines*0.9,rim)); }
        if (d>0.0) a=0.0;
      }
      return vec4(k,a*c.a);
    }]]):gsub('%$(%a)',{x=PX..'.0',y=PY..'.0',w=A.W..'.0',h=A.H..'.0',c=A.CELL..'.0'})
return A

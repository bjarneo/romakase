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
function A.load()
  local image=love.graphics.newImage('marks.png')
  image:setFilter('linear','linear')
  return image
end
-- Give a shader the kinds: the body and the rim, and with moves the movement of the pattern.
function A.send(shader,kinds,ground)
  local body,hot,moves={},{},{}
  for i,k in ipairs(kinds) do
    local m,b,h=k.move or {},k.color,k.hot
    body[i],hot[i],moves[i]={b[1]/255,b[2]/255,b[3]/255,1},{h[1]/255,h[2]/255,h[3]/255,1},{m[1] or 0,m[2] or 0,m[3] or 0,m[4] or 0}
  end
  shader:send('signs',A.load()) shader:send('bodies',unpack(body)) shader:send('hots',unpack(hot))
  if ground then shader:send('moves',unpack(moves)) end
end
local function fill(code,kinds,new) return (code:gsub('%$(%a)',{w=A.W..'.0',h=A.H..'.0',c=A.CELL..'.0',n=tostring(kinds)}):gsub('FLAT',new and 'flat' or '')) end
-- The part of the scene shader that draws the shapes of a blow. Their texture coordinates start at 2, and at 34 for a shape that holds heat.
-- kinds is the number of kinds, and new tells that the graphics chip knows GLSL 3.
function A.sheet(kinds,new)
  return fill([[
    FLAT varying mediump vec3 Body;  // The colours of the kind.
    FLAT varying mediump vec3 Hot;
    #ifdef VERTEX
    extern highp vec4 bodies[$n];
    extern highp vec4 hots[$n];
    vec4 position(mat4 m, vec4 v) {
      Body=vec3(0.0); Hot=vec3(0.0);
      if (VertexTexCoord.x>=34.0 && VertexTexCoord.x<64.0) {
        int k=int(floor(VertexColor.r*255.0+0.5)+0.5);
        Body=bodies[k].rgb; Hot=hots[k].rgb;
      }
      return m*v;
    }
    #endif
    #ifdef PIXEL
    extern Image signs;
    vec4 heat(vec4 c) {
      vec4 p=Texel(signs,VaryingTexCoord.xy-vec2(34.0,0.0));
      vec3 k=mix(Body*(0.25+p.r*2.0),Hot,smoothstep(0.42,0.82,p.r));
      return vec4(mix(k,vec3(1.0),smoothstep(0.86,1.0,p.r)),p.a*c.a);
    }
    #endif]],kinds,new)
end
-- The distance to the edge has the same lines as in marks.lua, because the picture must show exactly the ground that hurts.
-- The colour of a vertex holds the progress, the two measures of the form and the strength.
-- Everything that is equal for a whole mark comes from the vertices, because a mark can cover a quarter of the display.
-- markmap.lua draws all marks with this shader. The colours of the result already have their alpha.
function A.ground(kinds,new)
  return fill([[
    varying highp vec2 Way;       // The place in the mark, in tiles.
    FLAT varying highp vec4 Form; // The radius, the second measure, and the sine and the cosine of a cone. A ring holds 1 divided by its width there, and a line the part that a charge has run.
    FLAT varying highp vec4 Drift;// The way of the pattern, its turn, and 1 divided by the radius.
    FLAT varying highp vec4 Cell; // The place of the pattern on the sheet, the number of the form, and the number of a cut.
    FLAT varying highp vec4 Time; // Before the blow: the progress, the noise of its front, the shine and 1. After it: what is left of the flash, the fade, the wave and 0.
    FLAT varying mediump vec4 Body;  // The colour, and how dark the trace is.
    FLAT varying mediump vec4 Hot;   // The colour, and 1 for a mark of a friend.
    FLAT varying mediump vec2 Thin;  // The strength of the pattern in a narrow line, and what the trace keeps of the colour.
    #ifdef VERTEX
    extern highp vec4 bodies[$n];
    extern highp vec4 hots[$n];
    extern highp vec4 moves[$n];
    extern highp float beat;
    vec4 position(mat4 m, vec4 v) {
      highp vec2 uv=VertexTexCoord.xy;
      Way=vec2(0.0); Form=vec4(0.0); Drift=vec4(0.0); Cell=vec4(0.0); Time=vec4(0.0); Body=vec4(0.0); Hot=vec4(0.0); Thin=vec2(0.0);
      if (uv.x>=64.0) {
        highp vec2 at=floor(uv/64.0);
        highp vec4 c=VertexColor;
        highp float n=floor(c.r*255.0+0.5);
        int k=int(at.x-0.5);
        highp vec4 move=moves[k];
        Body=vec4(bodies[k].rgb,move.a); Hot=vec4(hots[k].rgb,0.0);
        // The row holds the form, then 4 for a mark of a friend, then 8 for each step of a cut.
        highp float form=mod(at.y,4.0), kind=at.x-1.0, r=c.g*15.9375, cut=floor(at.y*0.125);
        Way=uv-at*64.0-32.0;
        Hot.a=step(3.5,mod(at.y,8.0));
        Form=form<0.5 ? vec4(r,c.b,0.0,0.0) : form<1.5 ? vec4(r,c.b*15.9375,1.0/max(0.01,r-c.b*15.9375),0.0) : form<2.5 ? vec4(r,c.b,sin(c.b*3.14159265),cos(c.b*3.14159265)) : vec4(r,c.b*7.96875,-9.0,0.0);
        Drift=vec4(vec2(-beat*move.r,0.0)+floor(beat*move.g*30.0)*vec2(0.3425,0.6525),beat*move.b*2.0,1.0/r);
        Drift.xy=fract(Drift.xy);
        Cell=vec4(mod(kind,4.0)*$c/$w,floor(kind*0.25)*$c/$h,form,cut);
        Thin=vec2(form>2.5 ? smoothstep(0.25,0.75,c.b*7.96875) : 1.0,0.0);
        if (n<200.5) {
          highp float u=n/200.0;
          // The trace of a charge lies behind the creature, and the mark is still full in front of it.
          if (form>2.5 && cut>0.5) { Form.z=u; Thin.y=min(1.0,0.3+move.a); u=1.0; }
          Time=vec4(u,0.09*min(1.0,(1.0-u)*5.0),smoothstep(0.7,1.0,u)*(0.5+0.5*sin(beat*38.0)),1.0);
        } else {
          highp float gone=min(1.0,(n-201.0)/14.0), fade=max(0.0,(n-215.0)/40.0);
          Time=vec4(1.0-gone,fade,gone*1.2,0.0);
          Thin.y=min(1.0,0.3+fade*2.2+move.a);
        }
      }
      return m*v;
    }
    #endif
    #ifdef PIXEL
    extern Image signs;
    extern highp float beat;
    vec4 effect(vec4 c, Image page, vec2 uv, vec2 sc) {
      highp vec2 p=Way, q=Way*0.25;
      highp float l=length(p), s=abs(p.y), r=Form.x, d, f;
      float form=Cell.z, cut=Cell.w;
      bool line=form>2.5;
      if (form<0.5) { d=l-r; f=l*Drift.w; }
      else if (form<1.5) { d=max(l-r,Form.y-l); f=(l-Form.y)*Form.z; }
      else if (!line) { d=max(l-r,s*Form.w-p.x*Form.z); f=l*Drift.w; }
      else { d=max(s-Form.y,max(p.x-r,-p.x)); f=p.x*Drift.w; }
      if (d>0.09) return vec4(0.0);
      if (Drift.z>0.0) { highp float w=Drift.z-l*0.45, x=cos(w), y=sin(w); q=vec2(q.x*x-q.y*y,q.x*y+q.y*x); }
      vec4 t=Texel(signs,Cell.xy+clamp(fract(q+Drift.xy),0.004,0.996)*vec2($c/$w,$c/$h));
      // The pattern has no room in a narrow line.
      t.r*=Thin.x;
      float near=float(d), rim=clamp(near*33.3+4.33,0.0,1.0), a;
      // The parts of the body, of the hot colour and of white in the colour of the point.
      vec3 w;
      bool gone=line && f<Form.z;
      if (Time.w>0.5 && !gone) {
        // Before the blow. The filling grows from the centre or from the source, and it reaches the edge with the blow.
        highp float e=Time.x-f+(t.a-0.5)*Time.y;
        float full=step(0.0,float(e)), front=max(0.0,float(1.0-abs(e)*r*3.2)), shine=Time.z*full;
        float lines=t.r*(0.32+0.62*full), m=min(1.0,lines+0.75*t.b*full);
        a=max(mix(0.24+0.08*t.g,0.5+0.16*t.g,full),max(lines,front)*0.92);
        a=min(1.0,a+shine*0.14);
        m=1.0-(1.0-m)*(1.0-front*0.85)*(1.0-shine*0.32);
        // A band of strong colour lies inside the rim. A thin line of dashes runs around in it.
        float band=clamp(1.19+near*1.9,0.0,1.0);
        band*=band;
        // In a narrow line the band would hide all of the ground.
        if (line) band*=0.35+0.65*smoothstep(-0.3,-0.12,near);
        w=vec3(mix((0.7+0.55*t.g)*(1.0-m),1.0,band*0.85),m*(1.0-band*0.85),0.0);
        a=max(a,band*0.82);
        if (line) {
          // Arrows run along a line and show the direction of the blow.
          float g=float(fract((p.x+s)*0.75-beat*1.7));
          g=(1.0-Hot.a)*smoothstep(0.0,0.05,g)*smoothstep(0.27,0.2,g)*smoothstep(-0.2,-0.24,near);
          w=mix(w,vec3(0.0,1.0,0.0),g*0.9); a=max(a,g*0.92);
        }
        if (near>-0.36) {
          float dash=0.0;
          if (!line && (Hot.a>0.5 || near<-0.21)) {
            highp float way=form>1.5 && l-r<d-0.001 ? l : atan(p.y,p.x)*l;
            if (Hot.a<0.5) dash=smoothstep(0.055,0.03,abs(near+0.265))*step(0.45,float(fract(way*0.8-beat*0.7)));
            // A mark of the hero or of a friend is calm, and its rim has gaps.
            else a=mix(a,1.0,rim)*mix(0.5,0.9*step(0.4,float(fract(way*1.2))),rim);
          } else if (line && Hot.a>0.5) a=mix(a,1.0,rim)*mix(0.5,0.9*step(0.4,float(fract(p.x*1.2))),rim);
          w=mix(w,vec3(0.0,1.0,0.0),dash*0.8); a=max(a,dash*0.85);
          w=mix(w,vec3(0.0,1.0-Time.z*0.7,Time.z*0.7),rim); if (Hot.a<0.5) a=mix(a,1.0,rim);
        }
        // A dark line keeps the rim clear on snow and on sand.
        if (near>0.0) { w=vec3(0.1,0.0,0.0); a=0.78-0.78*Hot.a; }
      } else {
        // After the blow the ground flashes. A wave runs to the edge, and then the trace of the blow fades in pieces.
        if (near>0.0) return vec4(0.0);
        float left=gone ? 0.0 : Time.x, fade=gone ? 0.0 : Time.y, tail=0.0, ahead=0.0, lines=t.r, soft=t.g, way=float(f);
        if (cut>0.5 && !gone) {
          // A wide swing goes from one side to the other. A blade leaves one cut, and claws leave three.
          way=float(atan(p.y,p.x)/(Form.y*6.2831853)+0.5);
          ahead=step(Time.z,way)*step(0.01,left);
          tail=(1.0-ahead)*max(0.0,1.0-(Time.z-way)*1.5)*min(1.0,left*2.5);
          if (cut>1.5) {
            float q1=float(l*Drift.w)+(t.a-0.5)*0.035, near1=cut<2.5 ? abs(q1-0.78) : (q1>0.5 ? abs(fract(q1*6.0)-0.5)/6.0 : 1.0);
            float thick=(cut<2.5 ? 0.05 : 0.036)*sin(clamp(way,0.0,1.0)*3.14159)*(0.9+left);
            t.r=1.0-smoothstep(thick*0.5,thick+0.004,near1); t.g*=0.25;
          }
        }
        float wave=max(0.0,1.0-abs(way-Time.z)*3.0)*left*1.6, keep=smoothstep(fade-0.12,fade+0.02,t.a*0.86+0.12*t.r), high=max(t.r,rim), dark=t.r*Body.a;
        w=vec3((0.22+0.3*t.g)*(1.0-t.r)+Thin.y*t.r,(1.0-Thin.y)*t.r,0.0)*(1.0-dark);
        w.x+=0.14*dark;
        a=(0.22+0.24*t.g+0.62*t.r)*keep*min(1.0,0.3-near*4.0);
        if (left>0.0) {
          // The first moment is the brightest one, and the pattern stays clear in it.
          float burst=max(cut>0.5 ? tail*0.8 : left*left,min(1.0,wave)), white=min(1.0,max(high*left,wave*0.75)), g=0.2+0.5*t.g;
          w=mix(w,vec3(1.1*(1.0-g)*(1.0-white),g*(1.0-white),white),min(1.0,burst*1.25));
          a=max(a,max(burst*(0.8+0.18*high),min(1.0,left*1.6)*0.95*high));
          if (cut>1.5) w=mix(w,vec3(0.0,0.0,1.0),t.r*min(1.0,left*1.7));
          // The swing has not come here yet.
          if (ahead>0.5) { float m=1.0-(1.0-lines*0.94)*(1.0-rim); w=vec3((0.7+0.55*soft)*(1.0-m),m,0.0); a=max(0.55+0.16*soft,max(lines*0.9,rim)); }
        }
      }
      a*=c.a;
      return vec4(clamp(Body.rgb*w.x+Hot.rgb*w.y+w.z,0.0,1.0)*a,a);
    }
    #endif]],kinds,new)
end
return A

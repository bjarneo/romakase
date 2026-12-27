"""Draw the parts of Sumo Slimes. tools/atlas.py starts this and gives the folder for the SVG files."""
import sys
from pathlib import Path

INK = "#1d1420"
OUT = Path(sys.argv[1])


def svg(name, box, body, defs=""):
    (OUT / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}"><defs>{defs}</defs>{body}</svg>')


BODY = "M-66,-8 C-82,-44 -60,-104 0,-104 C60,-104 82,-44 66,-8 C60,8 36,11 0,11 C-36,11 -60,8 -66,-8 Z"
# name: light, base, shade, deep, belt, belt shade
SKINS = {
    "blue": ("#a8ecff", "#45b9ff", "#2585e0", "#1a5fb8", "#ff5a5f", "#c9323f"),
    "pink": ("#ffd0e4", "#ff7db0", "#e24a8a", "#b02f6c", "#5b4bd6", "#3d2fa3"),
    "green": ("#e2ffb0", "#8fdc4a", "#56ad2f", "#38841f", "#ffb52e", "#d98412"),
    "gold": ("#fff3b0", "#ffc53d", "#ee9420", "#c36c10", "#2fb8a0", "#1c8577"),
}
for name, (light, base, shade, deep, belt, belt2) in SKINS.items():
    defs = f'<clipPath id="c"><path d="{BODY}"/></clipPath>'
    body = f'''
<g id="body_{name}" data-pivot="0,0">
  <path d="{BODY}" fill="{base}" stroke="{INK}" stroke-width="12" stroke-linejoin="round"/>
  <g clip-path="url(#c)">
    <path d="{BODY}" fill="{base}"/>
    <path d="M30,-110 C54,-70 40,-14 -64,-2 L-70,30 L100,30 L100,-110 Z" fill="{shade}"/>
    <path d="M58,-90 C66,-40 48,0 -20,8 L0,30 L100,30 L100,-90 Z" fill="{deep}"/>
    <ellipse cx="-14" cy="6" rx="44" ry="10" fill="{light}" opacity=".5"/>
    <path d="M-52,-52 C-48,-78 -30,-92 -10,-94 C-28,-84 -40,-70 -43,-50 C-44,-44 -52,-44 -52,-52 Z" fill="#fff" opacity=".9"/>
    <circle cx="-46" cy="-36" r="5" fill="#fff" opacity=".9"/>
    <path d="M62,-60 C66,-44 64,-28 58,-16" fill="none" stroke="{light}" stroke-width="5" stroke-linecap="round" opacity=".8"/>
  </g>
</g>
<g id="belt_{name}" data-pivot="0,0">
  <g stroke="{INK}" stroke-width="6" stroke-linejoin="round">
    <path d="M-73,-30 C-40,-14 40,-14 73,-30 C74,-22 71,-12 66,-6 C40,10 -40,10 -66,-6 C-71,-12 -74,-22 -73,-30 Z" fill="{belt}"/>
    <path d="M-17,-19 L17,-19 L13,14 C6,18 -6,18 -13,14 Z" fill="{belt}"/>
  </g>
  <path d="M20,-14 C40,-16 58,-20 70,-25 C70,-16 66,-10 62,-7 C48,1 34,4 18,5 Z" fill="{belt2}"/>
  <path d="M3,-16 L14,-16 L11,12 L4,14 Z" fill="{belt2}"/>
  <path d="M-62,-22 C-50,-17 -38,-14 -24,-13" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none" opacity=".55"/>
</g>'''
    svg(f"skin_{name}", "-100 -130 200 170", body, defs)

svg("bits", "-100 -150 200 190", f'''
<g id="hair" data-pivot="0,-92">
  <g stroke="{INK}" stroke-width="6" stroke-linejoin="round">
    <path d="M-7,-112 C-22,-116 -26,-134 -8,-137 C4,-139 22,-137 27,-127 C30,-118 18,-110 7,-111 Z" fill="#4a3a5c"/>
    <path d="M-50,-80 C-46,-106 -24,-116 0,-116 C24,-116 46,-106 50,-80 C38,-90 24,-90 14,-84 C6,-92 -6,-92 -14,-84 C-24,-90 -38,-90 -50,-80 Z" fill="#33263f"/>
    <path d="M-12,-117 C-4,-121 4,-121 12,-117 L11,-109 C4,-112 -4,-112 -11,-109 Z" fill="#ff5a5f"/>
  </g>
  <path d="M-34,-98 C-28,-105 -20,-108 -14,-109 M-6,-131 C2,-133 10,-133 16,-130" fill="none" stroke="#9c86ba" stroke-width="4" stroke-linecap="round"/>
</g>
<g id="eye" data-pivot="0,0"><ellipse rx="15" ry="18" fill="#fff" stroke="{INK}" stroke-width="5"/></g>
<g id="pupil" data-pivot="0,0"><ellipse rx="7.5" ry="9.5" fill="{INK}"/><circle cx="-2.5" cy="-4" r="3" fill="#fff"/></g>
<g id="lid" data-pivot="0,0"><path d="M-14,2 C-6,-8 6,-8 14,2" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/></g>
<g id="dizzy" data-pivot="0,0"><path d="M-11,-11 L11,11 M11,-11 L-11,11" stroke="{INK}" stroke-width="8" stroke-linecap="round"/></g>
<g id="brow" data-pivot="0,0"><path d="M-15,-5 L14,5" stroke="{INK}" stroke-width="9" stroke-linecap="round"/></g>
<g id="mouth_smile" data-pivot="0,0"><path d="M-15,-4 C-8,12 8,12 15,-4 C6,0 -6,0 -15,-4 Z" fill="#8a1f3d" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/><path d="M-6,5 C-2,2 4,2 7,5 C3,8 -3,8 -6,5 Z" fill="#ff8fa3"/></g>
<g id="mouth_grit" data-pivot="0,0"><rect x="-17" y="-7" width="34" height="15" rx="6" fill="#fff" stroke="{INK}" stroke-width="5"/><path d="M-8,-6 V7 M0,-6 V7 M8,-6 V7" stroke="{INK}" stroke-width="3"/></g>
<g id="mouth_oh" data-pivot="0,0"><ellipse rx="10" ry="13" fill="#8a1f3d" stroke="{INK}" stroke-width="5"/><ellipse cy="6" rx="5" ry="4" fill="#ff8fa3"/></g>
<g id="cheek" data-pivot="0,0"><ellipse rx="11" ry="6" fill="#ff5a7d" opacity=".45"/></g>
''')

svg("things", "-100 -130 200 170", f'''
<g id="crown" data-pivot="0,0">
  <path d="M-34,0 L-40,-36 L-18,-20 L0,-48 L18,-20 L40,-36 L34,0 C16,7 -16,7 -34,0 Z" fill="#ffd23b" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>
  <path d="M6,-34 L18,-14 L36,-28 L31,-3 C24,1 14,2 4,3 Z" fill="#f09a1c"/>
  <circle cy="-10" r="7" fill="#ff4d6d" stroke="{INK}" stroke-width="4"/><circle cx="-22" cy="-9" r="4" fill="#5cd6ff"/><circle cx="22" cy="-9" r="4" fill="#5cd6ff"/>
</g>
<g id="chili" data-pivot="0,0">
  <path d="M-8,-30 C16,-34 34,-14 26,12 C20,30 0,38 -26,34 C-6,28 2,14 -2,0 C-6,-10 -16,-18 -8,-30 Z" fill="#ff4338" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>
  <path d="M10,-22 C24,-14 26,4 18,16 C14,24 4,30 -8,32 C6,24 12,10 10,-4 Z" fill="#c41f2b"/>
  <path d="M-10,-26 C-18,-34 -6,-44 4,-40 C10,-46 16,-46 20,-52 M4,-40 C14,-40 18,-34 14,-26 C4,-30 -4,-30 -10,-26 Z" fill="#58b83a" stroke="{INK}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>
  <path d="M0,-18 C8,-14 10,-6 9,2" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".8"/>
</g>
<g id="bun" data-pivot="0,0">
  <path d="M-38,12 C-44,-14 -20,-34 0,-36 C20,-34 44,-14 38,12 C34,28 -34,28 -38,12 Z" fill="#fff4e2" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>
  <path d="M16,-28 C34,-18 38,0 34,14 C28,24 0,24 -20,20 C10,18 26,2 16,-28 Z" fill="#e8c9a4"/>
  <path d="M-10,-26 C-6,-14 6,-14 10,-26 M-24,-14 C-16,-8 -10,-10 -6,-16 M24,-14 C16,-8 10,-10 6,-16" fill="none" stroke="#b98a62" stroke-width="4" stroke-linecap="round"/>
  <circle cy="-24" r="6" fill="#ff5a5f" stroke="{INK}" stroke-width="4"/>
</g>
<g id="spikes" data-pivot="0,0">
  <path d="M-36,8 L-28,-30 L-14,-6 L0,-38 L14,-6 L28,-30 L36,8 C20,18 -20,18 -36,8 Z" fill="#c9d4e6" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>
  <path d="M2,-28 L14,2 L27,-18 L30,6 C20,11 10,12 2,12 Z" fill="#8595b5"/>
</g>
<g id="splash" data-pivot="0,0">
  <path d="M-52,8 C-60,-10 -52,-34 -44,-44 C-40,-28 -34,-20 -26,-18 C-28,-44 -14,-66 -2,-78 C0,-54 8,-40 14,-22 C24,-26 34,-42 38,-54 C50,-36 58,-8 52,8 C30,18 -30,18 -52,8 Z" fill="#e8fbff" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>
  <path d="M10,-4 C22,-10 34,-22 38,-36 C46,-20 50,-6 46,5 C30,12 10,12 -8,12 Z" fill="#8fdcf5"/>
</g>
<g id="berg" data-pivot="0,0">
  <path d="M-84,12 L-70,-34 L-42,-50 L-28,-96 L8,-112 L30,-64 L62,-52 L86,12 C40,26 -40,26 -84,12 Z" fill="#f4fdff" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>
  <path d="M8,-108 L28,-62 L60,-48 L82,10 C50,18 20,20 0,20 L16,-30 L-4,-60 Z" fill="#a9dcf5"/>
  <path d="M30,-60 L60,-48 L82,10 C70,14 52,17 40,18 L46,-20 Z" fill="#6fb5e3"/>
  <path d="M-64,-26 L-42,-42" stroke="#fff" stroke-width="6" stroke-linecap="round"/>
</g>
<g id="penguin" data-pivot="0,0">
  <path d="M-30,0 C-40,-40 -30,-84 0,-86 C30,-84 40,-40 30,0 C20,8 -20,8 -30,0 Z" fill="#3b4a78" stroke="{INK}" stroke-width="7"/>
  <path d="M-20,0 C-28,-30 -20,-62 0,-58 C20,-62 28,-30 20,0 C12,5 -12,5 -20,0 Z" fill="#fff"/>
  <path d="M8,-56 C22,-50 24,-24 20,0 C14,4 6,4 2,4 C12,-14 14,-36 8,-56 Z" fill="#c8d6ea"/>
  <circle cx="-10" cy="-62" r="5" fill="{INK}"/><circle cx="10" cy="-62" r="5" fill="{INK}"/>
  <path d="M-9,-54 L9,-54 L0,-42 Z" fill="#ffb02e" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>
  <path d="M-26,4 C-22,-4 -8,-4 -4,4 Z M4,4 C8,-4 22,-4 26,4 Z" fill="#ffb02e" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>
</g>
<g id="flipper" data-pivot="0,-24"><path d="M-7,-24 C-14,-6 -10,14 0,22 C10,12 12,-8 7,-24 Z" fill="#2c3860" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/></g>
<g id="cloud" data-pivot="0,0"><path d="M-70,14 C-92,12 -90,-20 -64,-18 C-60,-46 -22,-52 -10,-32 C6,-50 42,-42 42,-18 C66,-28 88,-6 70,14 Z" fill="#fff"/><path d="M-70,14 C-40,8 20,16 62,-6 C76,-4 80,8 70,14 Z" fill="#cfe9f8"/></g>
<g id="star" data-pivot="0,0"><path d="M0,-26 L7,-8 L26,-7 L11,5 L16,24 L0,13 L-16,24 L-11,5 L-26,-7 L-7,-8 Z" fill="#ffe14a" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/></g>
''')

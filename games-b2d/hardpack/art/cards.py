"""The small pictures of the twelve mountains for the page where the player chooses one: data/cards.webp, four in a row. Build the game first, then run

    python art/cards.py            all mountains
    python art/cards.py 3 7        only these, the others stay
"""
import os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); data = os.path.join(here, "data"); game = os.path.join(here, "../../work/b2d/hardpack/game")
W, H = 384, 112
# The picture of the ride that shows the place best, and how far down the cut starts, from 0 to 1.
SHOTS = {0: (560, .1), 1: (560, .1), 2: (330, .05), 3: (1000, 0), 4: (760, .1), 5: (760, .2), 6: (760, .05), 7: (420, 0), 8: (420, .1), 9: (420, .1), 10: (1100, .05), 11: (5480, .15)}

def shot(n):
    frame, top = SHOTS[n]
    with tempfile.TemporaryDirectory() as t:
        out = os.path.join(t, "a.png")
        env = dict(os.environ, XDG_DATA_HOME=t, RK_SCENE=f"bot {n}", RK_BARE="1", SDL_VIDEO_DRIVER="offscreen", SDL_AUDIO_DRIVER="dummy", B2D_GL="45", B2D_SIZE="1536x864", B2D_SHOT=f"{frame}:{out}")
        subprocess.run([game], cwd=data, env=env, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=100)
        i = Image.open(out).convert("RGB"); high = i.width * H // W; y = int((i.height - high) * top)
        return i.crop((0, y, i.width, y + high)).resize((W, H), Image.LANCZOS)

path = os.path.join(data, "cards.webp"); which = [int(a) for a in sys.argv[1:]] or list(SHOTS)
sheet = Image.open(path).convert("RGB") if os.path.exists(path) else Image.new("RGB", (W * 4, H * 3))
with ThreadPoolExecutor(4) as pool:
    for n, i in zip(which, pool.map(shot, which)): sheet.paste(i, (n % 4 * W, n // 4 * H))
sheet.save(path, quality=88, method=6); print("cards.webp", os.path.getsize(path) // 1024, "KB")

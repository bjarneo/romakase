"""Bake the TIC-80 map banks from the original Romakase landscapes with Pillow."""
from pathlib import Path
from PIL import Image, ImageOps

root = Path(__file__).resolve().parents[1]
scenes = root / 'packages/romakase-theme/art/scenes'
inks = '111028 813b88 f44b68 ff925c ffdf80 9cde66 369777 186075 243c91 5368cf 43a2ed 65efed fff5db abc2de 64658e 322d53'
skies = [
    '101229 1c2043 292e60 454581 7061a0 9981b9',
    '0c1927 102e3b 16444e 20616a 358584 70aba0',
    '20132e 392049 653263 98496b d26a72 ffad82',
    '110f25 241639 3d2453 67335e 99486e c16c89',
]
worlds = {
    'omarchy-dash': 'neon-city dusk-lake ruins space',
    'duel-tanks': 'ruins meadow snow-cabin volcano',
    'neon-drift': 'space ocean neon-city volcano',
    'maki-stack': 'sushi-bar beach dusk-lake snow-cabin',
}
for game, names in worlds.items():
    for n, name in enumerate(names.split()):
        art = Image.open(scenes / (name + '.webp')).convert('RGB')
        dash = game == 'omarchy-dash'
        if dash:
            art = art.resize((240, 98)).crop((0, 0, 240, 136))
            colors = skies[n] + ' c0caf5 ffffff 9ece6a 73daca 7dcfff 7aa2f7 bb9af7 f7768e ff9e64 e0af68'
        else:
            art = ImageOps.fit(art, (240, 136))
            colors = inks
        palette = Image.new('P', (1, 1))
        palette.putpalette(bytes.fromhex(colors))
        if game == 'neon-drift':
            art = Image.blend(art, Image.new('RGB', art.size, '#110e32'), .56)
        data = art.quantize(palette=palette, dither=Image.Dither.NONE).tobytes()
        bank = bytes(a | b << 4 for a, b in zip(data[::2], data[1::2]))
        (root / 'games' / game / f'scene-{n}.bin').write_bytes(bank)

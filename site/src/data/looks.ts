// The colour schemes and the shaders that people share. All their files are in
// community/, so a pull request shows each line of them. The page at /games/ and
// the launcher show the same list: /games/index.json.

import type { ImageMetadata } from 'astro';
import { getImage } from 'astro:assets';
import { getCollection } from 'astro:content';
import { schemes as builtIn } from './schemes';

interface Look {
  id: string;
  name: string;
  desc: string;
  author: string;
}
/** The names of the colours are the ones of the files on the device. */
export interface CommunityScheme extends Look {
  bg: string;
  fg: string;
  bright_fg: string;
  dark_fg: string;
  muted: string;
  accent: string;
  selection: string;
}
export interface CommunityShader extends Look {
  /** Address of the preview, 960 by 544 pixels, WebP. */
  cover: string;
  /** The whole fragment shader. */
  code: string;
}

const previews = import.meta.glob<ImageMetadata>('../../../community/shaders/*/preview.png', { eager: true, import: 'default' });
const codes = import.meta.glob<string>('../../../community/shaders/*/shader.glsl', { eager: true, import: 'default', query: '?raw' });

function light(hex: string) {
  const [r, g, b] = [1, 3, 5].map((at) => {
    const c = parseInt(hex.slice(at, at + 2), 16) / 255;
    return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}
/** The contrast of two colours, from 1 to 21, as WCAG 2 defines it. */
function contrast(a: string, b: string) {
  const [dark, bright] = [light(a), light(b)].sort((x, y) => x - y);
  return (bright + 0.05) / (dark + 0.05);
}

// The files are in this repository, so each problem stops the build.
function checkId(folder: string, id: string, taken: string[]) {
  if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(id) || id.length > 40) {
    throw new Error(`${folder}/${id}: The name of the folder can have small letters, digits and single hyphens, 40 characters at most.`);
  }
  if (taken.includes(id)) throw new Error(`${folder}/${id}: RomakaseOS has this name already. Choose another name for the folder.`);
}
const byName = (a: Look, b: Look) => a.name.localeCompare(b.name);
const oneLine = (text: string) => text.replace(/\s+/g, ' ');

export async function communitySchemes(): Promise<CommunityScheme[]> {
  const entries = await getCollection('schemes');
  return entries
    .map(({ id, data: { name, desc, author, colours } }) => {
      checkId('community/schemes', id, builtIn.map((s) => s.id));
      for (const [text, behind, least] of [
        ['fg', 'bg', 4.5],
        ['bright_fg', 'bg', 4.5],
        ['bright_fg', 'selection', 4.5],
        ['fg', 'selection', 3],
        ['accent', 'bg', 3],
      ] as const) {
        const value = contrast(colours[text], colours[behind]);
        if (value < least) {
          throw new Error(`community/schemes/${id}: ${text} on ${behind} has a contrast of ${value.toFixed(1)}. It must be ${least} or more.`);
        }
      }
      return { id, name, desc: oneLine(desc), author, ...colours };
    })
    .sort(byName);
}

export async function communityShaders(): Promise<CommunityShader[]> {
  const entries = await getCollection('shaders');
  const shaders = entries.map(async ({ id, data: { name, desc, author } }) => {
    const folder = `community/shaders/${id}`;
    checkId('community/shaders', id, ['sharp', 'crt', 'lcd', 'none']);

    const code = codes[`../../../${folder}/shader.glsl`];
    if (!code) throw new Error(`${folder}: shader.glsl is missing.`);
    if (code.length > 16384) throw new Error(`${folder}: shader.glsl has ${code.length} characters. It can have 16384.`);
    if (code.includes('#version')) throw new Error(`${folder}: Delete the line with #version. The player adds the correct one.`);
    if (!code.includes('void main')) throw new Error(`${folder}: shader.glsl has no main function.`);

    const preview = previews[`../../../${folder}/preview.png`];
    if (!preview) throw new Error(`${folder}: preview.png is missing. To make it, run scripts/preview-shader.sh.`);
    if (preview.format !== 'png' || preview.width !== 960 || preview.height !== 544) {
      throw new Error(`${folder}: preview.png must be a PNG file of 960 by 544 pixels.`);
    }
    const image = await getImage({ src: preview, format: 'webp' });
    return { id, name, desc: oneLine(desc), author, cover: new URL(image.src, import.meta.env.SITE).href, code };
  });
  return (await Promise.all(shaders)).sort(byName);
}

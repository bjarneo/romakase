// The games that people share. The text and the cover come from community/, and
// the version comes from the latest release of each repository on GitHub. The
// page at /games/ and the launcher show the same list: /games/index.json.

import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { ImageMetadata } from 'astro';
import { getImage } from 'astro:assets';
import { getCollection } from 'astro:content';

export interface CommunityGame {
  id: string;
  name: string;
  desc: string;
  genre: string;
  players: string;
  author: string;
  repo: string;
  /** Address of the cover, 960 by 544 pixels, WebP. */
  cover: string;
  /** Tag of the release. */
  version: string;
  /** Day of the release, for example 2026-12-24. */
  date: string;
  /** Address of the .love file. */
  file: string;
  /** Bytes. */
  size: number;
  sha256: string;
}

interface Asset {
  name: string;
  size: number;
  digest: string | null;
  browser_download_url: string;
}
interface Release {
  tag_name: string;
  published_at: string;
  assets: Asset[];
}

/** The reason why a game is not in the list. The author can repair it. */
class Problem extends Error {}

const covers = import.meta.glob<ImageMetadata>('../../../community/*/cover.png', { eager: true, import: 'default' });

// CHECK_GAMES names the games of a pull request. A problem with one of them
// stops the build. Without it, a game with a problem only leaves the list, so
// a deleted repository does not stop the website.
const checked = new Set((process.env.CHECK_GAMES ?? '').split(/\s+/).filter(Boolean));

async function latestRelease(repo: string): Promise<Release> {
  const token = process.env.GITHUB_TOKEN;
  const response = await fetch(`https://api.github.com/repos/${new URL(repo).pathname.slice(1)}/releases/latest`, {
    headers: { Accept: 'application/vnd.github+json', ...(token && { Authorization: `Bearer ${token}` }) },
  });
  if (response.status === 404) throw new Problem(`${repo} has no public release. A draft or a pre-release does not count.`);
  if (!response.ok) throw new Error(`GitHub answered ${response.status} for ${repo}.`);
  return response.json();
}

/** Downloads the file of a new game and looks for main.lua, as LÖVE does. */
async function checkFile({ browser_download_url: url, name }: Asset, sha256: string) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`GitHub answered ${response.status} for ${url}.`);
  const bytes = new Uint8Array(await response.arrayBuffer());
  if (createHash('sha256').update(bytes).digest('hex') !== sha256) throw new Problem(`${name} does not match its SHA-256 on GitHub.`);

  const dir = mkdtempSync(join(tmpdir(), 'love-'));
  try {
    writeFileSync(join(dir, 'game.love'), bytes);
    const files = execFileSync('unzip', ['-Z1', join(dir, 'game.love')], { encoding: 'utf8', maxBuffer: 1 << 26 }).split('\n');
    if (!files.includes('main.lua')) throw new Problem(`${name} has no main.lua at the top of the archive.`);
  } catch (error) {
    if (error instanceof Problem) throw error;
    throw new Problem(`${name} is not a ZIP archive.`);
  } finally {
    rmSync(dir, { recursive: true });
  }
}

type Entry = Awaited<ReturnType<typeof getCollection<'community'>>>[number];

async function load({ id, data }: Entry): Promise<CommunityGame> {
  if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(id) || id.length > 40) {
    throw new Problem('The name of the folder can have small letters, digits and single hyphens, 40 characters at most.');
  }
  if (id === 'schemes' || id === 'shaders') throw new Problem('This folder is not for a game. Choose another name for the folder.');
  if (existsSync(`../games/${id}`)) throw new Problem('A built-in game has this name. Choose another name for the folder.');

  const cover = covers[`../../../community/${id}/cover.png`];
  if (!cover) throw new Problem('cover.png is missing.');
  if (cover.format !== 'png' || cover.width !== 960 || cover.height !== 544) {
    throw new Problem(`cover.png is a ${cover.format} file of ${cover.width} by ${cover.height} pixels. Use a PNG file of 960 by 544 pixels.`);
  }

  const release = await latestRelease(data.repo);
  const files = release.assets.filter((asset) => asset.name.toLowerCase().endsWith('.love'));
  if (files.length !== 1) throw new Problem(`The release ${release.tag_name} has ${files.length} .love files. It must have one.`);
  const [file] = files;
  const sha256 = /^sha256:([0-9a-f]{64})$/.exec(file.digest ?? '')?.[1];
  if (!sha256) throw new Problem(`GitHub has no SHA-256 for ${file.name}. Upload the file to the release again.`);
  if (checked.has(id)) await checkFile(file, sha256);

  const image = await getImage({ src: cover, format: 'webp' });
  return {
    id,
    name: data.name,
    desc: data.desc.replace(/\s+/g, ' '),
    genre: data.genre,
    players: data.players,
    author: data.developer ?? new URL(data.repo).pathname.split('/')[1],
    repo: data.repo,
    cover: new URL(image.src, import.meta.env.SITE).href,
    version: release.tag_name,
    date: release.published_at.slice(0, 10),
    file: file.browser_download_url,
    size: file.size,
    sha256,
  };
}

async function loadAll(): Promise<CommunityGame[]> {
  const entries = await getCollection('community');
  const absent = [...checked].filter((id) => !entries.some((entry) => entry.id === id));
  if (absent.length) throw new Error(`community/${absent[0]} has no meta.yml.`);

  const games = await Promise.all(
    entries.map(async (entry) => {
      try {
        return await load(entry);
      } catch (error) {
        if (!(error instanceof Problem)) throw error;
        const message = `community/${entry.id}: ${error.message}`;
        if (checked.has(entry.id)) throw new Error(message);
        console.warn(`${message} The list does not show this game.`);
        return [];
      }
    }),
  );
  // The newest release comes first.
  return games.flat().sort((a, b) => b.date.localeCompare(a.date) || a.name.localeCompare(b.name));
}

let games: Promise<CommunityGame[]> | undefined;
export const communityGames = () => (games ??= loadAll());

import { defineCollection } from 'astro:content';
import { glob } from 'astro/loaders';
import { z } from 'astro/zod';

// One folder for each game in community/. The name of the folder is the id of
// the game and the name of its file on the device. community/README.md has the
// rules for people. The meta.yml of a game in games/ has the same fields.
const community = defineCollection({
  loader: glob({ base: '../community', pattern: '*/meta.yml', generateId: ({ entry }) => entry.split('/')[0] }),
  schema: z.object({
    name: z.string().trim().min(1).max(30),
    // The launcher has room for this text on a screen of 640 by 480.
    desc: z.string().trim().min(1).max(180),
    genre: z.string().trim().min(1).max(20),
    players: z.coerce.string().regex(/^\d+(-\d+)?$/, 'Write one number or a range, for example "1" or "1-2".'),
    developer: z.string().trim().min(1).max(30).optional(),
    repo: z
      .string()
      .regex(/^https:\/\/github\.com\/[\w-]+\/[\w.-]+(?<!\.git)$/, 'Write the address as https://github.com/<owner>/<repository>.'),
  }),
});

export const collections = { community };

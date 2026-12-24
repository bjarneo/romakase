import type { APIRoute } from 'astro';
import { communityGames } from '../../data/community';
import { communitySchemes, communityShaders } from '../../data/looks';

// romakase-ui reads this file, see packages/romakase-ui/app/community.cpp. Old
// systems keep the address and the fields. Raise `format` for a change that an
// old launcher cannot read.
export const GET: APIRoute = async () =>
  Response.json({
    format: 1,
    games: await communityGames(),
    schemes: await communitySchemes(),
    shaders: await communityShaders(),
  });

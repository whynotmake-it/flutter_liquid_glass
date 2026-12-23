import type { APIRoute } from 'astro';
import { cardsOf } from '../../../components/api/cards.mjs';
import { symbolPaths } from '../../../components/api/paths.mjs';

export const getStaticPaths = symbolPaths;

export const GET: APIRoute = ({ props }) => new Response(JSON.stringify(cardsOf(props.symbol)));

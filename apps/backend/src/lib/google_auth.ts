import { createRemoteJWKSet, jwtVerify } from 'jose';
import { env } from '../env';

export interface GoogleTokenClaims {
  sub: string;
  email: string;
  emailVerified: boolean;
  name: string;
  picture?: string;
}

const GOOGLE_JWKS = createRemoteJWKSet(
  new URL('https://www.googleapis.com/oauth2/v3/certs'),
);

export type GoogleTokenVerifier = (idToken: string) => Promise<GoogleTokenClaims>;

export async function verifyGoogleIdToken(
  idToken: string,
  allowedClientIdsRaw: string = env.GOOGLE_CLIENT_IDS,
): Promise<GoogleTokenClaims> {
  const allowedAudiences = allowedClientIdsRaw
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);

  const { payload } = await jwtVerify(idToken, GOOGLE_JWKS, {
    issuer: ['https://accounts.google.com', 'accounts.google.com'],
    ...(allowedAudiences.length > 0 ? { audience: allowedAudiences } : {}),
  });

  const sub = payload.sub;
  const email = payload.email;
  const emailVerified = payload.email_verified === true;
  if (!sub || typeof email !== 'string' || !emailVerified) {
    throw new Error('Google ID token missing verified email claims');
  }

  return {
    sub,
    email: email.trim().toLowerCase(),
    emailVerified,
    name: typeof payload.name === 'string' && payload.name.trim()
      ? payload.name.trim()
      : email.split('@')[0],
    picture: typeof payload.picture === 'string' ? payload.picture : undefined,
  };
}

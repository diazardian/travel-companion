import { SignJWT, jwtVerify } from 'jose';
import { env } from '../env';

export interface AuthTokenPayload {
  sub: string;
  email: string;
}

function getSecretKey(secret: string = env.JWT_SECRET): Uint8Array {
  return new TextEncoder().encode(secret);
}

export async function signAuthToken(
  payload: AuthTokenPayload,
  secret: string = env.JWT_SECRET,
): Promise<string> {
  return new SignJWT({ email: payload.email })
    .setProtectedHeader({ alg: 'HS256' })
    .setSubject(payload.sub)
    .setIssuedAt()
    .setExpirationTime('30d')
    .sign(getSecretKey(secret));
}

export async function verifyAuthToken(
  token: string,
  secret: string = env.JWT_SECRET,
): Promise<AuthTokenPayload> {
  const { payload } = await jwtVerify(token, getSecretKey(secret));
  if (!payload.sub || typeof payload.email !== 'string') {
    throw new Error('Invalid token claims');
  }
  return { sub: payload.sub, email: payload.email };
}

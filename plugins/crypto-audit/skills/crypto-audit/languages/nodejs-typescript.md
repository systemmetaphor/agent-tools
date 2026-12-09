# Node.js and TypeScript: where to look for cryptography

Use this file only while auditing the JavaScript and TypeScript part of the codebase. The general rules and the rating scale are in `SKILL.md`.

Version-specific facts below are starting points. Confirm each one against the documentation for the Node.js and library versions this codebase actually uses.

## 1. Establish the platform first

- Node.js version: package.json (engines), .nvmrc, .node-version, Dockerfiles, CI configuration. Node bundles its own OpenSSL, so the Node version decides which TLS versions, cipher suites, key exchange groups and algorithms exist.
- Runtime: Node.js, Deno, Bun, edge runtimes (Cloudflare Workers, Vercel Edge), or the browser. Edge runtimes and browsers use WebCrypto only.
- Separate server code from browser code. Anything bundled for the browser is public: a key or secret shipped to the client is a finding regardless of the algorithm around it.
- Audit the source (src, lib, app, server), not the build output. Ignore node_modules, dist, build, .next and coverage folders.

## 2. Dependency manifests

Read package.json in every workspace, plus package-lock.json, yarn.lock or pnpm-lock.yaml for exact versions. Look for:

- Tokens and identity: jsonwebtoken, jose, passport and its strategies, express-jwt, next-auth, oidc-client, openid-client
- Password hashing: bcrypt, bcryptjs, argon2, scrypt-js, pbkdf2
- Pure JavaScript cryptography: crypto-js (no longer maintained), node-forge, sjcl (unmaintained), elliptic, node-rsa, jsrsasign, tweetnacl, libsodium-wrappers, @noble/*, @stablelib/*
- Small hash packages: md5, sha1, js-sha256, object-hash, uuid
- Sessions and cookies: express-session, cookie-session, cookie-parser, iron-session, csurf
- Key management: @aws-sdk/client-kms, @azure/keyvault-*, @google-cloud/kms, node-vault
- Post-quantum: @noble/post-quantum, mlkem, crystals-kyber, liboqs bindings

Flag unmaintained packages and any that reimplement cryptography in JavaScript where node:crypto would do.

## 3. APIs to search for

Module `crypto` or `node:crypto`:

- Encryption: `createCipheriv`, `createDecipheriv`, `createCipher`, `createDecipher`, `publicEncrypt`, `privateDecrypt`, `getAuthTag`, `setAuthTag`
- Hashing and MACs: `createHash`, `createHmac`, `hash(`
- Signatures and keys: `createSign`, `createVerify`, `sign(`, `verify(`, `generateKeyPair`, `generateKeyPairSync`, `generateKey`, `createECDH`, `createDiffieHellman`, `getDiffieHellman`, `diffieHellman`, `createPrivateKey`, `createPublicKey`, `createSecretKey`
- Key derivation: `pbkdf2`, `pbkdf2Sync`, `scrypt`, `scryptSync`, `hkdf`
- Randomness: `randomBytes`, `randomInt`, `randomUUID`, `getRandomValues`, and `Math.random`
- Comparison: `timingSafeEqual`

Algorithm names are strings, so search for the literals: 'md5', 'sha1', 'des', 'des-ede3', 'rc4', 'bf-', '-ecb', 'aes-128-cbc', 'aes-256-cbc', 'aes-256-gcm', 'RSA-SHA1', 'modp1', 'modp2', 'modp5', 'prime256v1', 'secp256k1'.

WebCrypto (`crypto.subtle`, `webcrypto.subtle`, `window.crypto`):

- `generateKey`, `importKey`, `deriveKey`, `deriveBits`, `encrypt`, `decrypt`, `sign`, `verify`, `digest`
- Algorithm objects: `name: 'AES-CBC'`, `'AES-GCM'`, `'RSA-OAEP'`, `'RSASSA-PKCS1-v1_5'`, `'ECDSA'`, `'ECDH'`, `namedCurve`, `modulusLength`, `hash`, `iterations`

TLS and transport:

- `tls.createServer`, `tls.connect`, `https.createServer`, `https.Agent`, `http2.createSecureServer`
- Options: `rejectUnauthorized`, `minVersion`, `maxVersion`, `secureProtocol`, `ciphers`, `ecdhCurve`, `honorCipherOrder`, `ca`, `checkServerIdentity`
- Environment and flags: `NODE_TLS_REJECT_UNAUTHORIZED`, `NODE_EXTRA_CA_CERTS`, `--tls-min-v1.0`, `--tls-min-v1.1`, `--tls-cipher-list`, `--openssl-legacy-provider`
- HTTP and database clients with their own TLS options: axios (`httpsAgent`), got, node-fetch, undici, pg (`ssl`), mysql2, mongoose and mongodb (`tls`, `tlsAllowInvalidCertificates`), ioredis (`tls`), kafkajs (`ssl`)

Tokens, passwords and sessions:

- `jwt.sign`, `jwt.verify`, `jwt.decode`, `algorithms`, `algorithm`, `SignJWT`, `jwtVerify`, `secretOrKey`
- `bcrypt.hash`, `genSalt`, salt rounds, `argon2.hash` and its options
- `session({ secret`, `cookieSession({ keys`, `cookie: { secure`, `httpOnly`, `sameSite`

## 4. Defaults that hide weak choices

- `createCipher` and `createDecipher` (without "iv") derive the key from a password with a weak MD5-based method and use no random IV. They are deprecated and removed in recent Node versions. Any use is a finding.
- `CryptoJS.AES.encrypt(data, "passphrase")` with a string passphrase derives the key with a weak MD5-based method, and uses CBC mode without authentication.
- `aes-256-cbc` through `createCipheriv` gives no integrity protection unless the code adds an HMAC. GCM requires the code to call `getAuthTag` and `setAuthTag`. Check that it does.
- `jwt.verify` in jsonwebtoken should be given an explicit `algorithms` list. Without it, the accepted algorithms depend on the key type and library version.
- `jwt.decode` does not check the signature at all. Using its result for an authorization decision is a finding.
- `https` and `tls` verify certificates by default and use the Node version's default minimum TLS version. The findings are explicit downgrades.
- bcrypt salt rounds and Argon2 parameters fall back to library defaults when omitted. Report the effective values.
- `generateKeyPair('rsa', ...)` requires `modulusLength`. Find the value, including when it comes from configuration.

## 5. Typical mistakes in Node.js and TypeScript code

- `rejectUnauthorized: false` on any client or agent, or `NODE_TLS_REJECT_UNAUTHORIZED=0` in code, .env files, Dockerfiles or scripts.
- `Math.random` (directly or through helpers such as `Math.random().toString(36)`) used for tokens, session identifiers, password reset codes, API keys or nonces.
- IVs or nonces that are constants, `Buffer.alloc(16)` (all zeros), or derived from the key.
- Keys built from a string literal or from a hash of a literal, for example `createHash('sha256').update('secret').digest()` used as an AES key.
- JWT secrets, session secrets and cookie keys as literals, as weak fallback values (`process.env.JWT_SECRET || 'secret'`), or committed in .env files.
- JWT verification that accepts 'none', mixes HS256 and RS256 for the same key, or skips expiry checks with `ignoreExpiration`.
- Passwords hashed with `createHash` (MD5, SHA-1 or a single SHA-256), or bcrypt with very few rounds.
- `===` or `==` used to compare MACs, signatures or tokens instead of `timingSafeEqual`.
- `pbkdf2` with a low iteration count or with 'sha1'.
- Secrets in front-end bundles: variables prefixed `NEXT_PUBLIC_`, `VITE_`, `REACT_APP_` that hold keys, or client-side "encryption" with a key shipped in the same bundle.
- `--openssl-legacy-provider` in scripts, which re-enables retired algorithms.

## 6. Configuration locations

- .env files and their variants, config folders (config, convict, dotenv, nconf), `process.env` reads with fallback literals
- Framework configuration: next.config.js, nest modules (JwtModule.register, PassportModule), express app setup, fastify plugins (`@fastify/jwt`, `@fastify/secure-session`, `@fastify/cookie`), helmet and HSTS settings
- package.json scripts and Dockerfiles: Node flags and `NODE_OPTIONS`
- Serverless and deployment files: serverless.yml, vercel.json, wrangler.toml, Kubernetes manifests, nginx or other proxy configuration in the repository
- Database and broker connection strings: `sslmode=disable`, `ssl=false`, `tls=false`, `redis://` versus `rediss://`

## 7. Post-quantum readiness in Node.js

- TLS key exchange comes from the OpenSSL bundled with Node. Check `process.versions.openssl` for the Node version in use and whether that OpenSSL supports hybrid groups such as X25519MLKEM768. Check `ecdhCurve` and any group settings in TLS options.
- Recent Node versions expose ML-KEM and ML-DSA through node:crypto. Check the Node version and look for 'ml-kem', 'ml-dsa', `encapsulate` and `decapsulate`.
- Look for post-quantum packages (@noble/post-quantum and similar) and the names "ML-KEM", "MLKEM", "Kyber", "ML-DSA", "Dilithium", "SLH-DSA", "SPHINCS".
- In many deployments a proxy, load balancer or CDN terminates TLS, so the Node code does not decide key exchange. If you cannot see that layer, list it under "could not determine".
- Crypto-agility signals: algorithm names and key sizes read from configuration, one module that wraps all cryptographic calls, key identifiers (`kid`) and key rotation for tokens, use of jose with JWKS, use of a KMS.

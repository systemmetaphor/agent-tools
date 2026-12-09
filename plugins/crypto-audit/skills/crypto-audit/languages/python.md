# Python: where to look for cryptography

Use this file only while auditing the Python part of the codebase. The general rules and the rating scale are in `SKILL.md`.

Version-specific facts below are starting points. Confirm each one against the documentation for the Python and library versions this codebase actually uses.

## 1. Establish the platform first

- Python version: pyproject.toml (requires-python), .python-version, Dockerfiles, runtime.txt, CI configuration.
- The OpenSSL that Python is linked against decides which TLS versions, cipher suites and key exchange groups exist. It comes from the base image or OS. Record the base image and, if you can run code, `ssl.OPENSSL_VERSION`.
- Frameworks: Django, Flask, FastAPI, Starlette, aiohttp, Celery. Each puts secrets and cryptographic settings in a known place.

## 2. Dependency manifests

Read requirements*.txt, constraints files, pyproject.toml, poetry.lock, uv.lock, Pipfile, Pipfile.lock, setup.py, setup.cfg and conda environment files. Look for:

- cryptography, PyNaCl, pyOpenSSL, M2Crypto
- pycryptodome and pycryptodomex. Also pycrypto, which has been unmaintained for many years: its presence is a finding by itself.
- Password hashing: passlib, bcrypt, argon2-cffi, scrypt
- Tokens and signing: PyJWT, python-jose, authlib, jwcrypto, itsdangerous, oauthlib
- Transport: requests, httpx, urllib3, aiohttp, paramiko, asyncssh, pysftp
- Key management: boto3 (KMS, Secrets Manager), azure-keyvault-*, google-cloud-kms, hvac
- Post-quantum: liboqs-python (import name `oqs`), pqcrypto, kyber-py, dilithium-py

## 3. APIs to search for

Standard library:

- `hashlib`: `md5`, `sha1`, `new(`, `pbkdf2_hmac`, `scrypt`, `blake2b`
- `hmac`: `hmac.new`, `compare_digest`
- `secrets` versus `random` (`random.random`, `randint`, `choice`, `choices`, `getrandbits`, `SystemRandom`), `os.urandom`, `uuid`
- `ssl`: `SSLContext`, `create_default_context`, `_create_unverified_context`, `PROTOCOL_`, `CERT_NONE`, `check_hostname`, `verify_mode`, `minimum_version`, `set_ciphers`, `OP_NO_`
- `crypt`, `base64` used as if it were encryption

Package `cryptography`:

- `Fernet`, `MultiFernet`
- `hazmat.primitives.ciphers`: `Cipher`, `algorithms.`, `modes.` (ECB, CBC, CTR, GCM), `aead` (`AESGCM`, `ChaCha20Poly1305`)
- `hazmat.primitives.asymmetric`: `rsa.generate_private_key`, `ec.generate_private_key`, `ec.SECP`, `ed25519`, `x25519`, `dh`, `dsa`, `padding.PKCS1v15`, `padding.OAEP`, `padding.PSS`
- `hazmat.primitives.hashes`, `hmac`, `kdf` (`PBKDF2HMAC`, `Scrypt`, `HKDF`, `Argon2id`)
- `x509`, serialization with `NoEncryption` or `BestAvailableEncryption`

PyCryptodome and pycrypto (import name `Crypto` or `Cryptodome`):

- `Crypto.Cipher` (`AES.new`, `MODE_ECB`, `MODE_CBC`, `DES`, `DES3`, `ARC4`, `Blowfish`, `PKCS1_v1_5`, `PKCS1_OAEP`)
- `Crypto.Hash`, `Crypto.PublicKey.RSA.generate`, `Crypto.Signature`, `Crypto.Random`, `Crypto.Protocol.KDF`

Tokens, passwords and transport:

- `jwt.encode`, `jwt.decode`, `algorithms=`, `options=`, `verify_signature`, `verify=False`
- `passlib.hash`, `CryptContext`, `bcrypt.hashpw`, `gensalt`, `PasswordHasher`, `generate_password_hash`, `check_password_hash`
- `verify=False`, `urllib3.disable_warnings`, `InsecureRequestWarning`, `ssl=False`, `AutoAddPolicy`, `set_missing_host_key_policy`

## 4. Defaults that hide weak choices

- `Fernet` is AES-128 in CBC mode with HMAC-SHA256. It is sound, but report it as 128-bit, and check how the key is generated and stored.
- `ssl.create_default_context()` gives safe settings for the linked OpenSSL. `ssl.SSLContext(...)` built by hand, and `_create_unverified_context()`, do not verify certificates unless the code turns that on.
- `requests`, `httpx` and `urllib3` verify certificates by default. The finding is any place that turns it off, including through environment variables and session-wide settings.
- `hashlib.md5(..., usedforsecurity=False)` signals a non-security purpose. Confirm by reading the code, then list it without lowering the rating.
- `werkzeug.security.generate_password_hash` and Django's password hashers have defaults that changed across versions. Report the method and iteration count for the version in use.
- `rsa.generate_private_key` and `RSA.generate` take the key size as an argument. Find the value, including when it comes from a constant or setting.

## 5. Typical mistakes in Python code

- `random` used for tokens, passwords, reset codes, API keys, nonces or salts.
- Keys, salts or IVs as literals, or derived from a hash of a literal password. A common pattern is `hashlib.sha256(b"some password").digest()` used directly as an AES key.
- `AES.MODE_ECB`, or `modes.ECB()`, or CBC mode with a constant IV and no MAC.
- GCM or ChaCha20 with a fixed or reused nonce.
- `jwt.decode` with `verify_signature` set to False, with `algorithms` missing or containing "none", or with both symmetric and asymmetric algorithms accepted for the same key.
- Passwords stored with `hashlib` (MD5, SHA-1 or a single SHA-256), with or without a salt.
- `==` used to compare MACs, signatures or tokens instead of `hmac.compare_digest`.
- `verify=False` on outbound HTTPS, `check_hostname = False`, `CERT_NONE`.
- `paramiko.AutoAddPolicy` or `WarningPolicy`, which accept unknown SSH host keys.
- Private keys serialized with `NoEncryption()` and written to disk or committed.
- `pickle` or `yaml.load` on data protected only by a weak or missing signature.
- base64, XOR or a home-made cipher presented as encryption.

## 6. Configuration locations

- Django settings modules: `SECRET_KEY`, `PASSWORD_HASHERS` (the first entry is used for new passwords; MD5, SHA-1 and unsalted hashers are findings), `SECURE_SSL_REDIRECT`, `SECURE_HSTS_SECONDS`, `SESSION_COOKIE_SECURE`, `CSRF_COOKIE_SECURE`, `SIGNING_BACKEND`, database `OPTIONS` with `sslmode`
- Flask and FastAPI: `SECRET_KEY`, `JWT_SECRET_KEY`, `JWT_ALGORITHM`, session and cookie settings, settings classes built on pydantic
- .env files, config.py, settings.toml, YAML configuration, Celery broker and result backend URLs
- Server launch configuration: gunicorn and uvicorn `--ssl-*` and `--ciphers` options, nginx or other proxy files in the repository
- Database and broker URLs: `sslmode=disable`, `ssl=false`, `rediss://` versus `redis://`, `amqps://` versus `amqp://`

## 7. Post-quantum readiness in Python

- The standard library has no post-quantum algorithms. Look for `oqs` (liboqs-python), pqcrypto or similar packages, and for the names "ML-KEM", "MLKEM", "Kyber", "ML-DSA", "Dilithium", "SLH-DSA", "SPHINCS".
- Check whether the installed version of `cryptography` exposes post-quantum primitives and whether the code uses them.
- Hybrid key exchange in TLS depends on the OpenSSL linked into Python and on whichever proxy terminates TLS. Python code rarely chooses key exchange groups. If you cannot see the runtime image or the proxy, list this under "could not determine".
- Crypto-agility signals: algorithm names and key sizes read from settings, one module that wraps all cryptographic calls, passlib `CryptContext` with a migration path, key identifiers stored with ciphertext, use of a KMS.

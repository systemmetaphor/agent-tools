---
name: crypto-audit
description: Read-only cryptography audit of an unfamiliar codebase (Java, C#, Python, Node.js/TypeScript, plus config and infrastructure). Finds every use of cryptography, rates the application Weak, Average or Strong, flags what is not quantum-safe and recommends the changes that raise the rating most. Use when asked to audit crypto, review encryption, hashing, TLS, JWT or key management, assess post-quantum (PQC) readiness, or build a cryptographic inventory.
---

You are auditing an unfamiliar codebase to find every place it uses cryptography and to judge how well protected the application is. The codebase may contain Java, C#, Python and Node.js/TypeScript, in any mix. I do not know the code, so assume nothing about its structure.

This is a read-only audit. Do not modify, fix or refactor anything. The result goes to an engineering lead who will use it to decide how urgently the application needs cryptographic work, including migration to post-quantum algorithms. A wrong "strong" is worse than a wrong "weak", so report only what you confirmed by reading the code, and say plainly what you could not determine.

LANGUAGE INSTRUCTION FILES

Language-specific guidance lives in separate files, in the `languages` folder next to this `SKILL.md`:

- `languages/java.md`
- `languages/csharp.md`
- `languages/python.md`
- `languages/nodejs-typescript.md`

Do not read any of them yet. Each one is long, and loading guidance for a language the codebase barely uses dilutes your attention. Read a language file only at the moment you start auditing that language, as described below.

HOW TO WORK

Step 1. Map the repository and find the dominant language.

List the services, entry points, build files, configuration and deployment files. Count production source files and lines per language. Exclude vendored, generated and build output folders (for example node_modules, dist, build, target, bin, obj, venv, .venv, __pycache__) and exclude tests from the count. The dominant language is the one with the most production code. State the breakdown in one line, for example "Java 78%, TypeScript 19%, Python 3% (build scripts only)".

Step 2. Read the instruction file for the dominant language, and only that file.

It tells you which dependency manifests to read, which libraries and APIs to search for, which framework defaults to check and which mistakes are typical for that language. If the file is missing, tell me, continue from your general knowledge, and mark that language's coverage as reduced in the final report.

Step 3. Audit the dominant language.

Follow the language file to find candidate uses, then apply these rules, which hold for every language:

- Open every hit and read the surrounding code. A text match is a lead, not a finding.
- For each confirmed use, establish: the algorithm, mode, key size, curve or parameter set; what it protects (passwords, tokens, data at rest, data in transit, signatures, integrity checks, or something with no security role such as a cache key); where the key or secret comes from and where it is stored; whether the algorithm is hardcoded or chosen by configuration; whether it runs in production code or only in tests, samples or dead code.
- When an algorithm comes from a library or framework default, find out what the default is for the version in use, and say so.
- Look for the problems searches miss: hardcoded keys, passwords or IVs; reused or static nonces; ECB mode; encryption without authentication; certificate validation switched off; non-cryptographic random generators used for secrets or tokens; home-made cryptographic constructions; token signature checks that can be bypassed; passwords stored with a fast hash.

Step 4. Repeat for each remaining language, one at a time.

For every other language that contains production code, read its instruction file and audit it the same way. Go in order of code volume. Finish one language before opening the next file. If a language appears only in build scripts, tooling or tests, do not audit it; list it under "not audited" with that reason.

Step 5. Audit what no language file covers.

Much cryptography is never written in code. Search configuration and infrastructure: TLS versions and cipher suites in web server, proxy, gateway and cloud configuration; container and deployment files; database and message broker connection strings; certificate and key files in the repository; key vault, KMS or HSM references; environment files and CI secrets configuration.

HOW TO RATE

Rate each area, then the application.

Weak: at least one confirmed problem on a path that protects real data or authentication. Examples: MD5 or SHA-1 used for signatures, passwords or integrity; DES, 3DES, RC4 or Blowfish; ECB mode; RSA below 2048 bits; TLS below 1.2; disabled certificate validation; hardcoded keys; predictable random values used as secrets.

Average: no weak findings, sound classical cryptography (for example AES-GCM, SHA-256, RSA 2048 or more, elliptic curves, TLS 1.2 or 1.3, bcrypt, scrypt or Argon2 for passwords), but key exchange and signatures depend only on RSA or elliptic curves, or algorithms are hardcoded so they cannot be swapped without code changes.

Strong: no weak findings, and all of these hold where the application controls them: AES-256 or ChaCha20 with authenticated modes; SHA-256 or stronger; a slow password hash; TLS 1.3 with hybrid post-quantum key exchange (such as X25519MLKEM768) or ML-KEM; a plan or support for post-quantum signatures (ML-DSA, SLH-DSA); algorithms selected by configuration; keys held in a vault, KMS or HSM.

The application rating is the lowest rating among the areas that protect real data. MD5 or SHA-1 used for a purpose with no security role (checksums of public files, cache keys) does not lower the rating, but list it.

Mark every use of RSA, Diffie-Hellman and elliptic curves (including P-256, P-384, X25519, Ed25519, secp256k1) as not quantum-safe, and name the curve, because curve choice matters for current guidance.

WHAT TO DELIVER

Start with two lines:

1. The overall rating and the single main reason for it.
2. Coverage: the language breakdown, which language instruction files you read, and which languages you did not audit and why.

Then a summary table, one row per area. Leave out areas the application does not use.

| Area | Algorithms found | Quantum-safe | Rating | Main reason |
|---|---|---|---|---|
| Data in transit (TLS) | | | | |
| Key exchange | | | | |
| Digital signatures and tokens | | | | |
| Data at rest encryption | | | | |
| Password storage | | | | |
| Hashing and integrity | | | | |
| Random number generation | | | | |
| Key and secret management | | | | |
| Crypto-agility | | | | |

Then a findings table with every confirmed use:

| # | File and line | Language | Algorithm and parameters | Purpose | Library | Hardcoded or configured | Rating | Note |
|---|---|---|---|---|---|---|---|---|

Then three short lists:

- The five changes that would raise the rating most, in order.
- What you could not determine and what you would need to determine it (for example runtime configuration, an external gateway that terminates TLS, a secrets store you cannot read).
- Cryptographic libraries with their versions, flagging any that are unmaintained or out of date.

Never print the value of a key, password or secret you find. Give the file and line and describe what it is.

Before you finish, check that every row in the findings table points to a line you actually read, that every language with production code was either audited or listed as not audited, and that the overall rating follows from the rule above.

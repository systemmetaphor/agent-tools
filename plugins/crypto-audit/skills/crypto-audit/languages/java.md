# Java: where to look for cryptography

Use this file only while auditing the Java (and Kotlin or Scala on the JVM) part of the codebase. The general rules and the rating scale are in `SKILL.md`.

Version-specific facts below are starting points. Confirm each one against the documentation for the JDK and library versions this codebase actually uses.

## 1. Establish the platform first

- JDK version: look in pom.xml (maven.compiler.release, java.version), build.gradle (sourceCompatibility, toolchain), Dockerfiles, CI configuration and .sdkmanrc. Defaults and available algorithms depend on it.
- Security providers: check for a custom java.security file, `Security.addProvider(...)` or `Security.insertProviderAt(...)`. A different provider changes defaults.
- Frameworks: Spring Boot, Jakarta EE, Quarkus, Micronaut, Play. Each moves part of the cryptography into configuration.

## 2. Dependency manifests

Read pom.xml, build.gradle, build.gradle.kts, gradle/libs.versions.toml and any lockfiles. Look for:

- Bouncy Castle (org.bouncycastle: bcprov, bcpkix, bcpqc, bc-fips)
- Google Tink, Conscrypt, Amazon Corretto Crypto Provider
- Spring Security (spring-security-crypto), Apache Shiro, Jasypt, Keycloak adapters
- Token libraries: jjwt (io.jsonwebtoken), nimbus-jose-jwt, com.auth0:java-jwt
- Helpers that hide hashing: Apache Commons Codec (DigestUtils), Guava (Hashing)
- Cloud key management: AWS KMS and Encryption SDK, Azure Key Vault, Google Cloud KMS, HashiCorp Vault clients

## 3. APIs to search for

- Encryption: `Cipher.getInstance`, `KeyGenerator`, `SecretKeySpec`, `IvParameterSpec`, `GCMParameterSpec`, `SecretKeyFactory`, `PBEKeySpec`, `CipherInputStream`
- Hashing and MACs: `MessageDigest.getInstance`, `Mac.getInstance`, `DigestUtils`, `Hashing.md5`, `Hashing.sha1`
- Signatures and key pairs: `Signature.getInstance`, `KeyPairGenerator.getInstance`, `KeyFactory`, `KeyAgreement`, `ECGenParameterSpec`, `RSAKeyGenParameterSpec`
- Randomness: `SecureRandom`, `java.util.Random`, `Math.random`, `ThreadLocalRandom`, `UUID.randomUUID`
- TLS: `SSLContext.getInstance`, `SSLSocketFactory`, `TrustManager`, `X509TrustManager`, `HostnameVerifier`, `HttpsURLConnection`, `SSLParameters`, `setEnabledProtocols`, `setEnabledCipherSuites`
- Key storage: `KeyStore.getInstance`, .jks, .p12, .pfx and .pem files, keystore passwords in properties
- Spring Security: any `PasswordEncoder` implementation, `Encryptors`, `KeyGenerators`, `TextEncryptor`
- Tokens: `Jwts.builder`, `Jwts.parser`, `SignatureAlgorithm`, `JWSAlgorithm`, `Algorithm.HMAC256`, `Algorithm.none`

Algorithm names are strings in Java, so also search for the string literals themselves: "MD5", "SHA-1", "SHA1", "DES", "DESede", "RC4", "ARCFOUR", "Blowfish", "ECB", "PKCS1Padding", "NoPadding", "SHA1withRSA", "MD5withRSA", "SHA1PRNG", "TLSv1", "TLSv1.1", "SSLv3". Check constants and configuration properties that feed these calls.

## 4. Defaults that hide weak choices

- `Cipher.getInstance("AES")` with the standard provider means AES in ECB mode with PKCS5 padding. Treat a bare "AES" as ECB until you prove otherwise.
- `Cipher.getInstance("RSA")` means RSA with PKCS#1 v1.5 padding, not OAEP.
- `KeyPairGenerator` and `KeyGenerator` without an explicit size use a default that changed across JDK versions. Find the JDK version and state the resulting size.
- `SSLContext.getInstance("TLS")` enables whatever the JDK allows. The real limits are in `jdk.tls.disabledAlgorithms` in the java.security file and in system properties such as `jdk.tls.client.protocols` and `https.protocols`.
- Spring Security's `DelegatingPasswordEncoder` picks the algorithm from a prefix stored with each hash such as `{bcrypt}` or `{noop}`. Check which encoders are registered and which is the default for new passwords.

## 5. Typical mistakes in Java code

- An `X509TrustManager` with empty `checkServerTrusted`, or a `HostnameVerifier` that always returns true. Both switch off certificate validation.
- `IvParameterSpec` or `GCMParameterSpec` built from a constant, a zero-filled array or a value derived from the key.
- `new SecureRandom(seedBytes)` or `setSeed` with a fixed value before first use.
- `java.util.Random`, `Math.random` or `ThreadLocalRandom` used for tokens, passwords, session identifiers or keys.
- Keys or keystore passwords as string literals, or in application.properties and application.yml committed to the repository.
- `NoOpPasswordEncoder`, `MessageDigestPasswordEncoder`, `StandardPasswordEncoder`, `Md5PasswordEncoder` or a hand-written hash for passwords.
- PBKDF2 with a low iteration count or with HmacSHA1.
- AES in CBC mode with no MAC over the ciphertext.
- Token parsing that does not pin the expected algorithm, accepts unsigned tokens, or decodes without verifying.
- Comparing MACs or hashes with `Arrays.equals` or `String.equals` instead of `MessageDigest.isEqual`.
- Jasypt with its default password-based algorithms, which are weak in older versions.

## 6. Configuration locations

- Spring Boot: application.properties, application.yml and profile variants. Look at `server.ssl.*` (enabled-protocols, ciphers, key-store, key-store-password, key-store-type), `spring.security.*`, OAuth and JWT settings, datasource URLs with SSL parameters.
- Application servers: Tomcat server.xml connectors, WildFly or JBoss standalone.xml, Jetty SSL configuration.
- JVM arguments in Dockerfiles, scripts and deployment descriptors: `-Djavax.net.ssl.*`, `-Djdk.tls.*`, `-Dhttps.protocols`, `-Djava.security.properties`.
- Database and broker clients: JDBC URLs (`useSSL`, `sslmode`, `trustServerCertificate`, `encrypt`), Kafka `security.protocol` and `ssl.*`, Redis and MongoDB TLS flags.

## 7. Post-quantum readiness in Java

- Recent JDKs include ML-KEM and ML-DSA in the standard providers. Check whether the JDK in use is new enough and whether the code uses `KEM`, "ML-KEM" or "ML-DSA".
- Bouncy Castle offers post-quantum algorithms in bcprov and bcpqc. Look for `BouncyCastlePQCProvider`, "Kyber", "Dilithium", "MLKEM", "MLDSA", "SPHINCS", "SLH-DSA".
- Hybrid key exchange in TLS depends on the JDK version or the TLS provider (JSSE, Conscrypt, Bouncy Castle JSSE, Netty with native OpenSSL). Check the named groups setting (`jdk.tls.namedGroups`) and whether the app terminates TLS itself or behind a proxy.
- Crypto-agility signals: algorithm names read from configuration instead of literals, a single wrapper class for all cryptographic calls, use of Tink key templates or a KMS.

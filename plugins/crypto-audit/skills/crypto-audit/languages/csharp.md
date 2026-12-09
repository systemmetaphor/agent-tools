# C# and .NET: where to look for cryptography

Use this file only while auditing the C# (and VB.NET or F#) part of the codebase. The general rules and the rating scale are in `SKILL.md`.

Version-specific facts below are starting points. Confirm each one against the documentation for the .NET and library versions this codebase actually uses.

## 1. Establish the platform first

- Target framework: read `<TargetFramework>` in every .csproj, plus global.json and Dockerfiles. .NET Framework 4.x and modern .NET differ in defaults, available algorithms and how TLS is chosen.
- Operating system: .NET delegates most cryptography and all TLS to the OS (Windows CNG and SChannel, OpenSSL on Linux, Apple libraries on macOS). The same code is stronger or weaker depending on where it runs.
- Application type: ASP.NET Core, ASP.NET (System.Web), WCF, desktop, Azure Functions. Each has its own configuration surface.

## 2. Dependency manifests

Read every .csproj, Directory.Packages.props, Directory.Build.props, packages.config and packages.lock.json. Look for:

- BouncyCastle.Cryptography, Portable.BouncyCastle, BouncyCastle.NetCore
- System.IdentityModel.Tokens.Jwt, Microsoft.IdentityModel.*, Microsoft.AspNetCore.Authentication.*, IdentityServer, Duende, OpenIddict
- Microsoft.AspNetCore.DataProtection.*
- Password hashing: BCrypt.Net-Next, Konscious.Security.Cryptography (Argon2), Isopoh.Cryptography.Argon2, Scrypt.NET
- libsodium bindings: NSec.Cryptography, Sodium.Core
- Key management: Azure.Security.KeyVault.*, Azure.Identity, AWSSDK.KeyManagementService, VaultSharp

## 3. APIs to search for

Namespace `System.Security.Cryptography`:

- Symmetric: `Aes`, `AesManaged`, `AesCryptoServiceProvider`, `AesGcm`, `AesCcm`, `ChaCha20Poly1305`, `Rijndael`, `RijndaelManaged`, `TripleDES`, `DES`, `RC2`, `CryptoStream`, `CipherMode`, `PaddingMode`
- Hashing and MACs: `MD5`, `SHA1`, `SHA256`, `SHA384`, `SHA512`, `HMACMD5`, `HMACSHA1`, `HMACSHA256`, `HashAlgorithmName`, `IncrementalHash`
- Asymmetric: `RSA`, `RSACryptoServiceProvider`, `RSACng`, `DSA`, `ECDsa`, `ECDiffieHellman`, `ECCurve`, `RSAEncryptionPadding`, `RSASignaturePadding`
- Key derivation: `Rfc2898DeriveBytes`, `PasswordDeriveBytes`, `HKDF`
- Randomness: `RandomNumberGenerator`, `RNGCryptoServiceProvider`, `System.Random`, `Guid.NewGuid`
- Protection and certificates: `ProtectedData`, `ProtectedMemory`, `IDataProtector`, `X509Certificate2`, `X509Store`, `X509Chain`
- Comparison: `CryptographicOperations.FixedTimeEquals`

TLS and transport:

- `SslProtocols`, `SslStream`, `ServicePointManager.SecurityProtocol`, `SecurityProtocolType`
- `ServerCertificateValidationCallback`, `ServerCertificateCustomValidationCallback`, `DangerousAcceptAnyServerCertificateValidator`, `RemoteCertificateValidationCallback`
- Kestrel: `ConfigureHttpsDefaults`, `UseHttps`, `HttpsConnectionAdapterOptions`, `CipherSuitesPolicy`

Tokens and identity:

- `JwtSecurityTokenHandler`, `JsonWebTokenHandler`, `TokenValidationParameters`, `SigningCredentials`, `SymmetricSecurityKey`, `SecurityAlgorithms`
- `PasswordHasher<T>`, `IPasswordHasher`, `PasswordHasherOptions`

## 4. Defaults that hide weak choices

- `Aes.Create()` uses CBC mode with PKCS7 padding and gives no integrity protection. Unless the code adds a MAC or uses `AesGcm`, treat it as unauthenticated encryption.
- `new RSACryptoServiceProvider()` with no key size on .NET Framework produces a 1024-bit key. `RSA.Create()` on modern .NET produces 2048 bits. State which applies.
- `Rfc2898DeriveBytes` constructors that take no hash algorithm use SHA-1, and older ones default to 1,000 iterations.
- `PasswordDeriveBytes` implements an obsolete derivation and should be treated as weak.
- On .NET Framework, the TLS versions used depend on the framework version, registry settings and `ServicePointManager`. On modern .NET the OS decides unless the code sets `SslProtocols` explicitly. Explicit old values (`Ssl3`, `Tls`, `Tls11`) are findings. `SslProtocols.None` means "let the OS choose" and is the recommended value.
- ASP.NET Core Identity's `PasswordHasher` uses PBKDF2. The iteration count and hash depend on the compatibility mode and framework version. Report both.
- ASP.NET Core Data Protection defaults to AES-256-CBC with HMAC-SHA256. Check where the key ring is stored and whether it is encrypted at rest.

## 5. Typical mistakes in .NET code

- A certificate validation callback that returns true, or `DangerousAcceptAnyServerCertificateValidator`.
- `TokenValidationParameters` with `ValidateIssuerSigningKey`, `ValidateIssuer`, `ValidateAudience` or `ValidateLifetime` set to false, `RequireSignedTokens = false`, or a custom `SignatureValidator` that skips the check.
- Symmetric signing keys for tokens that are short string literals or come from appsettings.json in the repository.
- `aes.IV` set from a constant, a zero-filled array, or the same bytes as the key.
- `CipherMode.ECB` or `PaddingMode.None` or `PaddingMode.Zeros` on real data.
- `System.Random` or `Guid.NewGuid` used for tokens, password reset codes, API keys or session identifiers.
- `MD5`, `SHA1` or a single unsalted `SHA256` used for passwords.
- `RSAEncryptionPadding.Pkcs1` for encryption, `RSASignaturePadding.Pkcs1` with SHA-1.
- Comparing hashes or MACs with `==`, `SequenceEqual` or `string.Equals` instead of `FixedTimeEquals`.
- `<machineKey>` in web.config with literal validationKey and decryptionKey values, or with `validation="MD5"`, `validation="SHA1"`, `decryption="DES"` or `decryption="3DES"`.
- Connection strings with `Encrypt=False` or `TrustServerCertificate=True`.

## 6. Configuration locations

- appsettings.json and environment variants, user secrets references, launchSettings.json
- web.config and app.config: `<machineKey>`, `<httpRuntime>`, `<system.net>`, `<system.serviceModel>` bindings and security modes for WCF, `<connectionStrings>`
- Program.cs and Startup.cs: Kestrel HTTPS options, `AddAuthentication`, `AddJwtBearer`, `AddDataProtection`, `PersistKeysTo...`, `ProtectKeysWith...`, HSTS and HTTPS redirection
- IIS and reverse proxy configuration, Azure App Service or Front Door TLS settings in infrastructure files (Bicep, ARM, Terraform)

## 7. Post-quantum readiness in .NET

- Recent .NET versions add post-quantum classes to `System.Security.Cryptography` (look for `MLKem`, `MLDsa`, `SlhDsa`). They require OS support. Check the target framework and the deployment OS.
- Bouncy Castle for .NET includes post-quantum algorithms. Look for the `Org.BouncyCastle.Pqc` namespace and for "MLKem", "MLDsa", "Kyber", "Dilithium", "SlhDsa", "Sphincs".
- TLS key exchange is negotiated by the OS, not by .NET code. Whether hybrid post-quantum groups are used depends on the Windows build or the OpenSSL version on the host, and on any proxy in front. If you cannot see the host, list this under "could not determine".
- Crypto-agility signals: algorithms named in configuration, a single cryptographic service class behind an interface, use of Data Protection or Key Vault instead of direct primitives.

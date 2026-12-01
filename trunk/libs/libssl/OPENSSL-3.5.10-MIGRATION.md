# OpenSSL 3.5.10 LTS migration plan

Target: OpenSSL 3.5.10 LTS
Tarball: `openssl-3.5.10.tar.gz`
SHA256: `809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03`

The tarball and extracted source are kept in this directory.

## Validated configure

```sh
perl Configure linux-mips32 shared \
  --prefix=$(STAGEDIR) --openssldir=/etc/ssl \
  --cross-compile-prefix=$(CROSS_COMPILE) \
  no-capieng no-cms no-rfc3779 no-seed no-ec2m no-err no-threads \
  no-idea no-rc5 no-rmd160 no-static-engine no-md2 no-sse2 no-dso \
  no-ts no-mdc2 no-cast no-whirlpool no-sctp no-srp no-ssl2 no-ssl3 \
  no-async no-blake2 no-hw-padlock no-aria no-hw no-devcryptoeng \
  no-ssl3-method no-tests no-sm2 no-sm3 no-sm4 no-afalgeng no-comp \
  no-module
```

- `no-module` builds the default provider statically; `MODULES=` is empty.
- Deprecated but accepted: `no-hw`, `no-ssl2`, `no-hw-padlock`.
- The target adds `-mabi=32`. Pass `CFLAGS="$(CPUFLAGS) -O3 ..."` via the
  environment to keep the RM-AC2100 `-mips32r2 -mtune=1004kc` flags.
- `--prefix` and `--openssldir` must be the final project/stage paths;
  Configure embeds absolute paths.

## Required source changes

- `libssl/Makefile`: switch `SRC_NAME`, `SRC_URL`, `SRC_SHA256`, options,
  `install_sw`/`install_ssldirs`, and romfs copies for `libssl.so.3*`
  and `libcrypto.so.3*`.
- Remove or regenerate stale `stage/lib/libssl.so.1.1`,
  `libcrypto.so.1.1`, and `stage/lib/pkgconfig/openssl.pc`.
- Add provider activation to `openssl.cnf`:

```ini
openssl_conf = openssl_init
[openssl_init]
providers = provider_sect
[provider_sect]
default = default_sect
[default_sect]
activate = 1
```

- Rebuild all OpenSSL consumers: httpd, curl/libcurl, OpenSSH,
  wpa_supplicant, inadyn, and any enabled packages that link libssl.

## Verification

- `openssl version` reports 3.5.10.
- HTTPS server starts and serves the WebUI.
- `https-cert.sh` can create CA, server cert and DH params.
- `curl --cacert` still validates GitHub and Adblock updates work.
- SSH host keys/login and wpa_supplicant still work.
- Check `ldd` for any remaining `libssl.so.1.1`/`libcrypto.so.1.1`.
- Compare image size and boot time.

## Notes

- The default provider covers RSA, EC, SHA-256, AES-GCM and ChaCha20.
- The legacy provider is not built; avoid MD4/RC4/DES-only features.
- `openssl req -nodes` and `x509 -clrext` were verified with a host
  OpenSSL 3.0.13; 3.5.10 keeps those options.
- pppd does not link libcrypto, so its backports are unaffected.

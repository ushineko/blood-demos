# 06: Crypto and TLS

> [!WARNING]
> **None of this has been audited.** Upstream describes its crypto and TLS packages as "EARLY PRE-ALPHA and
> UNAUDITED" and says not to use them in production. Using them for real data is a risk to assess and accept
> knowingly. The demos run without asking.

| Backend | What it is | Risk |
|---|---|---|
| `crypto.awslc`, `tls.awslc` | Amazon's AWS-LC and the Argon2 reference code, called through C | The libraries are maintained separately. Blood's bindings and C code around them are new and unaudited |
| `crypto.Unaudited`, `tls.Unaudited` | Written in Blood | The implementation itself is new and unaudited. Upstream limits it to tests and experiments |

**For a production system**, the options are:

- have the code in use audited, including the bindings
- end TLS in front of the Blood program with software such as Caddy or nginx, and keep the program on a private
  address
- keep keys and password checks in a separate service that has been audited

On 2026-12-31 upstream published a critical advisory for `tls.awslc`: it accepted certificates with weak signatures and
short RSA keys. Version 0.0.29 fixed it, and this repository pins a later one.

## Run it

Run the commands from the repository root, after `source scripts/env.sh`.

```console
$ blood run crypto_tls.main
crypto.awslc
  HMAC:     pay 10 accepted, pay 99 refused
  Argon2id: right password accepted, wrong password refused
  Ed25519:  release 1.0 accepted, release 6.6 refused
  AES-GCM:  right label accepted, changed label refused
crypto.Unaudited
  HMAC:     pay 10 accepted, pay 99 refused
  Argon2id: right password accepted, wrong password refused
  Ed25519:  release 1.0 accepted, release 6.6 refused
  AES-GCM:  right label accepted, changed label refused
tls.awslc
  the right authority:  hello, ana
  another authority:    refused: Error.Cert { fault: CertError.UnknownIssuer, depth: 0 }
  another host name:    refused: Error.Cert { fault: CertError.NameMismatch, depth: 0 }
  a day later:          refused: Error.Cert { fault: CertError.Expired, depth: 1 }
tls.Unaudited
  the right authority:  hello, ana
  another authority:    refused: Error.Cert { fault: CertError.BadSignature, depth: 0 }
  another host name:    refused: Error.Cert { fault: CertError.NameMismatch, depth: 0 }
  a day later:          refused: Error.Cert { fault: CertError.Expired, depth: 0 }
```

The first build downloads a compiled copy of AWS-LC, about 3 MB, into `~/.cache/blood`. Its SHA-256 is pinned in the
package.

## What to look for

- **One interface, two backends.** [`crypto.blood`](crypto.blood) and [`loopback.blood`](loopback.blood) never name a
  backend. `main` chooses one with `provide`.
- **Keys that cannot be forgotten.** `crypto.aes_gcm.Key` is `linear`: a function that does not wipe it on every path
  does not compile. The same rule covers sockets and TLS sessions.
- **Comparing secrets.** `tag_matches` uses `std.crypto.ct_eq`, which takes the same time wherever the difference is.
- **Three reasons to refuse a certificate.** The client checks who issued it, which name it is for, and the date. Both
  backends refuse all three, although they can name the first one differently.

Every key and certificate is made when the program starts, and none is stored. The keys in
[`crypto_tests.blood`](crypto_tests.blood) come from public documents.

## What the tests prove

`blood test lessons/06-crypto-tls` compares both backends with published vectors: RFC 4231 for HMAC, RFC 8032 for
Ed25519, the Argon2 reference implementation, and the AES-GCM specification. The TLS tests use real sockets.

Correct results for known inputs do not show that the code is safe. They say nothing about timing leaks, memory errors
or rare inputs, which is what an audit looks at.

## Limits

- TLS 1.3 only. Older clients cannot connect.
- No client certificates, session resumption or revocation checks in `tls.Unaudited`.
- `crypto.Unaudited` has no RSA, P-256 or P-384 signatures.

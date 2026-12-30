# KiloBaud Internet changes

## v0.1.1 · Public Preview candidate

This preview brings the licence, attribution, hardware approval policy and installer documentation together. The dial-up service continues to use one line at 57,600 bit/s on OpenWrt One 25.12.7. Existing installations do not need a modem upgrade for these changes.

- KiloBaud Internet's own material now uses [GPL-3.0-only](COPYING). See [NOTICE.md](NOTICE.md) for the credit to chessd00d and the KiloBaud Internet contributors.
- [Branding](BRANDING.md) and [hardware freedom](HARDWARE-FREEDOM.md) explain official hardware approval. Independent software redistribution is governed by the applicable licences.
- The [Quick Start](QUICKSTART.md) and [builder](kit.py) use versioned filenames. The installer includes the notices and both policies. KiloBaud-Modem v0.1.0 (r7) retains its own source, licence and credits.
- The [validation guide](docs/VM.md) distinguishes the isolated v0.1.1 tests from the earlier physical serial tests. The installer targets fresh installations. Back up any existing system first.

### Installer integrity

Build with Python 3.12.16 and zlib 1.3.2 using the [pinned modem archive](README.md). The SHA-256 for this build is shown below. A Git source snapshot alone does not include the modem package.

```text
6cf141c1c09dc3874f588719860dcb1ba125d90b24895c66c3e2ed9ec438ecff  KiloBaud-Internet-v0.1.1-OpenWrt-One-25.12.7.zip
```

## v0.1.0 · Earlier Public Preview

The first preview provided Hayes dialling, PPP, optional Proxy ARP, startup and recovery. Copies of that preview retain their GPL-2.0-or-later terms. This repository starts at v0.1.1.

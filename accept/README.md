# Acceptance test

`accept.sh` runs **on the phone**. `scripts/verify.sh` copies it over USB and
runs it for you.

It is intentionally dependency-free POSIX shell so that it works on a minimal
image. See `docs/VERIFY.md` for the list of checks.

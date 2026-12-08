# Security Policy

## Scope

This repository holds defensive tooling and reconnaissance scripts. The scripts
are written to be safe by default, but several of them touch live systems:

- `hardening/ssh_hardening.sh` writes under `/etc/ssh` and reloads sshd.
- `recon/*` sends network traffic to hosts you name.

Only run any of these against systems you own or have written authorization to
test.

## Reporting a vulnerability

Open a private security advisory on this repository
(`Security` tab → `Report a vulnerability`) rather than a public issue. Please
include the script, the inputs, and the observed behaviour.

Expect an acknowledgement within a few days. There is no bug bounty.

## Supported versions

The `main` branch is the supported version. Fixes are not backported to tags.

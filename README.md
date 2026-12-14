# AouateOS-Updates

The update channel for [AouateOS](https://github.com/Aouate3-Dev/AouateOS). It holds
no code, only a small **signed pointer** naming the exact AouateOS commit that
machines on the `stable` channel may install:

```
channels/stable        version=, commit= (40 hex), serial= (always increasing)
channels/stable.sig    detached GPG signature of that file
```

A machine installs the pointed-to commit only if the signature verifies against the update key
built into AouateOS (`/etc/aouateos/update-key.gpg`), the commit it downloads is exactly the one
named, and the serial isn't lower than what it already installed (no rollback to an old release).

## On a machine

```
aouateos-autoupdate status
sudo aouateos-autoupdate channel stable     # signed releases only
sudo aouateos-autoupdate channel main       # every commit, unverified (test machines)
sudo aouateos-autoupdate channel off        # default
sudo aouateos-autoupdate now                # update immediately
```
With a channel chosen, a nightly timer (around 03:40) updates when the machine is online and
on mains power. A restore point is taken before every update.

## Publishing a release

One-time, on a computer only you use: create the signing key and give the public half to AouateOS.

```
gpg --quick-generate-key "AouateOS Updates <you@example.com>" ed25519 sign 0
gpg --export <fingerprint> > update-key.gpg     # commit this as
                                                # packaging/aouateos-base/etc/aouateos/update-key.gpg
                                                # in the AouateOS repository
```
Keep the private key and its passphrase to yourself; whoever holds it can push code to every
machine on `stable`.

Each release, from a clone of this repository:

```
./tools/release.sh 0.2.0 <full-commit-id>      # or "main" for the current tip
```

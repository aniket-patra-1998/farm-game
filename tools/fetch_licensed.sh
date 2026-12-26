#!/usr/bin/env bash
# The licensed models, looks and sounds, from the private repository into art/licensed (never in git: docs/ASSETS.md,
# "Licensed models"), for a build of the game: the phone builds (apk.yml) and the computers' (desktop.yml), before the
# import. Wants LICENSED_ART_KEY (a read-only deploy key) and LICENSED_ART_REPO; without them the originals stand in.
# Licensed looks (the LowPoly_Farm_02 pack's variants) may ship in the game but never be published as
# files, and this repository is public: they are fetched here, before the import, from a private one with
# its read-only deploy key. Without the secret (a fork, a pull request from outside) the build goes on and
# each variant is drawn as the decoration it is a variant of.
if [ -z "$LICENSED_ART_KEY" ]; then
  echo "::warning::No LICENSED_ART_KEY: licensed looks are left out of this build (their originals stand in)"
  exit 0
fi
mkdir -p ~/.ssh
# (pasted from Windows a key has CR line ends, which ssh can't read: "error in libcrypto")
printf '%s\n' "$LICENSED_ART_KEY" | tr -d '\r' > ~/.ssh/licensed_art
chmod 600 ~/.ssh/licensed_art
# What the secret looks like, never what it holds: its first line is a label, not the key.
first="$(head -n 1 ~/.ssh/licensed_art)"
case "$first" in
  "-----BEGIN "*"PRIVATE KEY-----") echo "LICENSED_ART_KEY: a private key ($(wc -l < ~/.ssh/licensed_art) lines)" ;;
  ssh-ed25519*|ssh-rsa*|ecdsa-*) echo "::warning::LICENSED_ART_KEY holds a PUBLIC key: the secret needs the private one (the file without .pub)" ;;
  *) echo "::warning::LICENSED_ART_KEY does not start with a -----BEGIN ... PRIVATE KEY----- line: paste the whole private key file" ;;
esac
if ! ssh-keygen -y -P "" -f ~/.ssh/licensed_art > /dev/null 2>&1; then
  echo "::warning::LICENSED_ART_KEY can't be read as a key without a passphrase (cut short, lines joined, or a passphrase set)"
fi
ssh-keyscan -t ed25519 github.com >> ~/.ssh/known_hosts 2>/dev/null
# (a key that does not open the repository, or a repository with no looks yet, warns the same way: the
# phone build goes on with the originals standing in; the Play Store bundle is refused further down)
if GIT_SSH_COMMAND="ssh -i ~/.ssh/licensed_art -o IdentitiesOnly=yes" \
    git clone --depth 1 "git@github.com:${LICENSED_ART_REPO}.git" licensed-art; then
  echo "The licensed repository holds:"
  find licensed-art -type f -not -path '*/.git/*' | sed 's|^licensed-art/|  |' | sort
  # (the looks and the lion's file, wherever in the repository they were put: flattened into art/licensed)
  mkdir -p art/licensed
  find licensed-art -type f -not -path '*/.git/*' \( -name '*.scn' -o -name '*.obj' -o -name '*.glb' -o -name '*.ogg' \) \
    -exec cp {} art/licensed/ \;
  if [ -z "$(ls -A art/licensed)" ]; then
    echo "::warning::${LICENSED_ART_REPO} has no .scn, .obj, .glb or .ogg files yet: their originals stand in"
  fi
else
  echo "::warning::LICENSED_ART_KEY did not fetch the licensed looks from ${LICENSED_ART_REPO} (check the key and the repository): their originals stand in"
fi
rm -f ~/.ssh/licensed_art
rm -rf licensed-art
ls -la art/licensed 2>/dev/null || true   # (none fetched: the build goes on with the originals)

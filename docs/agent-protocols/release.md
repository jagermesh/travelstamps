# Release (optional; delete the file if the project never ships)

**A release is made only when the user asks for it in that message.** Release is not development: never run the release scripts (build for distribution, sign, notarize, upload, bump the build number, write `dist/`, touch the website or store listing) as a side effect of a fix. Development checks are `./Scripts/check.sh` and `./Scripts/check.sh --build`. Publishing an update feed, notarization and store submission are separate explicit asks.

Fill the project parts once; keep the shape.

## Prerequisites (once per machine) (project)

- Signing identity and team; how to check it (`security find-identity -v -p codesigning`).
- Notarization profile name and where it is stored; a profile belongs to the account, not to an app, so existing ones can be reused.
- The release script refuses to run without an explicit `--yes`.

## Before building

- **User-visible notes.** What's New / release notes for this release at the top of the project's list (permanent unique ids; never rename or reuse one; skip purely internal changes).
- **Version.** Marketing version by hand for a user-visible release; the build number is raised by the release script only, never lowered.
- `./Scripts/check.sh --build` is green on the code that ships.

## Build

The one command that builds, signs, notarizes, staples and writes the artifact and the update feed (name it here). The checksum is taken after stapling: do not touch the artifact afterwards.

## Publish (project)

Where the artifact and the feed go (a website repo with mirrored source and built copies that must stay byte-identical, or a store). Copy both files together: the feed holds the build number and the checksum of the artifact. Publishing is an outward action: only when the user asks, and committing or deploying the website is a separate step.

## Check after publishing

- The feed URL returns the new build number; the artifact's SHA-256 equals the feed's `sha256`.
- Gatekeeper / stapler validation of the artifact.
- An older installed build finds, installs and relaunches into the update.

## What the updater checks (project)

Only for the build that updates itself (not the store build, not the self-test): download, checksum, same bundle id, build number newer than the running one, valid signature and team id, Gatekeeper acceptance. The updater is never a small fix.

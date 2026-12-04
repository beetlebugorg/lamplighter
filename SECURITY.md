# Security

## Report a problem

Report a security problem in private, with [a new security advisory](https://github.com/beetlebugorg/lamplighter/security/advisories/new). Do not use an issue for it. Give the commit or the release, the versions of ztcl and ztk, the platform, and the steps.

A problem of ztcl or ztk itself goes to the advisories of [ztcl](https://github.com/beetlebugorg/ztcl/security/advisories/new) or [ztk](https://github.com/beetlebugorg/ztk/security/advisories/new).

## What the game can reach

The game has two capabilities of ztcl, `file` and `channels`, for one file: the save `lamplighter.save` in the data folder of the app. It opens no socket and runs no process. The web build has no file system and keeps no save.

The core reads no clock, opens no file, and uses no random but its seeded generator.

## In scope

- A save file that makes the game read or write a file other than the save.
- A save file that runs as code.
- A crash or a hang on a hostile save file. The limits of ztcl must stop it.

## Out of scope

- A fault of ztcl or ztk. Report it to the repository of that project.

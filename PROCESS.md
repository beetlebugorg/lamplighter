# Development process

## The owner

The owner sets the goals and the order of the work, reviews each pull request, and merges it. The owner makes each decision that changes the design, the license, the public text, or a release. The open decisions are in the issue "Owner decisions".

## The work items

Each change has an issue with an estimate and a milestone. Milestone `v0.1.0` is the move of the game from ztk into this repository. Milestone `v0.2.0` is the full game. One branch and one pull request go with each issue, and the pull request names its issue.

## The gate

Before a merge:

1. `ztcl test` passes.
2. `ztk --headless --exit-after-frames 2 tests/tk/smoke.tcl` passes.
3. The CI workflow passes on the pull request.
4. The pull request says what ran and what did not run, for example "No phone ran here."

## Releases

A release has a tag `vX.Y.Z` and the notes of its section of CHANGELOG.md. The workflow `release.yml` makes the files of each platform and the release. The owner pushes the tag.

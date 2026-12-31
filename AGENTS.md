# Work on mimir

When you work in this repository, do the following:

1. Read [`README.md`](README.md).
2. Run `bash tests/check.sh`.
3. Report any checks that couldn't run.

This repository holds our settings for Mimir, not Mimir itself. Its namespace is `observe`. Its entry in `platform-apps` is `observe/mimir.yaml`. The `platform-config` repository, not this one, decides what Mimir can store and who can call it.

Release by pull request, to shared-nonprod first. Keep credentials out of Git, and leave the clusters and cloud accounts untouched.

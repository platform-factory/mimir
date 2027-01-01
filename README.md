# Mimir

[Mimir](https://grafana.com/oss/mimir/) stores the metrics of every environment, such as memory and CPU time, and answers questions about them. It runs in the platform's shared environments as an ordinary service: it has its own repository, image, releases, and permissions.

The following diagram shows how metrics move through Mimir:

```text
the log collector ──> Mimir ──> a bucket (30 days)
                        │
Grafana <───────────────┘
```

The following points explain how Mimir handles metrics:

- **Every request names an environment.** Mimir keeps each environment's metrics apart. If a request doesn't name an environment, Mimir answers with an HTTP `401 Unauthorized` status code.
- **Only three programs can reach it.** They are Grafana, this cluster's collector, and, in shared-prod, the receiver, which takes in the other environments' metrics. The platform's network rules refuse everything else.
- **The bucket holds the metrics.** The newest two hours or so are only on the disk, so if you lose the disk, you lose those metrics.

## Repository contents

The following table describes the files and folders in this repository:

| Path | Description |
| --- | --- |
| [`Dockerfile`](Dockerfile) | The official image, at one exact version, with our settings added. |
| [`config/`](config/) | Mimir's settings, the same for every environment. |
| [`k8s/`](k8s/) | What each environment runs, with one folder for each environment. |
| [`resources/`](resources/) | The disk and bucket that Mimir asks the platform for. The platform makes them only because its own [allowances](https://github.com/platform-factory/platform-config/tree/main/fleet#disks-and-buckets) say Mimir may have them. |
| [`tests/`](tests/) | The checks. `bash tests/check.sh` runs all of them. It needs Docker, Helm, and curl. |

Mimir's file in [`platform-apps`](https://github.com/platform-factory/platform-apps/blob/main/observe/mimir.yaml) registers it, like any other service.

## Release an image

A merge to `main` builds the image, scans it, tests it, and uploads it. The run's summary shows the image's tag, such as `a1b2c3d4e5f6-20260101T090000Z`, and its digest, which is `sha256:` and 64 characters. No environment runs the image until you release it.

To release an image, do the following:

1. To release to [shared-nonprod](k8s/sharednp/mimir/), open a pull request that puts the tag and the digest in the `tag:` and `digest:` lines of `k8s/sharednp/mimir/values.yaml`.
2. After shared-nonprod runs well, release to [shared-prod](k8s/sharedprd/mimir/): open a pull request that copies the `tag:` and `digest:` lines from the shared-nonprod file to `k8s/sharedprd/mimir/values.yaml`.

The cluster pulls the image by its digest, so a different image behind the same tag can't start. The tag tells people which release is running. Nothing checks that the two lines name the same image, so always change them together.

To roll back, open a pull request that puts the earlier tag and digest back.

Only one copy of Mimir can use its disk, so Mimir runs as one copy. It's unavailable for a short time during each release. The collector keeps trying for about five minutes, so nothing is lost if the new copy is ready by then.

The scan stops a release that has a serious finding. The [accepted findings for Mimir](https://github.com/platform-factory/platform-workflows/blob/main/scan-exceptions/mimir.json) are in `platform-workflows`, each with a reason. We accept them only for now. An entry for a finding that isn't fixed yet ends within 30 days, so a release after that needs another look at the list.

## Upgrade Mimir

To move to another version of Mimir, do the following:

1. Read the [Mimir release notes](https://github.com/grafana/mimir/releases).
2. Get the SHA-256 digest of the version:

   ```bash
   docker buildx imagetools inspect docker.io/grafana/mimir:VERSION
   ```

   Replace `VERSION` with the version that you want.

3. In the `Dockerfile`, change the version and its SHA-256 digest together.
4. In the [`workload.yaml`](workload.yaml) file, change the version.
5. Open a pull request.
6. After the merge, release the new image. For the steps, see the [Release an image](#release-an-image) section of this page.

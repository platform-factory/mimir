# Mimir

[Mimir](https://grafana.com/oss/mimir/) stores the metrics of every environment, such as memory and CPU time, and answers questions about them. It runs in the platform's shared environments as an ordinary service: its own repository, image, releases and permissions.

```text
the log collector ──> Mimir ──> a bucket (30 days)
                        │
Grafana <───────────────┘
```

- **Every request names an environment.** Mimir keeps each environment's metrics apart and answers `401` without a name.
- **Only three programs can reach it:** Grafana, this cluster's collector, and in shared-prod the receiver, which takes in the other environments' metrics. The platform's network rules refuse everything else.
- **The bucket holds the metrics.** The newest two hours or so are only on the disk, so losing the disk loses those.

## What is in this repository

| Path | What it is |
| --- | --- |
| [Dockerfile](Dockerfile) | The official image, at one exact version, with our settings added |
| [config/](config/) | Mimir's settings, the same for every environment |
| [k8s/](k8s/) | What each environment runs. One folder for each environment. |
| [resources/](resources/) | The disk and bucket it asks the platform for. The platform makes them only because its own [allowances](https://github.com/platform-factory/platform-config/tree/main/fleet#disks-and-buckets) say Mimir may have them. |
| [tests/](tests/) | `bash tests/check.sh` runs everything. It needs Docker, Helm and curl. |

Mimir's file in [platform-apps](https://github.com/platform-factory/platform-apps/blob/main/observe/mimir.yaml) registers it, like any other service.

## Release

A merge to `main` builds the image, scans it, tests it and uploads it. The run's summary shows its tag, such as `a1b2c3d4e5f6-20260101T090000Z`. Nothing runs it yet.

| Environment | How a release happens |
| --- | --- |
| [shared-nonprod](k8s/sharednp/mimir/) | Put the tag in `k8s/sharednp/mimir/values.yaml` by pull request. |
| [shared-prod](k8s/sharedprd/mimir/) | Once shared-nonprod runs well, copy its `tag:` line to `k8s/sharedprd/mimir/values.yaml` by pull request. |

To roll back, put the earlier tag back. Mimir runs as one copy, because its disk can only be used by one, so it is away for a short time during each release. The collector keeps trying for about five minutes, so nothing is lost if the new copy is ready by then.

The scan stops a release for a serious finding. The ones we accept for now are in [platform-workflows](https://github.com/platform-factory/platform-workflows/blob/main/scan-exceptions/mimir.json), each with a reason. An entry for something not fixed yet ends within 30 days, so a release after that needs the list to be looked at again.

## Upgrade Mimir

1. Read the [release notes](https://github.com/grafana/mimir/releases).
2. In the [Dockerfile](Dockerfile), change the version and its sha256 together: `docker buildx imagetools inspect docker.io/grafana/mimir:VERSION`. Change the version in [workload.yaml](workload.yaml) too.
3. Open a pull request. After the merge, release the new image as described above.

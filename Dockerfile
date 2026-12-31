# The official image, with our settings. To upgrade Mimir, change the version and its sha256 together.
FROM docker.io/grafana/mimir:3.2.8@sha256:4844fa59220be9f433bad70593460dd1051fbd2496397cc3ad8b1844fbff5d29
COPY config/ /config/
USER 10001
EXPOSE 8080
ENTRYPOINT ["/bin/mimir", "-config.file=/config/mimir.yaml", "-config.expand-env=true"]

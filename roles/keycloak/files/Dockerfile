# Bakes Keycloak's build-time options into the image, as Keycloak's container guide shows:
# https://www.keycloak.org/server/containers
# `start --optimized` then skips the build at each start, so the container can run with a read-only filesystem.
# KICS wants a HEALTHCHECK here. compose.yaml has it instead, like every other service's.
# kics-scan disable=b03a748a-542d-44f4-bb86-9199ab4fd2d5
FROM quay.io/keycloak/keycloak:26.8.2@sha256:b12c63c23040beff917078db3d32acfefae21383dc96362cd4b47dd7a9e3ec43 AS builder
ENV KC_DB=postgres
ENV KC_HEALTH_ENABLED=true
RUN /opt/keycloak/bin/kc.sh build

FROM quay.io/keycloak/keycloak:26.8.2@sha256:b12c63c23040beff917078db3d32acfefae21383dc96362cd4b47dd7a9e3ec43
COPY --from=builder /opt/keycloak/ /opt/keycloak/
# The image's keycloak user. Its group is root, gid 0, which lets it read the secret file. The base image sets the
# user too, but each stage should say which user it runs as.
USER 1000

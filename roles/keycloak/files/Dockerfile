# Bake the build-time options into the image, so `start --optimized` skips the build and the filesystem can be
# read-only. compose.yaml has the healthcheck KICS wants here.
# kics-scan disable=b03a748a-542d-44f4-bb86-9199ab4fd2d5
FROM quay.io/keycloak/keycloak:26.8.2@sha256:b12c63c23040beff917078db3d32acfefae21383dc96362cd4b47dd7a9e3ec43 AS builder
ENV KC_DB=postgres
ENV KC_HEALTH_ENABLED=true
RUN /opt/keycloak/bin/kc.sh build

FROM quay.io/keycloak/keycloak:26.8.2@sha256:b12c63c23040beff917078db3d32acfefae21383dc96362cd4b47dd7a9e3ec43
COPY --from=builder /opt/keycloak/ /opt/keycloak/
# The image's keycloak user. Its group is root, gid 0, which lets it read the secret file.
USER 1000

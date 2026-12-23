# Bake the build-time options into the image, so `start --optimized` skips the build and the filesystem can be
# read-only. compose.yaml has the healthcheck KICS wants here.
# kics-scan disable=b03a748a-542d-44f4-bb86-9199ab4fd2d5
FROM quay.io/keycloak/keycloak:26.8.4-2@sha256:d6fa62cdbf02f731d58ecc23d26dc90d3696a7bd839d6452189ad19b454bb165 AS builder
ENV KC_DB=postgres
ENV KC_HEALTH_ENABLED=true
RUN /opt/keycloak/bin/kc.sh build

FROM quay.io/keycloak/keycloak:26.8.4-2@sha256:d6fa62cdbf02f731d58ecc23d26dc90d3696a7bd839d6452189ad19b454bb165
COPY --from=builder /opt/keycloak/ /opt/keycloak/
# The image's keycloak user. Its group is root, gid 0, which lets it read the secret file.
USER 1000

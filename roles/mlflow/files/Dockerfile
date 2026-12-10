# MLflow's own image is python:3.11-slim plus `pip install mlflow`. It has no Postgres driver and runs as root:
# https://github.com/mlflow/mlflow/blob/v3.18.1/docker/Dockerfile
# KICS wants a HEALTHCHECK here. compose.yaml has it instead, like every other service's.
# kics-scan disable=b03a748a-542d-44f4-bb86-9199ab4fd2d5
FROM ghcr.io/mlflow/mlflow:v3.18.1@sha256:1e80413dc811c16a74a67d32092e144cd45b76bfb4fbabee23ea0d454b180607

# psycopg is the Postgres driver SQLAlchemy 2.1 uses for postgresql:// addresses. It's in MLflow's `db` extra:
# https://docs.sqlalchemy.org/en/21/dialects/postgresql.html#module-sqlalchemy.dialects.postgresql.psycopg
# MLflow keeps model files in /mlartifacts, which is a Docker volume. A new volume takes the owner of the folder it
# mounts over, so the mlflow user can write to it:
# https://docs.docker.com/engine/storage/volumes/#populate-a-volume-using-a-container
RUN pip install --no-cache-dir "psycopg[binary]==3.3.9" \
    && mkdir /mlartifacts \
    && chown 10001 /mlartifacts

# No user has this uid on the host, so the host user can't read files that belong to MLflow.
USER 10001

# MLflow's own image has no Postgres driver and runs as root. compose.yaml has the healthcheck KICS wants here.
# kics-scan disable=b03a748a-542d-44f4-bb86-9199ab4fd2d5
FROM ghcr.io/mlflow/mlflow:v3.18.2@sha256:fd627a926b12cc242fa12617b5709dfe3b272a842b85ede1d7117a3edd4ee5e7

# psycopg is the driver SQLAlchemy uses for postgresql:// addresses. /mlartifacts is a Docker volume, and a new
# volume takes the owner of the folder it mounts over, so the mlflow user can write to it.
RUN pip install --no-cache-dir "psycopg[binary]==3.3.9" \
    && mkdir /mlartifacts \
    && chown 10001 /mlartifacts

# No user has this uid on the host, so the host user can't read files that belong to MLflow.
USER 10001

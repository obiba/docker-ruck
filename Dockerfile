# syntax=docker/dockerfile:1
#
# Ruck R Server Dockerfile
#
# https://github.com/obiba/docker-ruck
#

ARG R_VERSION=4.6.2

# Ruck server, built from its sources (git branch, tag or commit)
FROM rust:1 AS build

ARG RUCK_REF=master

ADD https://github.com/obiba/ruck.git#${RUCK_REF} /src
RUN cargo build --release --locked --manifest-path /src/rust/app/Cargo.toml

FROM rocker/r-ver:${R_VERSION} AS server

LABEL OBiBa=<dev@obiba.org>

ARG RUCK_REF=master

ENV RUCK_REF=${RUCK_REF}
# Ruck reads its configuration from $ROCK_HOME/conf, as Rock does
ENV ROCK_HOME=/srv
# Posit Package Manager serves prebuilt R packages for Ubuntu 26.04 (resolute), matching the rocker/r-ver base
ENV ROCK_REPOS=https://p3m.dev/cran/__linux__/resolute/latest

WORKDIR /tmp

# Install Ruck Server: the executable and its default config files, overridden by conf/
COPY --from=build /src/rust/app/target/release/ruck /usr/share/ruck/bin/ruck
COPY --from=build /src/packaging/conf /usr/share/ruck/conf

COPY bin /opt/obiba/bin
COPY conf /usr/share/ruck/conf
COPY scripts/install.mssql.bash .

RUN set -x && \
  groupadd --system --gid 10041 ruck && \
  useradd --system --home /var/lib/ruck --no-create-home --uid 10041 --gid ruck ruck && \
  chmod +x -R /opt/obiba/bin && \
  chown -R ruck /opt/obiba && \
  mkdir -p /var/lib/ruck/R/library && \
  # Additional system dependencies
  apt-get update && \
  DEBIAN_FRONTEND=noninteractive apt-get upgrade -y && \
  DEBIAN_FRONTEND=noninteractive apt-get install -y gosu procps curl ca-certificates libsasl2-dev libssh-dev libjq-dev libgit2-dev libmariadb-dev libmariadb-dev-compat libpq-dev libsodium-dev libssh2-1-dev openssh-client cmake \
    libcurl4-openssl-dev libssl-dev libxml2-dev libcairo2-dev freeglut3-dev pandoc cargo libmagick++-dev libharfbuzz-dev libfribidi-dev libv8-dev && \
  # Install MS SQL ODBC Driver
  ./install.mssql.bash && \
  rm -rf /var/lib/apt/lists/* install.mssql.bash && \
  # Install required R packages (--error: fail the build if a package fails to install; --skipmissing: suggested packages no longer on CRAN, e.g. RPresto, are skipped)
  install2.r --error -r https://www.rforge.net/ Rserve unixtools && \
  install2.r --error --skipmissing -r $ROCK_REPOS -d TRUE opalr BiocManager devtools tidyverse knitr rmarkdown labelled haven sqldf tinytex moments && \
  install2.r --error --skipmissing -l /var/lib/ruck/R/library -r $ROCK_REPOS -d TRUE resourcer s3.resourcer odbc.resourcer dsBase dsTidyverse && \
  install2.r --error -r $ROCK_REPOS arrow && \
  # Binary packages do not check their system libraries at install time: load them
  Rscript -e ".libPaths(c('/var/lib/ruck/R/library', .libPaths())); for (p in c('opalr', 'devtools', 'tidyverse', 'rmarkdown', 'labelled', 'haven', 'sqldf', 'moments', 'resourcer', 's3.resourcer', 'odbc.resourcer', 'dsBase', 'dsTidyverse', 'arrow', 'unixtools')) library(p, character.only = TRUE)" && \
  chown -R ruck:ruck /var/lib/ruck && \
  chown -R ruck:ruck $ROCK_HOME

WORKDIR $ROCK_HOME
VOLUME $ROCK_HOME

EXPOSE 8085

# Define default command.
COPY ./docker-entrypoint.sh /
ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["app"]

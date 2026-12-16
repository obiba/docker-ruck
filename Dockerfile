# syntax=docker/dockerfile:1
#
# Ruck R Server Dockerfile
#
# https://github.com/obiba/docker-ruck
#

ARG R_VERSION=4.6.2

FROM rocker/r-ver:${R_VERSION} AS server

LABEL OBiBa=<dev@obiba.org>

# Ruck release (https://github.com/obiba/ruck/releases): its deb package for the image's architecture (amd64 or arm64)
ARG RUCK_VERSION=0.1.1
ARG TARGETARCH

ENV RUCK_VERSION=${RUCK_VERSION}
# Ruck reads its configuration from $ROCK_HOME/conf, as Rock does
ENV ROCK_HOME=/srv
# Posit Package Manager serves prebuilt R packages for Ubuntu 26.04 (resolute), matching the rocker/r-ver base
ENV ROCK_REPOS=https://p3m.dev/cran/__linux__/resolute/latest

WORKDIR /tmp

# Install Ruck Server: the executable and its default config files from the deb, overridden by conf/
ADD https://github.com/obiba/ruck/releases/download/${RUCK_VERSION}/ruck_${RUCK_VERSION}_${TARGETARCH}.deb ruck.deb
RUN dpkg-deb -x ruck.deb ruck && \
  mv ruck/usr/share/ruck-${RUCK_VERSION} /usr/share/ruck && \
  rm -rf ruck ruck.deb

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
  # fhir.resourcer is not on CRAN: from the OBiBa R-universe, its dependencies from CRAN
  install2.r --error -l /var/lib/ruck/R/library -r https://obiba.r-universe.dev -r $ROCK_REPOS fhir.resourcer && \
  install2.r --error -r $ROCK_REPOS arrow && \
  # Binary packages do not check their system libraries at install time: load them
  Rscript -e ".libPaths(c('/var/lib/ruck/R/library', .libPaths())); for (p in c('opalr', 'devtools', 'tidyverse', 'rmarkdown', 'labelled', 'haven', 'sqldf', 'moments', 'resourcer', 's3.resourcer', 'odbc.resourcer', 'fhir.resourcer', 'dsBase', 'dsTidyverse', 'arrow', 'unixtools')) library(p, character.only = TRUE)" && \
  chown -R ruck:ruck /var/lib/ruck && \
  chown -R ruck:ruck $ROCK_HOME

WORKDIR $ROCK_HOME
VOLUME $ROCK_HOME

EXPOSE 8085

# Define default command.
COPY ./docker-entrypoint.sh /
ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["app"]

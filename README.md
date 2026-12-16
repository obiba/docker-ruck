# docker-ruck

Docker image of [Ruck](https://github.com/obiba/ruck), the R server controller written in Rust: a REST API to manage and use an R server (Rserve).

The image is based on `rocker/r-ver`, with the R packages used by [Opal](https://www.obiba.org/pages/products/opal/) and [DataSHIELD](https://www.datashield.org/), and builds Ruck from its sources (`RUCK_REF`: a branch, tag or commit of obiba/ruck).

It is a separate service from `obiba/rock`, configured the same way: port 8085, the `/srv` volume and the `ROCK_*` environment variables below; it runs as the `ruck` user.

## Build and test

```sh
make build tag=test        # obiba/ruck:test, Ruck from master (ruck_ref=<tag> for a release)
make run tag=test port=8085
make test port=8085        # scripts/smoke-test.sh
make stop tag=test
```

## Environment variables

| Variable | Description | Default |
|---|---|---|
| `ROCK_ADMINISTRATOR_NAME`, `ROCK_ADMINISTRATOR_PASSWORD` | administrator (all operations) | none |
| `ROCK_MANAGER_NAME`, `ROCK_MANAGER_PASSWORD` | manager of the R server and sessions | none |
| `ROCK_USER_NAME`, `ROCK_USER_PASSWORD` | R sessions user | none |
| `ROCK_SECURITY_ENABLED` | authentication required | `true` |
| `ROCK_ID`, `ROCK_CLUSTER`, `ROCK_TAGS` | node id, cluster name and tags | `rserver`, `default`, none |
| `ROCK_SERVER` | public address, for self-registration | none |
| `ROCK_OPAL_SERVER`, `ROCK_OPAL_TOKEN` | Opal to register with | none |
| `ROCK_CONSUL_SERVER`, `ROCK_CONSUL_TOKEN` | Consul to register with | none |
| `ROCK_REPOS` | R package repositories (comma-separated) | Posit Package Manager |

The configuration is written to `/srv/conf` at the first start; edit it there afterwards.

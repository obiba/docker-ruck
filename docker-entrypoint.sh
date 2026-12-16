#!/bin/bash
set -e

echo "[Info] ROCK_HOME=$ROCK_HOME"

if [ "$1" = 'app' ]; then
    # Make sure conf folder is available
    if [ ! -d $ROCK_HOME/conf ]
    then
      mkdir -p $ROCK_HOME/conf
      cp -r /usr/share/ruck/conf/* $ROCK_HOME/conf
    fi

    # Started as root: own the volume for the ruck user and drop to it; otherwise run as the current user
    if [ "$(id -u)" = 0 ]
    then
      chown -R ruck "$ROCK_HOME"
      RUN_AS="gosu ruck"
    fi

    # First-run marker lives on the volume, next to the configuration it produced
    if [ ! -f $ROCK_HOME/conf/.first_run.done ]
    then
      echo "First run setup..."
      /opt/obiba/bin/first_run.sh
      touch $ROCK_HOME/conf/.first_run.done
    fi

    exec $RUN_AS /opt/obiba/bin/start.sh
fi

exec "$@"

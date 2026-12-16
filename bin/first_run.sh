#!/bin/bash

CONF=$ROCK_HOME/conf/application.yml

# Replace @name@ with value in application.yml. Value goes through ENVIRON and index(), so any
# character in it (/ , ; & \) is written literally.
set_placeholder () {
	P="@$1@" V="$2" awk '{
		s = $0; out = ""
		while ((i = index(s, ENVIRON["P"])) > 0) {
			out = out substr(s, 1, i - 1) ENVIRON["V"]
			s = substr(s, i + length(ENVIRON["P"]))
		}
		print out s
	}' "$CONF" > /tmp/application.yml && mv -f /tmp/application.yml "$CONF"
}

# YAML single-quoted scalar, so secrets with ": ", " #", quotes... stay one string. Empty stays empty (null).
yaml_quote () {
	[ -n "$1" ] && printf "'%s'" "${1//\'/\'\'}"
}

echo "[Info] Applying config..."

# Configure node properties
echo "[Info] Node properties"
[ -z "$ROCK_SERVER" ] && echo "[Warn]   No server public address: self-registration not activated"
set_placeholder rock_server "$ROCK_SERVER"
[ -z "$ROCK_ID" ] && echo "[Warn]   Setting default node id: rserver"
set_placeholder rock_id "${ROCK_ID:-rserver}"
[ -z "$ROCK_CLUSTER" ] && echo "[Info]   Setting default node cluster: default"
set_placeholder rock_cluster "${ROCK_CLUSTER:-default}"
[ -z "$ROCK_TAGS" ] && echo "[Info]   Setting empty node tags"
set_placeholder rock_tags "$ROCK_TAGS"

# Consul properties
echo "[Info] Consul properties"
[ -z "$ROCK_CONSUL_SERVER" ] && echo "[Info]   No Consul server: self-registration not activated"
set_placeholder rock_consul_server "$ROCK_CONSUL_SERVER"
[ -z "$ROCK_CONSUL_TOKEN" ] && echo "[Warn]   No Consul token: self-registration not safe"
set_placeholder rock_consul_token "$(yaml_quote "$ROCK_CONSUL_TOKEN")"

# Opal properties
echo "[Info] Opal properties"
[ -z "$ROCK_OPAL_SERVER" ] && echo "[Info]   No Opal server: self-registration not activated"
set_placeholder rock_opal_server "$ROCK_OPAL_SERVER"
[ -z "$ROCK_OPAL_TOKEN" ] && echo "[Warn]   No Opal token: self-registration not valid"
set_placeholder rock_opal_token "$(yaml_quote "$ROCK_OPAL_TOKEN")"

# R properties
echo "[Info] R properties"
[ -z "$ROCK_REPOS" ] && echo "[Info]   No R repositories, setting default"
set_placeholder rock_repos "${ROCK_REPOS:-https://cloud.r-project.org}"

# Configure Security
echo "[Info] Security properties"
[ -z "$ROCK_SECURITY_ENABLED" ] && echo "[Info]   Enabling security by default."
set_placeholder rock_security_enabled "${ROCK_SECURITY_ENABLED:-true}"

# Configure users: administrator, manager, user
echo "[Info] Security - Users properties"
for role in administrator manager user
do
	name_var=ROCK_${role^^}_NAME
	password_var=ROCK_${role^^}_PASSWORD
	if [ -n "${!name_var}" ]
	then
		[ -z "${!password_var}" ] && echo "[Info]   Setting default $role password: password"
		set_placeholder rock_${role}_name "${!name_var}"
		set_placeholder rock_${role}_password "$(yaml_quote "${!password_var:-password}")"
	else
		echo "[Info]   No $role configured!"
		set_placeholder rock_${role}_name ""
		set_placeholder rock_${role}_password ""
	fi
done

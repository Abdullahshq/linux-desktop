#!/bin/bash

PATH=/sbin:/bin:/usr/bin:/usr/sbin:/usr/local/sbin:/usr/local/bin
export PATH

shopt -s nullglob

# Find users logged in via xrdp.
num_rdp_users=$(ps -ef | grep Xorg | grep xrdp | wc -l)

if [ $num_rdp_users -gt 0 ]; then
    echo $(date +%s) > /run/last_logged_in_time
    exit 0
fi

if [ -f /etc/NO_AUTO_SHUTDOWN ]; then
    exit 0
fi

last_logged_in_time=0
if [ -f /run/last_logged_in_time ]; then
    last_logged_in_time=$(cat /run/last_logged_in_time)
else
    last_logged_in_time=$(stat -c %Z /proc/)
fi

MAX_SYS_IDLE_TIME=1800
if [ -f /etc/MAX_SYS_IDLE_TIME ]; then
    MAX_SYS_IDLE_TIME=$(cat /etc/MAX_SYS_IDLE_TIME| grep -v '#')
fi

current_time=$(date +%s)
shutdown_time=$((last_logged_in_time + MAX_SYS_IDLE_TIME))
if [ $current_time -gt $shutdown_time ]; then
    echo "Shutting down system for being passed idle time"

    if [ -d "/etc/apporto/shutdown-hooks.d" ]; then
        for hook in /etc/apporto/shutdown-hooks.d/*; do
            echo "Executing shutdown hook: $hook"
            $hook
        done
    fi
    shutdown now
fi

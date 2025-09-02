#!/bin/bash

trap '' SIGTERM

USERNAME=$(whoami)
PID_OF_SESSION_MANAGER=$(pgrep -u $USERNAME 'xfce4-session|lxsession|gnome-session' | head -1)
SESSION_MANAGER=$(PS_FORMAT="comm" ps --no-headers $PID_OF_SESSION_MANAGER)
export PID_OF_SESSION_MANAGER
export SESSION_MANAGER

if [ ! -z "$PID_OF_SESSION_MANAGER" ]; then
    # Can't set env vars in traditional way (eg. with source), something is preventing us from setting
    # certain env vars (apparmor?)
    # So, we must use the eval method
    env_vars=$(cat /proc/$PID_OF_SESSION_MANAGER/environ | xargs -0 --max-args=1 echo | grep -E 'DBUS_SESSION_BUS_ADDRESS|DISPLAY|XAUTH' | tr '\n' ' ' )
        
    # XXX: probably add alarm/kill and not background to avoid too many error windows if something goes south.?
    eval "$env_vars $@"
else
    echo "Usage: $0 <PID_OF_SESSION_MANAGER> <command> [arg1 ... argN]"
fi

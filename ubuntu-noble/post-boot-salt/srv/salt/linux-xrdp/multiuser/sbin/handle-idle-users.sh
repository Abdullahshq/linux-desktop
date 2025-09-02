#!/bin/bash

echo "Starting IDLE Session checking: `date`"
echo "=========================================================================="

declare -A userTracking

x_session_pids=$(pgrep 'xfce4-session|lxsession|gnome-session')
if [ ! -z "$x_session_pids" ];
then
    while read -r user_name pid command
    do
        if [ ${userTracking[$user_name]+_} ]; then
            echo "Already tracked idle session for user: $user_name"
            continue
        else
            echo ""
            echo "Checking $user_name idle session status:   (pid:$pid session:$command)"
            echo "----------------------------------------------"
            sudo -u $user_name xcmds-as-user.sh idle-session-logout.sh
            userTracking[$user_name]='DONE'
        fi
    done < <(PS_FORMAT="user:40,pid,comm" ps --no-headers  $x_session_pids )
fi

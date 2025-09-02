#!/bin/bash

echo "Starting IDLE Session checking: `date`"
echo "=========================================================================="

x_session_pids=$(pgrep 'xfce4-session|lxsession|gnome-session')
if [ ! -z "$x_session_pids" ];
then
    while read -r user_name pid command
    do
        echo ""
	echo "Checking $user_name idle session status:   (pid:$pid session:$command)"
        echo "----------------------------------------------"
        sudo -u $user_name xcmds-as-user.sh idle-session-logout.sh
    done < <(PS_FORMAT="user:40,pid,comm" ps --no-headers  $x_session_pids )
fi

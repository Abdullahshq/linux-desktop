#!/bin/bash

set -e

trap '' SIGTERM

if [ "$SESSION_MANAGER" == "xfce4-session" ]; then
    echo "Logging out of session now."
    xfce4-session-logout --logout
elif [ "$SESSION_MANAGER" == "lxsession" ]; then
    echo "Logging out of session now."
    echo "Warning lxde (lubuntu) doesn't have promptless logout... kill pid of session manager"
    kill $PID_OF_SESSION_MANAGER
elif [ "$SESSION_MANAGER" == "gnome-session-b" ]; then
    echo "Logging out of gnome-session now."
    gnome-session-quit --force --no-prompt --logout
fi


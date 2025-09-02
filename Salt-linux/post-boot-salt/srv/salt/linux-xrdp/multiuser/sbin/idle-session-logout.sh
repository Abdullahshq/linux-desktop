#!/bin/bash

set -e

trap '' SIGTERM

WARN_TITLE="Idle Session Warning"
WARN_MESSAGE="You session is about to be logged out for being idle for too long.  Click OK to extend your session."
WARN_IDLE_TIME=1500
MAX_IDLE_TIME=1800

cur_idle_time=$(xprintidle)
cur_idle_time=$(($cur_idle_time/1000))
echo "IDLE_TIME: $cur_idle_time secs"

if [[ $cur_idle_time -gt $MAX_IDLE_TIME ]]; then
    echo "max idle time, $MAX_IDLE_TIME secs, has been exceeded!"
    echo "Logging out of session now."
    logout-user.sh
elif [[ $cur_idle_time -gt $WARN_IDLE_TIME ]]; then
    echo "warn idle time, $WARN_IDLE_TIME secs, has been exceeded."
    echo "Sending Message to current user that their session is to expire:"
    zenity --warning --timeout 45 --width=400 --height=100 --title "$WARN_TITLE" --text "$WARN_MESSAGE" &
fi


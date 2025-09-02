#!/bin/bash

if [ $UID != 0 ]; then
    echo "This script requires root privileges"
    exit 1
fi

username=$1
if [ -z "$username" ]; then
    echo "Usage: $0 <username>"
    exit 1
fi

if [[ "$username" == "root" || "$username" == "administrator" ]]; then
    echo "Error: will not force logout reserved user."
    exit 2
fi

sudo -u $username xcmds-as-user.sh /usr/local/sbin/logout-user.sh

sleep 3
pkill -9 $username

echo DONE

#!/bin/bash

set -e

new_hostname=$1
if [ -z $new_hostname ]; then
    echo "Usage: $0 <hostname>"
    exit 1
fi

old_hostname=$(hostname)
if [ "$new_hostname" == "$old_hostname" ]; then
    echo
    echo "changed=no comment='system is already named $new_hostname'" 
else
    hostnamectl set-hostname $new_hostname
    echo
    echo "changed=yes comment='rename $old_hostname to $new_hostname'" 
fi

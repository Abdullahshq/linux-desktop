#!/bin/bash

systemctl stop sssd
rm -f /var/lib/sss/db/*

rm -f /etc/krb5.keytab /etc/krb5.conf /etc/sssd/sssd.conf
find /var/log -name '*.gz' | xargs rm -f
find /var/log -name '*.1' | xargs rm -f
for logfile in $(find /var/log -type f -name '*log'); do
    cat /dev/null > $logfile
done

cat /dev/null > /var/log/wtmp
cat /dev/null > /var/log/btmp

journalctl --rotate
journalctl -m --vacuum-time=1s

rm -f /var/log/journal/*/user-*.journal

rm -f /etc/AD_REALM_JOINED.saltstate /etc/NFS_SPN_CREATED.saltstate

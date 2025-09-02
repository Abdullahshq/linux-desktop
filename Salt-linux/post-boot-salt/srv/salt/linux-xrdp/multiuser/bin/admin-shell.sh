#!/bin/bash

base_x11=${DISPLAY%.*}
hostname=$(hostname)
hostname=${hostname%%.*}

xauth_cookie=$( xauth list "$hostname$base_x11" )

if [[ -z $base_x11 || -z $xauth_cookie ]]; then
    echo "*** Error: no X display or xauth cookie found."
    exit 1
fi

rm  -f /tmp/$USER-admin.sh
touch /tmp/$USER-admin.sh
chmod 700 /tmp/$USER-admin.sh

#check if file was setup safely:
if ! find /tmp/$USER-admin.sh -name $USER-admin.sh -user $USER >/dev/null; then
    echo "*** Error: something went wrong setting up $USER-admin.sh in /tmp"
    exit 2
fi

cat <<EOF >> /tmp/$USER-admin.sh
#!/bin/bash

DISPLAY=$DISPLAY
export DISPLAY

echo "add $xauth_cookie" | xauth 
EOF

exec sudo -i


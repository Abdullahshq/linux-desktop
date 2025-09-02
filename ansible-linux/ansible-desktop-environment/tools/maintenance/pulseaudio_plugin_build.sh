#!/bin/bash

# PulseAudio XRDP Plugin Build Script
# This script builds and installs PulseAudio modules for XRDP
# Migrated from Salt project - may be needed for audio support

set -x
set -e

sudo perl -i.orig -npe 's/# deb-src/deb-src/' /etc/apt/sources.list
sudo apt update
sudo apt-get install git libpulse-dev autoconf m4 intltool build-essential dpkg-dev -y
sudo apt build-dep pulseaudio -y

BUILD_DIR=/tmp/builds

rm -rf $BUILD_DIR
mkdir $BUILD_DIR
cd $BUILD_DIR

apt source pulseaudio

pulsever=$(pulseaudio --version | awk '{print $2}')
cd pulseaudio-$pulsever*
#./configure
meson build

export PULSE_DIR=`pwd`

cd $BUILD_DIR
git clone https://github.com/neutrinolabs/pulseaudio-module-xrdp.git
cd pulseaudio-module-xrdp
./bootstrap
./configure PULSE_DIR=$PULSE_DIR
make
cd src/.libs/
sudo install -t "/var/lib/xrdp-pulseaudio-installer" -D -m 644 *.so


sudo sed -i -zE 's|(\n[^\n]*){3}$|\n( /usr/local/bin/restart-pulseaudio.sh \&>/dev/null \& )\n&|' /etc/xrdp/startwm.sh

## Create this script

cat <<EOF | sudo tee /usr/local/bin/restart-pulseaudio.sh
#!/bin/bash

sleep 10
/usr/bin/pulseaudio -k
EOF

sudo chmod 755 /usr/local/bin/restart-pulseaudio.sh

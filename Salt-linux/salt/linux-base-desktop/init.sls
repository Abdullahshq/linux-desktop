{% from 'lib/distro_packages_map.jinja' import dist_pkgs with context %}

{% set lsb_distrib_id = salt['grains.get']('lsb_distrib_id') %}
{% set lsb_distrib_release = salt['grains.get']('lsb_distrib_release') %}
{% set local_admin_username = salt['pillar.get']('local_admin_username') %}

# setup_salt_repo:
#   cmd.run:
#     - name: |
#         curl -fsSL -o /etc/apt/keyrings/salt-archive-keyring-2023.gpg https://repo.saltproject.io/salt/py3/ubuntu/24.04/amd64/SALT-PROJECT-GPG-PUBKEY-2023.gpg && echo "deb [signed-by=/etc/apt/keyrings/salt-archive-keyring-2023.gpg arch=amd64] https://repo.saltproject.io/salt/py3/ubuntu/24.04/amd64/latest noble main" > /etc/apt/sources.list.d/salt.list && apt-get update

fix_broken_packages:
  cmd.run:
    - name: |
        apt-get update -y && \
        apt-get upgrade -y && \
        apt autoremove && \
        apt clean && \
        apt install -f

#------------------------------------------------------------
# Included states
#------------------------------------------------------------
include:
  - lib.base-system
  - lib.session-manager
  - lib.sys-updown-hooks
  - lib.aws

#------------------------------------------------------------
# Setup locale
#------------------------------------------------------------

us_locale:
  locale.present:
    - name: en_US.UTF-8

default_locale:
  locale.system:
    - name: en_US.UTF-8
    - require:
      - locale: us_locale

#------------------------------------------------------------
# Umask / file security
#------------------------------------------------------------

set_umask_value:
  file.replace:
    - name: /etc/login.defs
    - pattern: '^UMASK\s+\d+'
    - repl: "UMASK		022"

/etc/profile.d/umask.sh:
  file.managed:
    - user: root
    - group: root
    - contents: |
        #!/bin/bash

        umask 022

/home/{{ local_admin_username }}:
  file.directory:
    - user: {{ local_admin_username }}
    - group: {{ local_admin_username }}
    - dir_mode: 750

#------------------------------------------------------------
# XRDP specific
#------------------------------------------------------------

{% if lsb_distrib_id == 'Ubuntu' and lsb_distrib_release == '18.04' %}
xrdp-ppa-repo:
  pkgrepo.managed:
    - file: /etc/apt/sources.list.d/xrdp-ppa.list
    - humanname: Xrdp Next PPA
    - name: ppa:martinx/xrdp-next
    - dist: bionic
    - refresh_db: true
    - require_in:
      - pkg: xrdp_all_pkgs
    - require:
      - pkg: python3-apt


# Workaround for PPA w/ xrdp-next 9.9 and 18.04.2
/etc/apt/preferences.d/xorgxrdp:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        Package: xorgxrdp
        Pin: release o=LP-PPA-martinx-xrdp-next
        Pin-Priority: 700
    - require_in:
      - pkg: xrdp_all_pkgs
{% endif %}

xprintidle:
  pkg.installed

xrdp_all_pkgs:
  pkg.installed:
    - install_recommends: True
    - pkgs:
        - xrdp
        - xorgxrdp
        - hxtools
        {%- if dist_pkgs.hardware_enablement_packages %}
        {{ dist_pkgs.hardware_enablement_packages | yaml(False) | indent(8) }}
        {%- endif %}
    - require:
      - cmd: fix_broken_packages

xrdp.service:
  service.running:
    - enable: True
    - full_restart: True
    - require:
      - pkg: xrdp_all_pkgs

# ---------------
# pam mount
# --------------

nfs-common:
  pkg.installed

libpam-mount:
  pkg.installed

create_backup_pam-mount-conf:
  cmd.run:
    - name: mv /etc/security/pam_mount.conf.xml /etc/security/pam_mount.conf.xml.def
    - creates: /etc/security/pam_mount.conf.xml.def
    - require:
      - pkg: libpam-mount

#------------------------------------------------------------
# Setup AD integration
# ------------------------------------------------------------

ad_auth_support_pkgs:
  pkg.installed:
  - pkgs:
    - krb5-user
    - keyutils
    - samba
    - sssd
    - sssd-tools
    - adcli
    - chrony
  - require:
      - cmd: fix_broken_packages

create_backup_krb5-conf:
  cmd.run:
    - name: mv /etc/krb5.conf /etc/krb5.conf.def
    - creates: /etc/krb5.conf.def
    - require:
      - pkg: ad_auth_support_pkgs

create_backup_smb.conf:
  cmd.run:
    - name: mv /etc/samba/smb.conf /etc/samba/smb.conf.def
    - creates: /etc/samba/smb.conf.def
    - require:
      - pkg: ad_auth_support_pkgs

# need special handling of skeleton dirs for users
# cifs w/ krb5 auth requires the user login to see/create their files
# root is not allowed to see user's homedirs
# This means we can't setup skeleton dirs in the normal way...
#
# ASSUMPTIONS: user's homedir is already created, or the user
# has rights to create his own homedir on the volume.
/usr/local/sbin/run-user-skel-homedir-scripts.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - makedirs: True
    - contents: |
        #!/bin/bash

        if [ $UID -lt 65536 ]; then
            echo "$(date) -- $USER is not an AD connected account.  Skipping cifs homedir skeleton check."
            exit 0
        fi

        if [ ! -f $HOME/.config/apporto/LINUX_XRDP_DESKTOP_INITIALIZED ]; then
            echo "$(date) -- Starting copying skeleton dirs to $HOME"
            rsync -a --no-p /etc/skel/ $HOME/
            for skel_dir in /usr/local/etc/skel.d/*; do
                echo $skel_dir
                rsync -a --no-p $skel_dir/ $HOME/
            done

            for file in $(find $HOME -type f | xargs grep '##USER_HOME_DIR##' | awk -F: '{print $1}'|uniq); do
                perl -npe "s|##USER_HOME_DIR##|$HOME|g;" -i.bak $file
            done

            echo "$(date) -- Finished copying skeleton dirs to $HOME"

            mkdir -p $HOME/.config/apporto/
            mkdir -p $HOME/.local/
            echo "State file to indicate desktop configuration has been initialized already." > $HOME/.config/apporto/LINUX_XRDP_DESKTOP_INITIALIZED
            echo "Deleting this file will cause the initial desktop state to be copied over again." >> $HOME/.config/apporto/LINUX_XRDP_DESKTOP_INITIALIZED
        fi

        # Handle other linux requirements (eg. nvm install):
        if [ -d /usr/local/etc/skel-scripts.d ]; then
            for script in /usr/local/etc/skel-scripts.d/*.sh
            do
                echo "$(date) -- Running skel-scripts.d script: $script"
                $script
            done
        fi

#------------------------------------------------------------
# Setup Login hooks using pam_exec
#------------------------------------------------------------

/usr/local/sbin/manage_skel_for_user.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - makedirs: True
    - contents: |
        #!/bin/bash

        set -e

        if [ "$UID" != "0" ]; then
            echo "*** Error: $0 must run under pam with seteuid!"
            exit 1
        fi

        PAM_UID=$(id -u $PAM_USER)
        PAM_GID=$(id -g $PAM_USER)
        if [ $PAM_UID -lt 65536 ]; then
            echo "$(date) -- $PAM_USER is not an AD connected account.  Skipping ad homedir checks."
            exit 0
        fi


        if [ "$PAM_TYPE" == 'open_session' ]; then
            USER_HOME="$(getent passwd $PAM_USER | cut -d: -f6)"
            if [ ! -d $USER_HOME ]; then
                echo "$(date) -- $PAM_USER home dir ($USER_HOME) does not exist..."
                exit 1
            fi

            # For NFS+kerberos homedirs, only logged in user with active kerberos ticket
            # can access their files...  So, we must copy files as the user.
            sudo -u $PAM_USER /usr/local/sbin/run-user-skel-homedir-scripts.sh

            # Handle any callbacks that need to be run
            if [ -d /usr/local/etc/root-skel-scripts.d ]; then
                for script in /usr/local/etc/root-skel-scripts.d/*.sh
                do
                    echo "$(date) -- Running skel-scripts.d script: $script"
                    $script
                done
            fi

        elif [ "$PAM_TYPE" == 'close_session' ]; then
            # Can do things on close_session.   pam_mount seems smarter
            # about killing users' processes on last session logging out...
            # but, that only works on processes using the volumes.
            #echo "$(date) -- Checking to see if Xorg is still running for $PAM_USER"
            #sudo -u $PAM_USER bash -c "sleep 15; pgrep -u $PAM_USER -l | grep Xorg || ( echo 'no more Xorg procs for user, Killing all $PAM_USER processes.'; pkill -u $PAM_USER )" &

            # Handle any callbacks that need to be run (even if pam
            # mount cleans up most process, need something to shutdown
            # things like user's specific docker instances).
            if [ -d /usr/local/etc/root-shutdown-user-scripts.d ]; then
                for script in /usr/local/etc/root-shutdown-user-scripts.d/*.sh
                do
                    echo "$(date) -- Running shutdown-user-scripts.d script: $script"
                    $script
                done
            fi
        fi

set_pam.d__su__cifs_skeleton_dirs:
  file.blockreplace:
    - name: /etc/pam.d/su
    - marker_start: "# START cifs_skeleton_dirs -- DO-NOT-EDIT --"
    - marker_end: "# END cifs_skeleton_dirs -- DO-NOT-EDIT --"
    - content: |
        session     optional      pam_exec.so debug log=/var/log/pam_exec.log seteuid   /usr/local/sbin/manage_skel_for_user.sh
    - show_changes: True
    - append_if_not_found: True

set_pam.d__xrdp-sesman__cifs_skeleton_dirs:
  file.blockreplace:
    - name: /etc/pam.d/xrdp-sesman
    - marker_start: "# START cifs_skeleton_dirs -- DO-NOT-EDIT --"
    - marker_end: "# END cifs_skeleton_dirs -- DO-NOT-EDIT --"
    - content: |
        session     optional      pam_exec.so debug log=/var/log/pam_exec.log seteuid   /usr/local/sbin/manage_skel_for_user.sh
    - show_changes: True
    - append_if_not_found: True

#------------------------------------------------------------
# Desktop experience
#------------------------------------------------------------

# dconf mmap file can't work on NFS or CIFS, so we need 
# to tell it to use a local temp file and sync it to the
# home dir.
/etc/dconf/profile/user:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - makedirs: true
    - contents: |
        service-db:keyfile/user
        system-db:local

nfs_homedir_desktop_support_pkgs:
  cmd.run:
    - name: |
        wget -O /tmp/libgamin0_0.1.10-6_amd64.deb http://archive.ubuntu.com/ubuntu/pool/universe/g/gamin/libgamin0_0.1.10-6_amd64.deb && \
        wget -O /tmp/gamin_0.1.10-6_amd64.deb http://archive.ubuntu.com/ubuntu/pool/universe/g/gamin/gamin_0.1.10-6_amd64.deb && \
        dpkg -i /tmp/libgamin0_0.1.10-6_amd64.deb /tmp/gamin_0.1.10-6_amd64.deb && \
        apt-get -f install -y
    - unless: dpkg -s libgamin0 gamin &> /dev/null

# Desktop packages
desktop_packages:
  pkg.installed:
    - pkgs:
      - {{ dist_pkgs.firefox }}
      - gxmessage
      - xterm
      - xfce4
      - libreoffice
      - thunderbird
      - imagemagick
      - evince
      - evolution
      - zenity
      - pavucontrol
      - gstreamer1.0-plugins-bad
      - gstreamer1.0-plugins-ugly
      - ffmpeg
      {%- if dist_pkgs.extra_desktop_packages %}
      {{ dist_pkgs.extra_desktop_packages | yaml(False) | indent(6) }}
      {%- endif %}
      - lubuntu-desktop
      - xubuntu-desktop
      - ubuntu-desktop
      - ubuntu-gnome-desktop
      - dconf-cli
      - gnome-shell-extensions
    - require:
        - cmd: fix_broken_packages

{% set favorite_apps = "[ 'thunderbird_thunderbird.desktop', 'libreoffice-startcenter.desktop', 'org.gnome.Nautilus.desktop', 'org.gnome.Settings.desktop', 'org.gnome.Terminal.desktop', 'firefox_firefox.desktop' ]" %}

set_gnome_favorites:
  cmd.run:
    - name: |
        for userdir in /home/*; do
          username=$(basename "$userdir")
          if [ -d "/home/$username" ]; then
            sudo -u "$username" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u $username)/bus" gsettings set org.gnome.shell favorite-apps "{{ favorite_apps }}"
          fi
        done
        if [ ! -d "/etc/skel/.config/dconf" ]; then
          mkdir -p /etc/skel/.config/dconf
        fi
        if [ ! -f /etc/skel/.config/dconf/user ]; then
          echo "[org/gnome/shell]" > /etc/skel/.config/dconf/user
          echo "favorite-apps={{ favorite_apps }}" >> /etc/skel/.config/dconf/user
        else
          sed -i "/^favorite-apps=/d" /etc/skel/.config/dconf/user
          echo "favorite-apps={{ favorite_apps }}" >> /etc/skel/.config/dconf/user
        fi
    - shell: /bin/bash
    - env:
      - DBUS_SESSION_BUS_ADDRESS: "unix:path=/run/user/$(id -u)/bus"


# Must purge ifupdown if full gnome desktop is installed -- networkmanager
# plugins bork with network boot in cloud.
ifupdown:
  pkg.purged

{% if lsb_distrib_id == 'Ubuntu' and lsb_distrib_release == '18.04' %}
patch_xrdp-build-pulse-modules:
  file.patch:
    - name: /usr/sbin/xrdp-build-pulse-modules
    - source: salt://{{ tpldir }}/xrdp-build-pulse-modules.ubuntu.patch
    - require:
      - pkg: desktop_packages

compile_xrdp_pulse_audio:
  cmd.run:
    - name: xrdp-build-pulse-modules
    - creates: /var/lib/xrdp-pulseaudio-installer/module-xrdp-source.so
    - require:
      - file: patch_xrdp-build-pulse-modules
      - pkg: desktop_packages
    - watch_in:
      - service: xrdp.service
{% endif %}

/etc/polkit-1/localauthority/:
  file.directory:
    - user: root
    - group: root
    - mode: 755

/etc/polkit-1/localauthority/50-local.d/:
  file.directory:
    - user: root
    - group: root
    - mode: 755
    - require:
      - file: /etc/polkit-1/localauthority/


# Do not give users option to shutdown/poweroff/suspend/reboot from logout menu:
/etc/polkit-1/localauthority/50-local.d/restrict-login-powermgmt.pkla:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Disable lightdm PowerMgmt]
        Identity=unix-user:*
        Action=org.freedesktop.login1.reboot;org.freedesktop.login1.reboot-multiple-sessions;org.freedesktop.login1.power-off;org.freedesktop.login1.power-off-multiple-sessions;org.freedesktop.login1.suspend;org.freedesktop.login1.suspend-multiple-sessions;org.freedesktop.login1.hibernate;org.freedesktop.login1.hibernate-multiple-sessions;org.freedesktop.login1.lock-sessions
        ResultAny=no
        ResultInactive=no
        ResultActive=no

/etc/polkit-1/localauthority/50-local.d/xrdp-color-manager.pkla:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Networkmanager]
        Identity=unix-user:*
        Action=org.freedesktop.color-manager.create-device
        ResultAny=no
        ResultInactive=no
        ResultActive=yes

/etc/polkit-1/localauthority/50-local.d/46-allow-update-repo.pkla:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Allow Package Management all Users]
        Identity=unix-user:*
        Action=org.freedesktop.packagekit.system-sources-refresh
        ResultAny=yes
        ResultInactive=yes
        ResultActive=yes

lxlock:
  pkg.purged

light-locker:
  pkg.purged

{% set multi_user_skel_dir = '/usr/local/etc/skel.d/00-multiuser' %}

# setup skeleton dirs for setting up xfce4 on login:
{{multi_user_skel_dir}}/.config:
  file.recurse:
    - source: salt://{{ tpldir }}/skel/.config
    - clean: True
    - user: root
    - group: root
    - file_mode: keep

# Can't store empty dirs in git... so, manually creating them here instead of using file.recurse for all of /etc/skel
{{multi_user_skel_dir}}/Desktop:
  file.directory:
    - user: root
    - groupt: root

{{multi_user_skel_dir}}/Documents:
  file.directory:
    - user: root
    - groupt: root

{{multi_user_skel_dir}}/Downloads:
  file.directory:
    - user: root
    - groupt: root

{{multi_user_skel_dir}}/Music:
  file.directory:
    - user: root
    - groupt: root

{{multi_user_skel_dir}}/Pictures:
  file.directory:
    - user: root
    - groupt: root


/etc/X11/Xsession.d/01fixup-skeleton-home:
  file.absent
  # functionality moved to rsync copy script
  #  - user: root
  #  - group: root
  #  - mode: 644
  #  - contents: |
  #      #base_home=$(echo $HOME | sed s:/LinuxDesktop::)
  #      for file in $(find $HOME -type f | xargs grep '##USER_HOME_DIR##'); do
  #          perl -npe "s|##USER_HOME_DIR##|$HOME|g;" -i.bak $file
  #      done

/etc/dconf/db/local.d/00-favorite-apps:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - makedirs: True
    - contents: |
        [org/gnome/shell]
        favorite-apps = ['firefox.desktop', 'thunderbird.desktop', 'org.gnome.Nautilus.desktop', 'libreoffice-writer.desktop', 'yelp.desktop', 'org.gnome.Terminal.desktop']

/etc/dconf/db/local.d/99-apporto-desktop-feel:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - makedirs: True
    - contents: |
        [com/ubuntu/update-notifier]
        regular-auto-launch-interval=0
        no-show-notifications=true
    - onchanges_in:
        cmd: update_dconf

update_dconf:
  cmd.run:
    - name: dconf update
    - onchanges:
      - file: /etc/dconf/db/local.d/00-favorite-apps

/etc/X11/Xsession.d/56gnome-session_look-n-feel:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        # If running under gnome-session, enable dock/appindicators
        # turn off automatic lock screen.
        echo Base Startup: ${STARTUP%% *}

        BASESTARTUP=${STARTUP%% *}
        BASESTARTUP=${BASESTARTUP##*/}
        echo Base Startup: $BASESTARTUP
        if [ "$BASESTARTUP" = x-session-manager ]; then
            BASESTARTUP=$(basename $(readlink /etc/alternatives/x-session-manager))
        fi
        case "$BASESTARTUP" in
          gnome-session*)
            echo "+++ Enabling ubuntu dock and appindicators"
            gnome-shell-extension-tool -e ubuntu-dock@ubuntu.com
            gnome-shell-extension-tool -e ubuntu-appindicators@ubuntu.com
        esac

        echo "+++ Setting Apporto gnome look-n-feel settings"
        gsettings set org.gnome.desktop.session idle-delay 0
        gsettings set org.gnome.desktop.screensaver lock-enabled false
        gsettings set org.gnome.desktop.lockdown disable-lock-screen 'true'
        gsettings set org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9/ use-theme-colors false

        #gsettings set org.gnome.desktop.interface gtk-theme 'Ambiance'
        #gsettings set org.gnome.desktop.interface icon-theme 'Humanity'


{% if lsb_distrib_id == 'Ubuntu' %}
# setup Lubuntu as an alternative (needs special custom script because we're starting through Xsession not light-dm)
    
lubuntu_desktop_packages:
  pkg.installed:
    - pkgs:
      - lubuntu-desktop
    - require:
        - cmd: fix_broken_packages

/usr/local/bin/start-lubuntu:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - source: salt://{{ tpldir }}/start-lubuntu

alternatives__start-lubuntu:
  alternatives.install:
    - name: x-session-manager
    - link: /usr/bin/x-session-manager
    - path: /usr/local/bin/start-lubuntu
    - priority: 50
    - require:
      - file: /usr/local/bin/start-lubuntu
{% endif %}


{% set default_xsession_manager = salt['pillar.get']('default_xsession_manager', '/usr/bin/startxfce4') %}
default_xsession_manager:
  alternatives.set:
    - name: x-session-manager
    - path: {{ default_xsession_manager }}
    - require:
      - pkg: desktop_packages


# screensavers for rdp... no need to have cpu chewing for absent users:
uninstall_xscreensaver:
  pkg.purged:
    - pkgs:
        - xscreensaver
        - xscreensaver-data
        - xscreensaver-gl
        - gnome-screensaver
        - xfce4-screensaver

disable_update_notifications_in_gnome:
  file.replace:
    - name: /etc/xdg/autostart/update-notifier.desktop
    - pattern: '^(Exec.+)$'
    - repl: '#disabled#\1'
 
disable_update_notifications_in_lubuntu:
  file.replace:
    - name: /etc/xdg/autostart/lubuntu-update-autostart.desktop
    - pattern: '^(Exec.+)$'
    - repl: '#disabled#\1'

# disable_ubuntu_welcome_tour:
#  file.replace:
#    - name: /etc/xdg/autostart/gnome-welcome-tour.desktop
#    - pattern: '^(Exec.+)$'
#    - repl: '#disabled#\1'

disable_gnome-initial-setup-copy-worker:
  file.replace:
    - name: /etc/xdg/autostart/gnome-initial-setup-copy-worker.desktop
    - pattern: '^(Exec.+)$'
    - repl: '#disabled#\1'

disable_gnome-initial-setup-first-login:
  file.replace:
    - name: /etc/xdg/autostart/gnome-initial-setup-first-login.desktop
    - pattern: '^(Exec.+)$'
    - repl: '#disabled#\1'

disable_xscreensaver:
  file.replace:
    - name: /etc/xdg/autostart/xscreensaver.desktop
    - pattern: '^(Exec.+)$'
    - repl: '#disabled#\1'

/etc/xrdp/startwm.sh:
  file.managed:
    - source: salt://{{ tpldir }}/sbin/startwm.sh
    - user: root
    - group: root
    - mode: 755

add_xrdp_to_ssl_cert:
  user.present:
    - name: xrdp
    - groups:
      - ssl-cert
# Messes with sssd with ignore unreadable gpos for some reason.   Also, don't want to always troubleshoot apparmor...
apparmor.service:
  service.disabled

gdm3.service:
  service.disabled

#------------------------------------------------------------
# daemon debug logging - may turn this off after dev is done
#------------------------------------------------------------

/etc/rsyslog.d/99-daemon-debugging.conf:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        daemon.debug			/var/log/daemon.log
    - watch_in:
      - service: rsyslog

rsyslog:
  service.running:
    - enable: True

#------------------------------------------------------------
# Session management utils:
#------------------------------------------------------------

# XXX: these are moved to terraform salt (for quick updates).

#------------------------------------------------------------
# Desktop Refresh
#------------------------------------------------------------

/usr/local/bin/monitor-desktop-updates.pl:
  file.managed:
    - source: salt://{{ tpldir }}/bin/monitor-desktop-updates.pl
    - user: root
    - group: root
    - mode: 755

desktop-monitoring-packages:
  pkg.installed:
    - pkgs:
      - libanyevent-perl
      - liblinux-inotify2-perl
      - libset-scalar-perl
    - require:
      - cmd: fix_broken_packages

# fix the xorg first time disconnection
remove_gstreamer1_0_vaapi:
  cmd.run:
    - name: 'dpkg --remove gstreamer1.0-vaapi'

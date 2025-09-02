{% set krb_realm = salt['pillar.get']('krb_realm', 'APPORTO.COM') %}
{% set krb_host_identifier = salt['pillar.get']('hostname')|upper %}
{% set hostname = salt['pillar.get']('hostname')|lower %}
{% set local_admin_username = salt['pillar.get']('local_admin_username', 'ec2-user')|lower %}

{% set lsb_distrib_id = salt['grains.get']('lsb_distrib_id') %}
{% set lsb_distrib_release = salt['grains.get']('lsb_distrib_release') %}


#------------------------------------------------------------
# Included states
#------------------------------------------------------------
#include:
#  - lib.ad_dc_host_entries

#------------------------------------------------------------
# Setup hostname
#------------------------------------------------------------

setup_hostname:
  cmd.script:
    - source: salt://{{tpldir}}/setup-hostname.sh
    - args: {{ hostname }}.{{krb_realm|lower}}
    - stateful: True
    
setup_timezone:
  cmd.run:
    - name: rm -f /etc/localtime && ln -s /usr/share/zoneinfo/Etc/UTC /etc/localtime
    
#------------------------------------------------------------
# cleanup from previous join (eg. copied image)
#------------------------------------------------------------

cleanup_previous_join:
  cmd.script:
    - source: salt://{{tpldir}}/cleanup_on_clone.sh
    - onchanges:
      - cmd: setup_hostname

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

/home/packer:
  file.absent

#------------------------------------------------------------
# Setup for NFS
#------------------------------------------------------------

{% set region_nfs_server = salt['pillar.get']('nfs_server') %}
# nfsv4 paths are from fsid=0 ... on our setup /srv/ is fsid=0
{% set nfsv4_homes_path = '/homes' %}
{% set nfs_mount_security = salt['pillar.get']('nfs_mount_security', 'krb5') %}


set_idmap_default_domain:
  file.replace:
    - name: /etc/idmapd.conf
    - pattern: '^.*Domain\s*=.+'
    - repl: 'Domain = {{ krb_realm }}'

clear_nfsidmap_cache:
  cmd.run:
    - name: nfsidmap -c
    - onchanges:
      - file: set_idmap_default_domain

/etc/security/pam_mount.conf.xml:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        <pam_mount>
            <debug        enable  = "1" />
            <mntoptions   allow   = "nosuid,nodev,loop,encryption,fsck,nonempty,allow_root,allow_other,noexec,vers,krb5" />
            <logout       wait    = "2" hup    = "no"    term="yes" kill="yes" />
            <mkmountpoint enable  = "1" remove = "true" />
            <volume fstype     = "nfs"
               server     = "{{region_nfs_server}}"
               path       = "{{nfsv4_homes_path}}/%(USER)"
               mountpoint = "/home/%(USER)"
               options    = "rw,sec={{nfs_mount_security}},vers=4.2"
               user       = "*"
               sgrp       = "domain users"/>

        </pam_mount>


/etc/krb5.conf:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [libdefaults]

        default_realm = {{ krb_realm }}
        ticket_lifetime = 24h
        renew_lifetime = 7d
        dns_lookup_realm = true
        dns_lookup_kdc = true
        rdns = false
        forwardable = true
        #
        # Note: this should be set to match the setting in sss-ad provider
        # (just use correct expansion for each file)
        default_ccache_name = FILE:/tmp/krb5cc_%{uid}

        [domain_realm]
        {{ krb_realm | lower }} = {{ krb_realm }}
        .{{ krb_realm | lower }} = {{ krb_realm }}


/etc/samba/smb.conf:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [global]

        netbios name = {{ krb_host_identifier }}
        workgroup = {{ salt['pillar.get']('workgroup') }}
        client signing = yes
        client use spnego = yes
        kerberos method = secrets and keytab
        realm = {{ krb_realm }}
        security = ads
    - watch_in:
      - service: nmbd

rpc-gssd:
  service.running:
    - enable: True
    - watch:
      - service: sssd

xrdp_cfg_thinclient_drives:
  file.replace:
    - name: /etc/xrdp/sesman.ini
    - pattern: '^FuseMountName=.*'
    - repl: "FuseMountName=thinclient_drives"
    - watch_in:
      - service: xrdp.service

xrdp.service:
  service.running:
    - enable: True
    - full_restart: True

smbd:
  service.enabled

nmbd:
  service.running:
    - enable: True
    - full_restart: True

rsyslog:
  service.running:
    - enable: True
    - full_restart: True

restart_stubborn_services:
 cmd.run:
  - name: systemctl restart smbd; systemctl restart rpc-gssd

{% set ad_machine_join_acct = salt['pillar.get']('ad_machine_join_acct') %}
join_AD_krb_realm:
  cmd.run:
    - name: net ads join --no-dns-updates -S {{salt['pillar.get']('dc_server_id')}}.apporto.com -U {{ ad_machine_join_acct['user'] |quote}}%{{ ad_machine_join_acct['pass'] |quote}} createcomputer="{{salt['pillar.get']('ad_ou', 'OU=SERVERS-LINUX')}},{{salt['pillar.get']('ad_dc_path','DC=apporto,DC=com')}}" && touch /etc/AD_REALM_JOINED.saltstate
    - creates: /etc/AD_REALM_JOINED.saltstate
    - require:
      - file: /etc/krb5.conf
    - watch_in:
      - service: sssd

create_nfs_SPN:
  cmd.run:
    - name: net ads keytab add nfs -U {{ ad_machine_join_acct['user'] |quote}}%{{ ad_machine_join_acct['pass'] |quote}} && touch /etc/NFS_SPN_CREATED.saltstate
    - creates: /etc/NFS_SPN_CREATED.saltstate
    - require:
      - cmd: join_AD_krb_realm
      - file: /etc/krb5.conf

/etc/sssd/sssd.conf:
  file.managed:
    - user: root
    - group: root
    - mode: 600
    - contents: |
        [sssd]
        services = nss, pam
        config_file_version = 2
        domains = {{ krb_realm }}

        [pam]
        debug_level = 3
        reconnection_retries = 3
        offline_credentials_expiration = 2
        offline_failed_login_attempts = 3
        offline_failed_login_delay = 5
        pam_verbosity = 2

        [domain/{{ krb_realm }}]
        debug_level=3
        id_provider = ad
        auth_provider = ad
        access_provider = ad

        # Use this if users are being logged in at /.
        # This example specifies /home/DOMAIN-FQDN/user as $HOME.  Use with pam_mkhomedir.so
        #override_homedir = /home/%d/%u/LinuxDesktop
        #override_homedir = /home/%d/%u
        override_homedir = /home/%u
        override_shell = /bin/bash

        auto_private_groups = true
        # integrate with only one domain, with capability to have over 2 million users.
        # This allows us to setup 968 docker subuid/subgid slices on a single server.
        ldap_idmap_range_min = 65536
        ldap_idmap_range_max = 2065536
        ldap_idmap_range_size = 2000000

        # Uncomment if the client machine hostname doesn't match the computer object on the DC.
        ad_hostname = {{ hostname }}.apporto.com

        # Uncomment if DNS SRV resolution is not working
        ad_server = {{ salt['pillar.get']('dc_server_id') }}.apporto.com

        dyndns_update = true
        dyndns_refresh_interval = 43200
        dyndns_update_ptr = true
        dyndns_ttl = 3600

        # Uncomment if the AD domain is named differently than the Samba domain
        # ad_domain = MYUBUNTU.EXAMPLE.COM

        # ad_access_filter -- specify filter users that can login from sssd point of view
        # possible to also use gpo's to allow access?
{%- if lsb_distrib_id == 'Ubuntu' and lsb_distrib_release == '20.04' %}
        # NOTE: on 20.04, permissive causes login failures when ignore_unreable is true
        #  (but only on ubuntu 20.04, we did not see same issue on redhat or opensuse)
        # disabling gpo for now since we weren't using it yet anyway.
        ad_gpo_access_control = disabled
        #ad_gpo_map_interactive = +xrdp-sesman
        #ad_gpo_ignore_unreadable = true
{%- else %}
        ad_gpo_access_control = disabled
        ad_gpo_map_interactive = +xrdp-sesman
{%- endif %}

        # ad_deny_read group is probably nested, this is causing massive slowdowns on logins.
        # see: https://access.redhat.com/discussions/4334971
        ignore_group_members = True

        # Short machine account renewal period:
        ad_maximum_machine_account_password_age = 7

        # ad_deny_read group is probably nested, this is causing massive slowdowns on logins.
        # see: https://access.redhat.com/discussions/4334971
        ignore_group_members = True

        # Enumeration is discouraged for performance reasons.
        enumerate = false

        # Short timeout to test AD auth issues
        #entry_cache_timeout = 10

        # krb5 cache files:
        krb5_ccname_template=FILE:/tmp/krb5cc_%U

    - watch_in:
      - service: sssd

sssd:
  service.running:
    - enable: True
    - full_restart: True


#------------------------------------------------------------
# Package management
#------------------------------------------------------------

/etc/apt/apt.conf.d/99disable-auto-upgrades:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        APT::Periodic::Unattended-Upgrade "0";

#------------------------------------------------------------
# admin-shell UI tools
#------------------------------------------------------------

/usr/local/bin/admin-shell.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - source: salt://{{ tpldir }}/bin/admin-shell.sh


setup_admin_shell_sudoers_bashrc:
  file.blockreplace:
    - name: /root/.bashrc
    - marker_start: "# START admin-shell-suoers -- DO-NOT-EDIT --"
    - marker_end: "# END admin-shell-suoers cifs_skeleton_dirs -- DO-NOT-EDIT --"
    - content: |
        if [[ ! -z $SUDO_USER && -f /tmp/$SUDO_USER-admin.sh ]]; then
            admin_shell_owner="$(stat --format '%U' /tmp/$SUDO_USER-admin.sh)"
            if [ "$SUDO_USER" == "$admin_shell_owner" ]; then
                echo "+++ Admin Shell Sourcing: /tmp/$SUDO_USER-admin.sh"
                . /tmp/$SUDO_USER-admin.sh
                mv /tmp/$SUDO_USER-admin.sh /tmp/$SUDO_USER-admin.sh.done
            else
                echo "*** Error: someone trying to source bad script: /tmp/$SUDO_USER-admin.sh"
            fi
        fi
    - show_changes: True
    - append_if_not_found: True


#------------------------------------------------------------
# Session management utils:
#------------------------------------------------------------

/etc/profile.d/ensure-local-sbin.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        if ! echo $PATH | grep /local/sbin > /dev/null 2>&1; then
            PATH=$PATH:/usr/local/sbin
            export PATH
        fi

/etc/sudoers.d/99-ensure-local-dirs:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        Defaults secure_path="/usr/sbin:/usr/bin:/sbin:/bin:/usr/local/sbin:/usr/local/bin"

/usr/local/sbin/handle-idle-users.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/sbin/handle-idle-users.sh

/usr/local/sbin/idle-session-logout.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - source: salt://{{ tpldir }}/sbin/idle-session-logout.sh

/usr/local/sbin/logout-user.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - source: salt://{{ tpldir }}/sbin/logout-user.sh

/usr/local/sbin/xcmds-as-user.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - source: salt://{{ tpldir }}/sbin/xcmds-as-user.sh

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

            for file in $(find $HOME -type f -print0 | xargs -0 grep '##USER_HOME_DIR##' | awk -F: '{print $1}'|uniq); do
                perl -npe "s|##USER_HOME_DIR##|$HOME|g;" -i.bak $file
            done

            echo "$(date) -- Finished copying skeleton dirs to $HOME"

            mkdir -p $HOME/.config/apporto/
            echo "State file to indicate desktop configuration has been initialized already." > $HOME/.config/apporto/LINUX_XRDP_DESKTOP_INITIALIZED
            echo "Deleting this file will cause the initial desktop state to be copied over again." >> $HOME/.config/apporto/LINUX_XRDP_DESKTOP_INITIALIZED
            chmod 700 $HOME/.config/
            chmod 700 $HOME/.local/
        fi

        # Handle other linux requirements (eg. nvm install):
        if [ -d /usr/local/etc/skel-scripts.d ]; then
            for script in /usr/local/etc/skel-scripts.d/*.sh
            do
                echo "$(date) -- Running skel-scripts.d script: $script"
                $script
            done
        fi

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
# Load Orchestration / Monitoring
#------------------------------------------------------------

/usr/local/etc/crons:
  file.directory:
    - user: root
    - group: root
    - mode: 755
    - makedirs: True

remove_legacy_idle_session_cronjob:
  cron.absent:
    - identifier: idle_session_cronjob
    - name: /usr/local/sbin/handle-idle-users.sh >> /var/log/handle-idle-users.log 2>&1

/etc/cron.d/handle-idle-users:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/cron.d/handle-idle-users

/usr/local/etc/crons/autoshutdown-check.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/crons/autoshutdown-check.sh

/etc/cron.d/autoshutdown-check:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/cron.d/autoshutdown-check

setup_autoshutdown_flag:
  cmd.script:
    - source: salt://{{tpldir}}/setup-autoshutdown-flag.pl
    - args: "{{salt['pillar.get']('always_on_count', '2') }}"

/etc/MAX_SYS_IDLE_TIME:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        {{ salt['pillar.get']('system_idle_time', '2100') }}

/usr/local/apporto/scripts:
  file.directory:
    - user: root
    - group: root
    - mode: 755
    - makedirs: True

/usr/local/apporto/scripts/force-logout-user.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/apporto-scripts/force-logout-user.sh

/usr/local/apporto/scripts/haproxy-check-agent.py:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/apporto-scripts/haproxy-check-agent.py

/usr/local/apporto/scripts/load-detector.py:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/apporto-scripts/load-detector.py

/etc/systemd/system/load-detector.service:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Unit]
        Description=Apporto load-detector service
        Requires=xrdp.service
        After=xrdp.service

        [Service]
        ExecStart=/usr/local/apporto/scripts/load-detector.py

        [Install]
        WantedBy=multi-user.target

load-detector.service:
  service.running:
    - enable: True
    - watch:
      - file: /usr/local/apporto/scripts/load-detector.py
      - file: /etc/systemd/system/load-detector.service

/etc/systemd/system/haproxy-checkagent.socket:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Unit]
        Description=Apporto HAProxy check-agent Socket

        [Socket]
        ListenStream=0.0.0.0:3333
        Accept=yes

        [Install]
        WantedBy=sockets.target


/etc/systemd/system/haproxy-checkagent@.service:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Unit]
        Description=Apporto haproxy check-agent service
        Requires=haproxy-checkagent.socket

        [Service]
        Type=Simple
        ExecStart=/usr/local/apporto/scripts/haproxy-check-agent.py
        StandardInput=socket
        StandardError=journal
        TimeoutStopSec=5

        [Install]
        WantedBy=multi-user.target

haproxy-checkagent.socket:
  service.running:
    - enable: True

snmpd:
  pkg.installed

create_backup_snmpd-conf:
  cmd.run:
    - name: mv /etc/snmp/snmpd.conf /etc/snmp/snmpd.conf.def
    - creates: /etc/snmp/snmpd.conf.def
    - require:
      - pkg: snmpd

/etc/snmp/snmpd.conf:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        rocommunity apportoread
        view all included .1

snmpd.service:
  service.running:
    - enable: True
    - watch:
      - file: /etc/snmp/snmpd.conf

root_sshkeys:
  ssh_auth.present:
    - user: root
    - enc: ssh-rsa
    - options:
      - no-port-forwarding
      - no-agent-forwarding
      - no-X11-forwarding
    - comment: root@apporto-manager
    - names:
      - AAAAB3NzaC1yc2EAAAADAQABAAABAQCeRcJ1uvxRVCWcoPNLzQ0+8HS+iz8J5eb5vrtS10pqlAatKX3hX20R6bxdTvy85CkPta2CAGQQ1JbtbHeYiStM0FPxRHJbXWFNKqa9aUGPkDag2iTseBKwHc8S4Yrkj1sTS3Jn9/igP0mI9YU2CXZoroAGH1wNu4NKSiX/8qzsau1vcQid5FHIpRBJuwdJDeCvai+AHze3vCPxjtvcA3uN/aYWbLzXAbmEWRcwD1ACLxdOR7dsUaTGvVemlEO3mIBqOXma40rVZ1ckNhB3R4M96TO0AZmNLBwrhkUgCgc7+VC69fATn0lXhM7t8L/hDsfe1Glj0NtgXOujWMni+v3f

show_root_authorized_keys:
  cmd.run:
    - name: cat /root/.ssh/authorized_keys


#------------------------------------------------------------
# resource limits
#------------------------------------------------------------

/etc/systemd/user.conf.d:
  file.directory:
    - user: root
    - group: root
    - mode: 755
    - makedirs: True

# Set limits on users to prevent fork bombs.  However, this counts threads as well.
# 500:1500 was too small for ROS desktops.
apporto_user_limits:
  file.managed:
    - name: /etc/systemd/user.conf.d/apporto_user_limits.conf
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Manager]
        DefaultLimitNPROC=5000:5000

reload_sysemd-daemon:
  cmd.run:
    - name: systemctl daemon-reexec
    - onchanges:
      - file: apporto_user_limits


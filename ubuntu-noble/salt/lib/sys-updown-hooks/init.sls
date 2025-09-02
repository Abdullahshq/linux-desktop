#------------------------------------------------------------
# Umask / file security
#------------------------------------------------------------

/etc/apporto/:
  file.directory:
    - user: root
    - group: root
    - dir_mode: 750

# shutdown hooks are setup to be called by the idle-system shutdown procedure.
/etc/apporto/shutdown-hooks.d:
  file.directory:
    - user: root
    - group: root
    - dir_mode: 750

/etc/apporto/startup-hooks.d:
  file.directory:
    - user: root
    - group: root
    - dir_mode: 750

/etc/apporto/services:
  file.directory:
    - user: root
    - group: root
    - dir_mode: 750

/etc/apporto/services/run-startup-hooks.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - source: salt://{{ tpldir }}/run-startup-hooks.sh

/etc/systemd/system/apporto-startup-hooks.service:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - contents: |
        [Unit]
        Description=Apporto startup hooks
        Requires=xrdp.service
        After=xrdp.service

        [Service]
        ExecStart=/etc/apporto/services/run-startup-hooks.sh

        [Install]
        WantedBy=multi-user.target

apporto-startup-hooks.service:
  service.enabled

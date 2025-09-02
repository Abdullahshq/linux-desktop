{% from 'lib/distro_packages_map.jinja' import dist_pkgs with context %}

session-management-dependency-pkgs:
  pkg.installed:
    - pkgs:
      - python3
      - python3-pip
      - {{ dist_pkgs.gunicorn }}
      - python3-eventlet
      - python3-flask
      - python3-socketio
      - python3-flask-socketio
      - python3-python-flask-jwt-extended
      - python3-flask-api

#
# App install and service setup
# 
/var/lib/apporto/session-manager/session_manager.py:
  file.managed:
    - user: root
    - group: root
    - mode: 600
    - makedirs: True
    - source: salt://{{tpldir}}/session_manager.py
    - require_in:
      - service: apporto-session-manager

/etc/systemd/system/apporto-session-manager.service:
  file.managed:
    - user: root
    - group: root
    - mode: 600
    - makedirs: True
    - source: salt://{{tpldir}}/apporto-session-manager.service
    - template: jinja
    - context:
        application_home: /var/lib/apporto/session-manager
        session_manager_port: {{ salt['pillar.get']('apporto:linux_session_manager_port') }}
    - require_in:
      - service: apporto-session-manager
    
reload_systemd_for_apporto-session-manager:
  cmd.run:
    - name: systemctl daemon-reload
    - onchanges:
      - file: /etc/systemd/system/apporto-session-manager.service
    
apporto-session-manager:
  service.running:
    - enable: True

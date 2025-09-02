{% from 'lib/distro_packages_map.jinja' import dist_pkgs with context %}

session-management-dependency-pkgs:
  pkg.installed:
    - pkgs:
      - python3
      - python3-pip
      - python-pip
      - {{ dist_pkgs.gunicorn }}
      - python3-eventlet

python-socketio:
  pip.installed:
    - bin_env: /usr/bin/pip3
    - require:
      - pkg: session-management-dependency-pkgs

flask:
  pip.installed:
    - bin_env: /usr/bin/pip3
    - require:
      - pkg: session-management-dependency-pkgs

flask-socketio:
  pip.installed:
    - bin_env: /usr/bin/pip3
    - require:
      - pkg: session-management-dependency-pkgs

flask-jwt-extended:
  pip.installed:
    - bin_env: /usr/bin/pip3
    - require:
      - pkg: session-management-dependency-pkgs
      
flask-api:
  pip.installed:
    - bin_env: /usr/bin/pip3
    - require:
      - pkg: session-management-dependency-pkgs
      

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

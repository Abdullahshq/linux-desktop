# vim: tabstop=2 softtabstop=2 shiftwidth=2 expandtab

include:
  - docker

#------------------------------------------------------------
# Docker Setup
#------------------------------------------------------------

docker:
  service.dead:
    - enable: False

docker.socket:
  service.dead:
    - enable: False

/usr/local/sbin/setup-suids.pl:
  file.managed:
    - user: root
    - group: root
    - mode: 700
    - makedirs: True
    - source: salt://{{ tpldir }}/setup-suids.pl

/etc/systemd/system/docker@.service:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - makedirs: True
    - source: salt://{{ tpldir }}/docker@.service

reload_systemd_for_docker:
  cmd.run:
    - name: systemctl daemon-reload
    - onchanges:
      - file: /etc/systemd/system/docker@.service


divert_docker_binary:
  cmd.run:
    - name: dpkg-divert --divert /usr/bin/docker.dist --rename /usr/bin/docker
    - creates: /usr/bin/docker.dist

/usr/bin/docker.userwrapper:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - contents: |
        #!/bin/bash

        DOCKER_BIN=/usr/bin/docker.dist

        # Shared docker user namespace: ensure someone running sudo docker
        # will get their local docker instance still.
        docker_user=${SUDO_USER:-$(whoami)}
        docker_user_uid=${SUDO_UID:-$UID}
        if [ $docker_user_uid -gt 65536 ]; then
            $DOCKER_BIN -H unix:///var/run/docker-${docker_user}.sock "$@"
        else
            $DOCKER_BIN "$@"
        fi

docker_dist_alternative:
  alternatives.install:
    - name: docker
    - link: /usr/bin/docker
    - path: /usr/bin/docker.dist
    - priority: 0
    - require:
      - cmd: divert_docker_binary

docker_userwrapper_alternative:
  alternatives.install:
    - name: docker
    - link: /usr/bin/docker
    - path: /usr/bin/docker.userwrapper
    - priority: 900
    - require:
      - cmd: divert_docker_binary
      - file: /usr/bin/docker.userwrapper

# Install the latest docker-compose (not the repo packaged version)
docker-compose:
  pkg.purged

install_docker-compose:
  cmd.run:
    - name: curl -L https://github.com/docker/compose/releases/download/1.24.0/docker-compose-`uname -s`-`uname -m` -o /usr/local/bin/docker-compose.dist && chmod 755 /usr/local/bin/docker-compose.dist
    - creates: /usr/local/bin/docker-compose.dist

/usr/local/bin/docker-compose:
  file.managed:
    - user: root
    - group: root
    - mode: 755
    - contents: |
        #!/bin/bash

        DOCKER_COMPOSE_BIN=/usr/local/bin/docker-compose.dist

        # Shared docker user namespace: ensure someone running sudo docker
        # will get their local docker instance still.
        docker_user=${SUDO_USER:-$(whoami)}
        docker_user_uid=${SUDO_UID:-$UID}
        if [ $docker_user_uid -gt 65536 ]; then
            $DOCKER_COMPOSE_BIN -H unix:///var/run/docker-${docker_user}.sock "$@"
        else
            $DOCKER_COMPOSE_BIN "$@"
        fi
    - require:
      - cmd: install_docker-compose

set_docker_shared_aliases:
  file.blockreplace:
    - name: /etc/bash.bashrc
    - marker_start: "# START set_docker_shared_aliases -- DO-NOT-EDIT --"
    - marker_end: "# END set_docker_shared_aliases -- DO-NOT-EDIT --"
    - content: |
        # Moved to replacement scripts instead.
    - show_changes: True
    - append_if_not_found: False

/usr/local/etc/root-skel-scripts.d/50-allow-docker-as-user.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 750
    - makedirs: True
    - contents: |
        #!/bin/bash

        echo "$(date) -- Checking docker group membership for $PAM_USER"
        is_docker_member=$(groups $PAM_USER | perl -ne 'print $1 if /\b(docker)\b/')
        if [ -z $is_docker_member ]; then
            echo "$(date) -- Adding $PAM_USER to docker group"
            usermod -aG docker $PAM_USER
        fi

/usr/local/etc/root-skel-scripts.d/90-start_users_docker_instance.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 750
    - makedirs: True
    - contents: |
        #!/bin/bash

        echo "$(date) -- Starting docker instance for $PAM_USER"
        /usr/local/sbin/setup-suids.pl $PAM_USER
        systemctl start docker@$PAM_USER

/usr/local/etc/root-shutdown-user-scripts.d/90-shutdown_users_docker_instance.sh:
  file.managed:
    - user: root
    - group: root
    - mode: 750
    - makedirs: True
    - contents: |
        #!/bin/bash

        echo "$(date) -- Stopping docker instance for $PAM_USER"
        systemctl stop docker@$PAM_USER

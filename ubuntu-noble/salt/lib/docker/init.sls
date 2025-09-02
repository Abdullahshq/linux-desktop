{% set oscodename = salt['grains.get']('oscodename')  %}
docker-repo:
  pkgrepo.managed:
    - file: /etc/apt/sources.list.d/docker-repo.list
    - humanname: Docker Repo
    - name: deb [arch=amd64] https://download.docker.com/linux/ubuntu {{oscodename}} stable
    - key_url: https://download.docker.com/linux/ubuntu/gpg
    - refresh_db: true
    - require:
      - pkg: python3-apt

docker_all_pkgs:
  pkg.installed:
    - pkgs:
      - docker-ce
      - unzip

/etc/docker/daemon.json:
  file.managed:
    - user: root
    - group: root
    - mode: 644
    - makedirs: True
    # Must change default network in docker so it doesn't conflict with our corporate network.
    - contents: |
        {
          "bip": "192.168.200.1/22"
        }

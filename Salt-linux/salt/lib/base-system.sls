{% from 'lib/distro_packages_map.jinja' import dist_pkgs with context %}

base_packages:
  pkg.installed:
    - pkgs:
        - default-jdk
        - default-jdk-doc
        - autoconf
        - libtool
        - sshpass
        - bc
        - jq
        - netcat-openbsd
        - ghostscript
        - git

python_packages:
  pkg.installed:
    - pkgs:
        - {{ dist_pkgs.python_augeas }}

python3-apt:
  pkg.installed

vim:
  pkg.installed

update_editor:
  alternatives.set:
    - name: editor
    - path: /usr/bin/vim.basic
    - require:
      - pkg: vim

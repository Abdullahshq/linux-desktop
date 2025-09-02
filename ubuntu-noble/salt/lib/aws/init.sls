{% from 'lib/distro_packages_map.jinja' import dist_pkgs with context %}

aws-python-pkgs:
  pkg.installed:
    - pkgs:
      - python3
      - python3-pip
      - python3-requests
      - python3-boto3

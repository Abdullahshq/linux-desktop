#!/bin/bash

shopt -s nullglob

if [ -d "/etc/apporto/startup-hooks.d" ]; then
    echo "Apporto Startup Hooks:"

    for hook in /etc/apporto/startup-hooks.d/*; do
        echo "Executing startup hook: $hook"
        $hook
    done
fi

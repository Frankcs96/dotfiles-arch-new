#!/bin/sh
# greetd's entry point for the Phosphor greeter (see setup-greeter.sh).
# The `greeter` user's home is /, which it cannot write, so Hyprland and
# Quickshell get a state directory of their own for cache, state and logs.
export HOME=/var/lib/phosphor-greeter
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_STATE_HOME="$HOME/.local/state"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"

exec start-hyprland -- --config /etc/greetd/phosphor/hyprland.lua >"$HOME/hyprland.log" 2>&1

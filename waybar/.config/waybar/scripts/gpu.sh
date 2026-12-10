#!/usr/bin/env bash
# Uso da GPU que está desenhando a tela, para o módulo custom/gpu da Waybar (uma linha JSON a cada 2s).
# NVIDIA: só se for a principal (AQ_DRM_DEVICES começa por ela, ver pick_gpu no hyprland.lua) e já
#   estiver acordada; a barra nunca acorda a dGPU.
# Intel: uso = 100% - fração do tempo em RC6 (estado ocioso), lido do sysfs sem root.

card_of() { for c in /sys/class/drm/card[0-9]; do grep -q "$1" "$c/device/vendor" 2>/dev/null && echo "$c" && return; done; }
emit() { # $1 = uso, $2 = tooltip
    local class=""; (( $1 >= 90 )) && class=critical
    printf '{"text":"GPU %s%%","tooltip":"%s","class":"%s"}\n' "$1" "$2" "$class"
}

nv=$(card_of 0x10de)
intel=$(card_of 0x8086)
primary=${AQ_DRM_DEVICES%%:*}

if [[ -n $nv && $primary == "/dev/dri/${nv##*/}" ]]; then
    while :; do
        if [[ $(<"$nv/device/power/runtime_status") == active ]]; then
            u=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null)
            emit "${u//[^0-9]/}" "NVIDIA (renderiza)"
        else
            echo '{"text":"GPU zz","tooltip":"NVIDIA dormindo"}'
        fi
        sleep 2
    done
fi

rc6=$intel/gt/gt0/rc6_residency_ms
[[ -r $rc6 ]] || { echo '{"text":"GPU ?","tooltip":"Intel sem rc6_residency_ms"}'; exec sleep infinity; }
prev=$(<"$rc6"); t0=$(date +%s%3N)
while sleep 2; do
    cur=$(<"$rc6"); t1=$(date +%s%3N)
    u=$(( 100 - 100 * (cur - prev) / (t1 - t0) ))
    (( u < 0 )) && u=0
    emit "$u" "Intel (renderiza)"
    prev=$cur t0=$t1
done

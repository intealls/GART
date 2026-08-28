#!/bin/bash

# Preps a freshly installed GA for real-time PipeWire and KMSRAW, run as root

pacman -S archlinux-keyring
pacman -Syu
pacman -S linux-rt-15khz pipewire pipewire-pulse pipewire-jack wireplumber chrony

# configure to boot rt
sed -i.bak 's/linux-15khz/linux-rt-15khz/g' /boot/limine.conf

# allow realtime priority for arcade user (already in audio group)
sed -i.bak '
/# End of file/i\
\@audio      -      rtprio     95 \
\@audio      -      memlock    unlimited \
\
arcade      hard    nice       -19         # Allows arcade user set stupid high priority \
arcade      soft    nice       -19         # Allows arcade user set stupid high priority \
root        hard    nice       -20         # Allows root to run a process at minimal niceness to fix the system when unresponsive. \
' /etc/security/limits.conf

# allow non power of two quantums for PipeWire (potential latency reduction)
tee /etc/pipewire/pipewire.conf.d/99-no-power-of-two-quantum.conf >/dev/null <<'EOF'
context.properties = {
    clock.power-of-two-quantum = false
}
EOF

# NTP continuous sync does not play nicely with neither video nor audio and
# causes desynchronization and corruption in both. So disable for RT and use
# a one-shot service to set time on boot.
systemctl disable systemd-timesyncd

# Use chrony to set time once on boot
tee /etc/systemd/system/set-time-once.service >/dev/null <<'EOF'
[Unit]
Description=Synchronize system clock once at boot
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/bin/chronyd -q 'pool pool.ntp.org iburst'
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable set-time-once.service

# launch GM with very high priority, this should probably be in the PKGBUILD instead
pacman -U groovymame-0.289-1-x86_64.pkg.tar.zst
sed -i.bak -e 's/exec \"\$mame\" \"\$@\"/exec \"nice\" \"-n\" \"-19\" \"\$mame\" \"\$\@\"/g' /usr/bin/mame

# set mimimum allowable latency before launching AM+
# quantum=48 seems to work on most rigs, increase to 64 on PW errors/glitches
sed -i '3i export PIPEWIRE_LATENCY=48/48000\n' /home/arcade/.bash_profile

# load GM binary into RAM at boot, reduces stutters caused by executable paging
pacman -U gm-vmtouch-1.3.1.r19.gaf86e27-1-x86_64.pkg.tar.zst
systemctl enable gm-vmtouch
systemctl start gm-vmtouch

# set sleep, pipewire and reduce allowed buffering latency
sed -i.bak -e 's/sleep                     1/sleep                     0/g' \
           -e 's/audio_latency             2/audio_latency             3/g' \
           -e 's/video                     opengl/video                     kmsraw/g' \
           -e 's/sound                     sdl/sound                     pipewire/g' \
           /home/arcade/.mame/mame.ini

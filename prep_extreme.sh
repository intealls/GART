#!/bin/bash

# optional

# Dedicate cores to MAME and isolate kernel, modify for number of cores
# run as root

sed -i.bak 's/mitigations=off/mitigations=off usbhid.jspoll=1 skew_tick=1 rcu_nocb_poll rcu_nocbs=1-3 nohz=on nohz_full=1-3 irqaffinity=0 nosoftlockup idle=poll tsc=reliable clocksource=tsc maxcpus=4 nosmt/g' /boot/limine.conf
sed -i.bak -e 's/exec \"nice\" \"-n\" \"-19\" \"\$mame\" \"\$\@\"/exec \"nice\" \"-n\" \"-19\" \"taskset\" \"-c\" \"1-3\" \"$mame\" \"\$\@\"/g' /usr/bin/mame
sed -i.bak -e 's/numprocessors             auto/numprocessors             3/g' \
           /home/arcade/.mame/mame.ini

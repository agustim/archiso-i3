#!/bin/bash
useradd -m -G wheel -s /bin/bash agusti
echo "%wheel ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/wheel
usermod -aG video,input agusti
chown -R agusti:agusti /home/agusti
echo "agusti:agusti" | chpasswd
sed -i -e 's/C.UTF-8/ca_ES.UTF-8/g' /etc/profile.d/locale.sh

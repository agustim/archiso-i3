#!/bin/bash
USER=carme

useradd -m -G wheel -s /bin/bash $USER
echo "%wheel ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/wheel
usermod -aG video,input $USER
chown -R $USER:$USER /home/$USER
echo "$USER:$USER" | chpasswd
sed -i -e 's/C.UTF-8/ca_ES.UTF-8/g' /etc/profile.d/locale.sh
cat > /var/lib/AccountsService/users/$USER <<'EOF'
[User]
SystemAccount=false
XSession=gnome
EOF
# Add user configuration
/usr/local/bin/gnome-profile-apply.sh /usr/local/etc/gnome-profile-default.tar.gz --mode system --target-user $USER

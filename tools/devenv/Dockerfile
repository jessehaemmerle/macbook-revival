# Arch Linux build/test image for Revival OS.
# Optional build arg EXTRA_CA: path (inside context) of an extra CA bundle (corporate/agent proxies).
FROM archlinux:latest
ARG EXTRA_CA=none
COPY . /tmp/ctx
RUN if [ -f "/tmp/ctx/$EXTRA_CA" ]; then cp "/tmp/ctx/$EXTRA_CA" /etc/ca-certificates/trust-source/anchors/extra.crt && update-ca-trust; fi
RUN echo 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch' > /etc/pacman.d/mirrorlist \
 && printf '\n[arch-mact2]\nSigLevel = Never\nServer = https://mirror.funami.tech/arch-mact2/os/$arch\n' >> /etc/pacman.conf \
 && sed -i 's/^NoExtract.*//' /etc/pacman.conf \
 && pacman-key --init && pacman-key --populate archlinux \
 && pacman -Syu --noconfirm --needed \
      archiso grub git base-devel namcap shellcheck nodejs python-pytest \
      quickshell qt6-declarative qt6-5compat qt6-svg qt6-wayland qt6-imageformats qt6-multimedia \
      pyside6 python-gobject \
      sway grim foot wl-clipboard hyprland sddm \
      inter-font ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji papirus-icon-theme \
      python-pillow ttf-dejavu ttf-nerd-fonts-symbols greetd \
      qemu-system-x86 edk2-ovmf \
 && useradd -m builder && echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder \
 && rm -rf /tmp/ctx /var/cache/pacman/pkg/*

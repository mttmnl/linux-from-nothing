FROM debian:stable-slim

RUN apt update && apt install -y --no-install-recommends qemu-system-x86 qemu-utils gdisk kmod dosfstools e2fsprogs grub2-common grub-efi-amd64-bin build-essential cpio file initramfs-tools-core ovmf netcat-openbsd

WORKDIR /tmp

CMD ./main.sh

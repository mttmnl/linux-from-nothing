#!/usr/bin/env bash

# https://fitzcarraldoblog.wordpress.com/2017/02/10/partitioning-hard-disk-drives-for-bios-mbr-bios-gpt-and-uefi-gpt-in-linux/
# https://bitgrounds.tech/posts/attempting-to-explain-bios-vs-uefi/
# https://opensourceisfun.substack.com/p/understanding-the-linux-boot-process
set -ex

restore() {
  umount /dev/nbd0p1 || true # /boot/efi
  umount /dev/nbd0p2 || true # /boot
  qemu-nbd -d /dev/nbd0 || true
  rm disk.img || true
  rm ./initramfs/{init,initrd.img} || true
  sleep 1
  modprobe --remove nbd || true
}

trap restore EXIT SIGINT

restore

modprobe nbd
lsblk
qemu-img create -f qcow2 disk.img 20G
qemu-nbd --connect=/dev/nbd0 --format qcow2 disk.img
sleep 1
gdisk /dev/nbd0 << EOF
o
Y
n


100M
EF00
n


256M

n




w
Y
EOF

gdisk -l /dev/nbd0
mkfs.fat -F32 /dev/nbd0p1 # /boot/efi
mkfs.fat -F32 /dev/nbd0p2 # /boot
mkfs.ext4 /dev/nbd0p3 # /

rm -rf /mnt/boot/
mkdir /mnt/boot
mount /dev/nbd0p2 /mnt/boot
mkdir /mnt/boot/efi
mount /dev/nbd0p1 /mnt/boot/efi
lsblk

# no NVRAM. w/out --removable no default fallback
# https://www.reddit.com/r/linuxquestions/comments/q0wl14/why_do_i_need_removable_to_install_grub/
# https://chris-besch.com/articles/grub_install_removable/
grub-install --target=x86_64-efi --efi-directory=/mnt/boot/efi --boot-directory=/mnt/boot --removable

kernelVersion=$(uname -r)
cp "/boot/vmlinuz-$kernelVersion" /mnt/boot/vmlinuz

cd ./initramfs
gcc --static main.c -o init
# https://www.kernel.org/doc/Documentation/early-userspace/README
# https://www.kernel.org/doc/Documentation/early-userspace/buffer-format.txt
echo init | cpio --create -H newc > initrd.img

file initrd.img
file "/boot/initrd.img-$kernelVersion"
lsinitramfs initrd.img
cd -

cp ./initramfs/initrd.img /mnt/boot/initrd.img
# https://www.linuxfoundation.org/blog/blog/classic-sysadmin-how-to-rescue-a-non-booting-grub-2-on-linux
# (https://medium.com/@ThyCrow/creating-hybrid-image-file-from-compiled-linux-kernel-and-initramfs-with-grub-c7599895b742)
cp ./grub.cfg /mnt/boot/grub/

ls -R /mnt/boot/efi
ls -R /boot/efi

umount /dev/nbd0p1
umount /dev/nbd0p2
qemu-nbd -d /dev/nbd0
sleep 1
modprobe --remove nbd

ls /mnt

nc -zv host.docker.internal 5901
# https://unix.stackexchange.com/questions/799975/qemu-efi-stub-error-failed-to-decompress-kernel
qemu-system-x86_64 -m 8G -enable-kvm -bios /usr/share/qemu/OVMF.fd -drive format=qcow2,file=disk.img -vnc 0.0.0.0:0

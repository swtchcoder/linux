#!/bin/sh
set -e
readonly THREADS=10
readonly LIMINE_VERSION="11.x"
readonly LINUX_VERSION="7.0"
readonly TOYBOX_VERSION="0.8.9"
readonly OKSH_VERSION="7.8"

rm -rf iso linux.iso initramfs
mkdir -p iso/boot
mkdir -p iso/EFI/BOOT

if [ ! -d "limine" ]; then
	git clone \
		--branch=v$LIMINE_VERSION-binary \
		--depth=1 \
		https://github.com/Limine-Bootloader/Limine.git \
		limine
fi

if [ ! -d "linux" ]; then
	readonly LINUX_MAJOR=${LINUX_VERSION%%.*}
	wget \
		-O linux.tar.xz \
		https://cdn.kernel.org/pub/linux/kernel/v$LINUX_MAJOR.x/linux-$LINUX_VERSION.tar.xz
	tar xf linux.tar.xz
	rm linux.tar.xz
	mv linux-$LINUX_VERSION "linux"
fi

if [ ! -d "toybox" ]; then
	wget \
		-O toybox.tar.gz \
		https://landley.net/toybox/downloads/toybox-$TOYBOX_VERSION.tar.gz
	tar -xf toybox.tar.gz
	rm toybox.tar.gz
	mv toybox-$TOYBOX_VERSION toybox
fi

if [ ! -d "oksh" ]; then
	wget \
		-O oksh.tar.xz \
		https://github.com/ibara/oksh/releases/download/oksh-$OKSH_VERSION/oksh-$OKSH_VERSION.tar.gz
	tar xf oksh.tar.xz
	rm oksh.tar.xz
	mv oksh-$OKSH_VERSION oksh
fi

make -C limine -j $THREADS
cp limine/BOOTX64.EFI iso/EFI/BOOT
cp limine/limine-bios.sys iso/boot/
cp limine/limine-bios-cd.bin iso/boot/
cp limine/limine-uefi-cd.bin iso/boot/
cp limine.conf iso/boot/

make -C linux bzImage -j $THREADS
cp linux/arch/x86/boot/bzImage iso/boot/

mkdir -p initramfs/

export CFLAGS="-Os -U_FORTIFY_SOURCE -static"
export PREFIX=../initramfs
make -C toybox defconfig
make -C toybox -j$THREADS
make -C toybox install

if [ ! -f oksh/Makefile ]; then
	export CFLAGS="-std=c99 -Os -pipe -Wall -Wextra -fno-pie -fno-PIE"
	export LDFLAGS="-static -no-pie -s"
	cd oksh
	./configure --no-thanks
	cd ..
fi
make -C oksh -j$THREADS
cp oksh/oksh initramfs/bin/
cd initramfs/bin
ln -s oksh sh
cd ../../

cp init initramfs/

cd initramfs
find | cpio -o -H newc > ../iso/boot/init.cpio
cd ..

xorriso -as mkisofs \
	-b boot/limine-bios-cd.bin \
	-no-emul-boot \
	-boot-load-size 4 \
	-boot-info-table \
	--efi-boot boot/limine-uefi-cd.bin \
	-no-emul-boot \
	-o linux.iso \
	iso

limine/limine bios-install linux.iso

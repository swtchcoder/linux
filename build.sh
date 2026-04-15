#!/bin/sh
set -e
readonly THREADS=10
readonly LIMINE_VERSION="11.x"
readonly LINUX_VERSION="7.0"

rm -rf iso linux.iso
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

make -C limine -j $THREADS
cp limine/BOOTX64.EFI iso/EFI/BOOT
cp limine/limine-bios.sys iso/boot/
cp limine/limine-bios-cd.bin iso/boot/
cp limine/limine-uefi-cd.bin iso/boot/
cp limine.conf iso/boot/

make -C linux bzImage -j $THREADS
cp linux/arch/x86/boot/bzImage iso/boot/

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

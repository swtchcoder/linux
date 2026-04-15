#!/bin/sh
set -e
readonly THREADS=10
readonly LIMINE_VERSION="11.x"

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

make -C limine -j $THREADS
cp limine/BOOTX64.EFI iso/EFI/BOOT
cp limine/limine-bios.sys iso/boot/
cp limine/limine-bios-cd.bin iso/boot/
cp limine/limine-uefi-cd.bin iso/boot/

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

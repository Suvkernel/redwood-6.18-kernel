### AnyKernel3 Ramdisk Mod Script
## Suvkernel @SUVVER@ (@KVER@) for redwood, for ROMs already on the 6.18 kernel
## build.sh fills in @SUVVER@, @BUILD@, @KREL@, @KVER@ and @DATE@

### AnyKernel setup
properties() { '
kernel.string=Suvkernel @SUVVER@ (@KREL@ #@BUILD@) for redwood (6.18 ROMs) @DATE@
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=0
device.name1=redwood
device.name2=redwoodin
supported.versions=
supported.patchlevels=
'; }

BLOCK=boot;
IS_SLOT_DEVICE=1;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;
NO_BLOCK_DISPLAY=1;

. tools/ak3-core.sh;

REL=@KREL@;

ui_print " " "Suvkernel @SUVVER@ (@KREL@, build #@BUILD@)" "for redwood, @DATE@" " ";
ui_print "- Reading the current boot image";
dump_boot;

if ! grep -aq "Linux version 6\.18\." $SPLITIMG/kernel 2>/dev/null; then
  abort "! This ROM is not on the 6.18 kernel. Flash a 6.18 ROM first.";
fi;

# magiskboot takes an FDT-looking blob inside the Image for an appended dtb
# and would append it again after the new kernel; the dtb is in vendor_boot.
rm -f $SPLITIMG/kernel_dtb;

# HyperOS needs mi_disp, millet, metis/migt and low_lat_mem on top. Only add
# them when the ROM is HyperOS: its boot ramdisk already loads mi_disp, or its
# system says so. AOSP ROMs get the same ramdisk as without them.
HYPEROS=;
for f in $RAMDISK/lib/modules/*/modules.load; do
  grep -qx 'mi_disp.ko' "$f" 2>/dev/null && HYPEROS=1;
done;
for f in /system/build.prop /system_root/system/build.prop /system/system/build.prop /product/etc/build.prop /system_ext/etc/build.prop; do
  grep -q '^ro.mi.os.version.name=' "$f" 2>/dev/null && HYPEROS=1;
done;

if [ "$HYPEROS" ]; then
  ui_print "- ROM: HyperOS";
else
  ui_print "- ROM: AOSP";
fi;

# Every Suvkernel version used to leave its module folder behind, about 70 MB
# each in the ramdisk, until the boot partition would run out of space. Only
# the running kernel's folder is used, so drop the older Suvkernel ones. The
# ROM's own folders are left alone. This runs after the HyperOS check, which
# reads them.
for d in $RAMDISK/lib/modules/*-Suvkernel; do
  [ -d "$d" ] || continue;
  [ "${d##*/}" = "$REL" ] && continue;
  ui_print "- Removing old modules: ${d##*/}";
  rm -rf "$d";
done;

ui_print "- Installing $REL modules into the boot ramdisk";
rm -rf $RAMDISK/lib/modules/$REL;
mkdir -p $RAMDISK/lib/modules/$REL;
cp -f $AKHOME/modules618/* $RAMDISK/lib/modules/$REL/;
if [ "$HYPEROS" ]; then
  ui_print "- HyperOS: adding its modules";
  for m in $(cat $AKHOME/modules618-hyperos/modules.load); do
    cp -f $AKHOME/modules618-hyperos/$m $RAMDISK/lib/modules/$REL/;
    echo $m >> $RAMDISK/lib/modules/$REL/modules.load;
  done;
  for f in modules.dep modules.alias modules.softdep; do
    cp -f $AKHOME/modules618-hyperos/$f $RAMDISK/lib/modules/$REL/;
  done;
fi;
chmod 755 $RAMDISK/lib $RAMDISK/lib/modules $RAMDISK/lib/modules/$REL;
chmod 644 $RAMDISK/lib/modules/$REL/*;

ui_print "- Writing the kernel to boot";
repack_ramdisk;
flash_boot;

ui_print "- Writing dtbo";
flash_generic dtbo;

ui_print " " "Done. Root (KernelSU/Magisk) in this boot is kept.";

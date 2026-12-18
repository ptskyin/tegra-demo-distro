SUMMARY = "Tools for managing UEFI Secure Boot variables (userspace only)"
DESCRIPTION = "efi-readvar, efi-updatevar, cert-to-efi-sig-list, sign-efi-sig-list and friends. \
The EFI applications (KeyTool.efi and so on) are not built."
HOMEPAGE = "https://git.kernel.org/pub/scm/linux/kernel/git/jejb/efitools.git"
LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://COPYING;md5=e28f66b16cb46be47b20a4cdfe6e99a1"

SRC_URI = "git://git.kernel.org/pub/scm/linux/kernel/git/jejb/efitools.git;protocol=https;branch=master"
SRCREV = "b988d20a7f8373cf19c30d5c9c459f3e87f28da2"
PV = "1.9.2+git"

DEPENDS = "openssl gnu-efi"

# only the userspace tools; the .efi applications need gnu-efi and signing keys
USERSPACE_BINS = "cert-to-efi-sig-list sig-list-to-certs sign-efi-sig-list \
    hash-to-efi-sig-list efi-readvar efi-updatevar cert-to-efi-hash-list flash-var"

# the Makefile reads the host architecture with uname -m, so pass the target's
EFI_ARCH = "aarch64"

# - INCDIR: the Makefile hard-codes the host /usr/include/efi; point it at the gnu-efi headers in the sysroot
# - -Wno-error=deprecated-declarations: the 2020 sources use OpenSSL APIs that OpenSSL 3 marks deprecated
# - -D_GNU_SOURCE: strptime() is otherwise undeclared, which current gcc rejects
# - -DOPENSSL_ENGINE_STUBS: OpenSSL 3 removed the ENGINE API. efitools only uses it to sign with a hardware key
#   (--engine option), so that option will not work; everything else is unaffected
# - ${DEBUG_PREFIX_MAP} and -Wl,--hash-style=gnu: the Makefile replaces CFLAGS and LDFLAGS wholesale (they are
#   written for the EFI applications), so the build's own flags never arrive; these two keep the QA checks passing
EXTRA_OEMAKE = "ARCH=${EFI_ARCH} \
    CC='${CC} -Wno-error=deprecated-declarations -D_GNU_SOURCE -DOPENSSL_ENGINE_STUBS ${DEBUG_PREFIX_MAP} -Wl,--hash-style=gnu' LD='${LD}' AR='${AR}' \
    INCDIR='-I$(TOPDIR)include/ -I${STAGING_INCDIR}/efi -I${STAGING_INCDIR}/efi/${EFI_ARCH} -I${STAGING_INCDIR}/efi/protocol'"

do_compile() {
    oe_runmake ${USERSPACE_BINS}
}

do_install() {
    install -d ${D}${bindir}
    for b in ${USERSPACE_BINS}; do
        install -m 0755 $b ${D}${bindir}/$b
    done
}

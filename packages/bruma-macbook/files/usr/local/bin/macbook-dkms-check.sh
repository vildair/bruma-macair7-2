#!/bin/sh
# macbook-dkms-check: generado por macbook-air-arch-setup.
# Comprueba que cada kernel instalado tiene los módulos DKMS del MacBook.
missing=0
for kdir in /usr/lib/modules/*/; do
    [ -f "${kdir}pkgbase" ] || continue
    k="$(basename "$kdir")"
    for pair in broadcom-wl:wl facetimehd:facetimehd; do
        src="${pair%%:*}"; mod="${pair#*:}"
        ls -d /usr/src/"$src"-* >/dev/null 2>&1 || continue
        if ! find "$kdir" -name "$mod.ko*" -print -quit 2>/dev/null | grep -q .; then
            echo "==> AVISO: el kernel $k ($(cat "${kdir}pkgbase")) no tiene $mod.ko"
            echo "    Revisa: dkms status; sudo dkms autoinstall -k $k"
            missing=1
        fi
    done
done
[ "$missing" -eq 0 ] && echo "  módulos DKMS del MacBook (wl/facetimehd) presentes en todos los kernels"
exit 0

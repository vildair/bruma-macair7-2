# bruma-mac

Ajustes para que un **MacBook Air de 13" de 2015 (MacBookAir7,2)** funcione
bien con **CachyOS** (o Arch), empaquetados para pacman. Parte del script
`macbook-air-arch-setup`, que va incluido.

> Estado: en desarrollo. El paquete es un borrador sin construir. Solo se ha
> probado en un MacBookAir7,2.

## Qué lleva

- WiFi BCM4360 (`wl`), cámara FaceTime HD (`facetimehd`) y ventilador (`mbpfan`).
- Teclas Fn, tapa y UPower.
- i915 (FBC + IPS), `intel_pstate` y perfil de energía según el cargador.
- Ahorro de energía para llegar a Package C6/C7: ASPM, L1 de la cámara,
  Thunderbolt apagado, sin LTR, trackpad dormido y Noctalia en pausa con la
  pantalla apagada.
- Suspensión e hibernación: al cerrar la tapa suspende y, tras una hora con
  batería, hiberna. Antes de hibernar descarga `wl` y `facetimehd`.
- Aviso de pacman si `wl` o `facetimehd` no compilan para un kernel.

## Estructura

| Ruta | Contenido |
|---|---|
| `packages/bruma-macbook/` | PKGBUILD y `files/`, los ficheros que instala |
| `packages/aur.tsv` | Paquetes de AUR que necesita (mbpfan, facetimehd), a un commit fijo |
| `tools/macbook-files.sh` | Genera `files/` a partir de `macbook-air-arch-setup` |
| `tools/setup-wsl.ps1` | Prepara Arch en WSL2 para construir desde Windows |

## Instalación (pendiente)

El paquete no lo hace todo: falta un paso de instalación que

1. compile los paquetes de `packages/aur.tsv` y `bruma-macbook`;
2. añada a la línea de arranque `intel_pstate=active pcie_aspm=force
   pcie_aspm.policy=powersave`;
3. cree el subvolumen `@swap` con un swapfile del tamaño de la RAM y añada
   `resume=` y `resume_offset=` a la línea de arranque (con confirmación);
4. active los servicios con `systemctl preset` (ver
   `files/usr/lib/systemd/system-preset/`), más `btrfs-scrub@-.timer`;
5. ponga `vm.swappiness=180` en una copia de `30-zram.rules` de
   `cachyos-settings` en `/etc/udev/rules.d`.

Antes hay que comprobar en el MacBook qué deja un CachyOS recién instalado
(gestor de arranque, subvolúmenes y snapper).

## Construir

En un Arch o CachyOS (o en Arch dentro de WSL2):

```sh
cd packages/bruma-macbook && makepkg
```

## Licencia

GPL-3.0-only (ver [`LICENSE`](LICENSE)). El firmware de la cámara FaceTime HD
(`facetimehd-firmware`) se extrae de un driver de Apple al construir el
paquete en el equipo: no está en este repositorio y no se puede
redistribuir.

# Credits and attribution

This is the Samsung Galaxy A07 4G (SM-A075F) port of the `overclock_mt6789`
KernelSU module. It builds on code from the projects listed below. The module
and its packaging scripts are distributed under GPL-2.0; see [`LICENSE`](LICENSE).

## Original module

**Anomali1304** — original `overclock_mt6789` out-of-tree GPU/CPU overclock
module for MediaTek MT6789 (Helio G99), originally built for the Xiaomi POCO M5
(`rock`) on Linux 5.10.

- Source: <https://github.com/Anomali1304/Overclock_MT6789>
- License: GPL-2.0
- Copyright: Anomali1304 and contributors

The GPU OPP-table and CPU `cpufreq-hw` LUT approach, parameter design, and the
original 5.10 implementation come from this project.

## 6.12 port and KernelSU packaging

**mylove90** — Linux 6.12 port of the module, device verification against
Samsung's SM-A155F kernel source, KernelSU module packaging, `kopatch`, and the
original WebUI.

- Source: <https://github.com/mylove90/UltraLemon> (branch `v6.12`)
- License: GPL-2.0

This port keeps the upstream packaging structure and adapts it for the A07.

## A07 (SM-A075F) port

**f0xs1x-src** — Samsung Galaxy A07 4G port.

- Telegram: [@f0xs1xsrc](https://t.me/f0xs1xsrc)
- GitHub: [f0xs1x-src](https://github.com/f0xs1x-src/oc_mt6789_a075)
- Contributions:
  - `SM-A075*` / One UI 9 device gate
  - A07 kernel CRC profile and the three `extra_crcs.map` overrides
  - `vermagic` rewriting in `kopatch` for a cross-model `.ko`
  - A07 default GPU/CPU profile
  - WebUI CPU sysfs parameter-name fix and A07 labels/defaults
  - on-device install, load, realtime-apply, and stability testing

## Vendor and platform components

- **Samsung** — Galaxy A07 kernel, vendor modules, and GPLv2 kernel source.
  Kernel source: [Samsung Open Source Release Center — SM-A075F](https://opensource.samsung.com/uploadSearch?searchValue=SM-A075F).
- **MediaTek** — MT6789 / Helio G99 platform drivers (`gpufreq`, GED,
  `cpufreq-hw`, MFGPLL).
- **KernelSU** — module framework and WebUI host.
- **Android / AOSP** — toolchain, kernel build system, and GKI manifest used by
  the CI workflow.

## Upstream license notice

The upstream repository includes this notice:

> This project builds and packages Linux kernel sources and out-of-tree kernel
> modules, which are themselves licensed GPL-2.0. The build scripts, stage
> definitions, and CI configuration in this repository are likewise distributed
> under the terms of the GNU General Public License, version 2, as published by
> the Free Software Foundation.
>
> The full license text is available at:
> <https://www.gnu.org/licenses/old-licenses/gpl-2.0.html>
>
> Individual components (the kernel source pulled by `stages/10-download.sh`,
> KernelSU / KernelSU-Next / ReSukiSU, SUSFS, vendor MediaTek modules) retain
> their own upstream licenses — see each project's own repository for details.

This repository ships the full GPL-2.0 text in [`LICENSE`](LICENSE) instead of
only the notice above.

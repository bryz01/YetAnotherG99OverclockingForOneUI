# Catatan teknis SM-A075F

Catatan hasil uji dan temuan di Galaxy A07 4G. Cara pakai ada di `README.md`.

## HP uji

- Model `SM-A075F`, One UI `90000` (major 9)
- Kernel `6.12.69-android16-6-abA075FXXU7DZJ5-4k`
- SoC MT6789 (Helio G99), 6x A55 + 2x A76
- CPU stock: little 2000000 kHz, big 2200000 kHz
- GPU working table: 38 OPP, stock teratas 1003000 kHz @ 76250
- GPU signed table: 45 OPP, teratas 1100000 kHz @ 80000
- Root: KernelSU lewat temproot, `/data/adb/ksu/bin/ksud`

## Hal yang berbeda dari modul asal

1. **Vermagic.** `.ko` dibuild untuk satu kernel, sedangkan `insmod` menolak
   modul yang `vermagic`-nya tidak sama dengan `uname -r`, walaupun CRC sudah
   benar. `bin/kopatch` menulis ulang string `vermagic=` di `.modinfo` memakai
   `uname -r` (opsi `--vermagic RELEASE` dan `--no-vermagic`).
2. **Voltase GPU per chip.** Tabel signed vendor: `1100000 kHz @ 90000` dan
   `1003000 kHz @ 85625`. Tabel working HP ini `1003000 @ 76250`, jadi margin
   AVS chip = 9375 raw. `gpu_auto_volt.sh` memakai `90000 - 9375 = 80625` sebagai
   basis 1.1 GHz, lalu menambah 5000 raw per 100 MHz di atasnya. Angka ini hasil
   untuk chip uji, bukan konstanta.
3. **CRC kprobe.** `register_kprobe`, `register_kretprobe`, `unregister_kprobe`
   dan `unregister_kretprobe` kebetulan ada di `hperf.ko`, jadi bisa dipanen
   otomatis. `extra_crcs.map` hanya berisi tiga simbol yang tidak ada di `.ko`
   vendor mana pun: `platform_bus_type`, `device_match_name`, `bus_find_device`.
4. **CPU LUT terbaca benar.** `cpu_lut_table` menunjukkan `nr_opp=24` (little)
   dan `16` (big), semua `OK`. Struct `mediatek_cpufreq_hw` cocok dengan yang
   dipakai modul. Representative CPU terdeteksi `0` dan `6`.

## GPU

Model voltase (dihitung `gpu_auto_volt.sh`):

```text
base = signed_1.1GHz - margin
V(target) = base + 5000 raw per 100 MHz di atas 1.1 GHz
```

Margin diukur di tiga OPP teratas terhadap tabel signed dan diambil yang
terkecil. Kalau tabel working chip naik lebih curam dari 50 mV per 100 MHz,
kemiringan itu yang dipakai (maksimal 75 mV). Anchor stock dibaca sekali saat
tabel masih stock dan disimpan di `gpu_stock_anchor` / `gpu_stock_table`.

Hasil di HP uji:

| Clock | Voltase | Hasil |
|---|---|---|
| 1.1 GHz | 80625 | stabil |
| 1.2 GHz | 85625 | stabil, 60 s WebGL (diuji di 85000) |
| 1.3 GHz | 90625 | stabil, 30 s WebGL (diuji di 90000) |
| 1.4 GHz | 95625 | stabil, 60 s WebGL, `vgpu=956250`, AP 46.5 -> 49.9 C |
| 1.5 GHz | 100000 | 20 s WebGL, tanpa fault |
| 1.6 GHz | 100000 | 20 s WebGL, tanpa fault |
| 1.65 GHz | 100000 | 20 s WebGL, tanpa fault |
| 1.7 GHz | 100000 | sampai 1.7 GHz, lalu Mali job fault `0x4002` dan GPU reset |

Model linear butuh 100625 untuk 1.5 GHz, jadi 1.5 sampai 1.6 GHz di-clamp ke
batas keras driver, 100000 raw (`VGPU_MAX_VOLT`). Regulator `vgpu`/`vsram_gpu`
sebenarnya mendukung sampai 1293750 uV, tetapi menaikkan batas itu butuh
rebuild atau patch driver GPU. Chrome tetap hidup setelah reset 1.7 GHz, tetapi
clock itu tidak dijadikan preset.

### Cek voltase langsung

- Idle (OPP 37): `390000 kHz`, raw `57500/75000`, regulator terbaca
  `vgpu=575000 uV`, `vsram_gpu=750000 uV`.
- OPP 0 dipaksa sementara lewat GED `custom_boost_gpu_freq=0`:
  `Freq 1100000, Volt 80000, Vsram 80000`, regulator `vgpu=800000 uV`,
  `vsram_gpu=800000 uV`.
- Setelah tes `custom_boost_gpu_freq` dikembalikan ke `37`.

Jadi satuan raw = 10 uV (80000 = 800 mV) dan regulator memang mengeluarkan
tegangan itu saat OPP 0 aktif. Saat idle GPU tetap di 390 MHz / 575 mV.

## CPU

`apply_oc.sh` membulatkan target ke bawah ke 100 MHz dan bergerak satu step
100 MHz, naik maupun turun. Di mode `CPU_VOLT_AUTO=1` setiap step ditulis
dengan voltage writer aktif: modul menulis clock step itu dan voltase turunannya
dalam satu update LUT row 0, lalu writer dimatikan lagi. Voltase little
diturunkan dari baris 1 dan 3 LUT chip; big di-pin ke 77500 (stock).

| Profil | LUT / rail | Hasil |
|---|---|---|
| 2.3 little / 2.5 big | 91250 (912.5 mV) / 77500 (762.5 mV) | 60 s all-core, bertahan sampai AP ~50 C |
| 2.4 little / 2.5 big | 93750 (937.5 mV) / 77500 | 60 s all-core, bertahan sampai AP ~50 C |
| 2.4 / 2.5, soak 8 core 30 s | vproc11 = 937500 | thermal menurunkan ke 1.9/2.1 GHz di AP ~47 C, tanpa freeze |
| 2.5 little | 96875 (vproc11 = 968750) | sampai 2.5 GHz beberapa detik, lalu turun ke 1.9 GHz |
| 2.6 little (lompatan 2.0 -> 2.6, 6 step) | 99375 | sampai 2.6 GHz, cap 1.9 GHz yang sama, tanpa crash |
| 2.6 big | LUT big 77500 | hard reset |

Satu kali tulis voltase little menaikkan `vproc11` dari 825000 ke 912500 saat
beban dan bertahan di soak all-core 60 detik. `vproc12` (big) tetap 762500:
menulis field voltase LUT big tidak menggerakkan rail itu karena dikelola
EEM/MCUPM.

OPP teratas little (2.4 ke atas) berperilaku seperti boost OPP. Setelah
beberapa detik beban multi-core, hardware/EEM menurunkan cluster ke baris stock
1.9 GHz walaupun AP masih dingin (~42 C), sementara `scaling_max_freq` tetap di
nilai yang diminta. Ini cap yang halus, bukan crash. Thermal policy juga mulai
menurunkan cluster ke 1.9/2.1 GHz saat AP sudah hangat (sekitar 45 sampai
50 C, tergantung ambient dan beban sebelumnya).

Big 2.8 GHz tidak bisa: `MAX_OC_ABSOLUTE_KHZ` di `.ko` adalah `2704000`, jadi
target di atasnya ditolak `-ERANGE` sebelum menyentuh hardware. Menaikkannya
butuh rebuild, dan 2.6 GHz saja sudah hard reset.

## Yang belum tersedia

- Tidak ada `/dev/mem`, jadi tabel USRAM/EEM di `0x114400` tidak bisa dibaca
  atau ditulis dari userspace.
- Tidak ada interface EEM/phyvolt. Jalur voltase big yang sebenarnya belum
  ditemukan, jadi 2.7 GHz big dan 3 GHz belum bisa diuji dengan aman.

## Temproot

HP ini memakai temproot: KernelSU dimuat sementara, bukan dari boot image yang
dipatch permanen. Full reboot melepas root sampai temproot dijalankan lagi, dan
`service.sh` memuat modul serta menerapkan profil setelah root kembali. Untuk
restart tanpa melepas root:

```sh
su -c "/data/adb/ksud soft-reboot"
```

Modul kernel tidak di-unload saat soft reboot, jadi OC yang aktif tetap aktif.

## Peringatan

- Modul ini di-force-load dengan CRC ditulis ulang. Kalau kernel berubah,
  `service.sh` mem-patch ulang CRC dan vermagic otomatis.
- Jangan set `CPU_VOLT_WRITE_ENABLE=1`. Itu pernah merusak LUT row 0 sampai
  perlu power-off penuh.
- Kalau bootloop, modul berhenti mencoba setelah dua attempt. Buat file
  `disable` di folder modul lewat adb/KernelSU, atau hapus modulnya.

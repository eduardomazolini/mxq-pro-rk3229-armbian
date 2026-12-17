# Hardware da MXQ PRO 5G 4K (RK3229): dados do modelo

Levantado por ADB (Android, como root, só leitura) e pelo `dmesg` do Armbian. São dados de **uma unidade**; outras revisões desta caixa podem diferir.

| Item | Valor |
|---|---|
| SoC | Rockchip **RK3229**, 4 × Cortex-A7 (ARMv7 32 bits), 600/816/1008/1200 MHz |
| RAM | **1 GB reais** (o kernel mostra `1034240K`). O Android informa 4 GB: o valor está **falsificado** |
| Armazenamento | **NAND bruta** (Micron, `FLASH ID 2c 64 64 3c a5 08`, 8 GB, FTL 5.0.52 da Rockchip, `rknand`), **sem eMMC** |
| Slot SD | grande, no lado; é de onde o Armbian roda |
| Wi-Fi | **SSV6006C0**, SDIO `0x3030:0x3030`, dual band (ver [wifi-ssv6x5x.md](wifi-ssv6x5x.md)) |
| Cabo | `rockchip,rk322x-gmac`, **PHY interno**, RMII, **100 Mbit/s** full (teto do chip) |
| USB | 3 EHCI + 3 OHCI (host) + 1 DWC2 OTG (`30040000`, a única com modo dispositivo); **todos USB 2.0** |
| Vídeo | HDMI com imagem; GPU Mali-400 (`lima`), VPU `hantro`/`rkvdec`, RGA |
| IR | receptor ligado a `gpio_ir_recv` (`rc0`, NEC) |
| Serial | UART2, 115200 8N1 (console `ttyS2`) |
| Temperatura | ~74 °C parada, com a caixa fechada |

## RTC (HYM8563)

O DT do Android declara `rtc@51` (`rtc,hym8563`) no I2C0. No Armbian, com o I2C0 ligado por um overlay de teste, o driver `rtc-hym8563` responde `could not init device, -6` e o `i2cdetect` mostra **o barramento inteiro vazio**: o chip provavelmente não está soldado (o DT teria sido copiado de outra placa). Não se confirmou pela placa, só pelo barramento. Sem RTC, a hora vem do NTP.

## Android e NAND

Mapa das partições (`mtdparts`, em setores de 512 B): `uboot` 0x2000@0x2000, `trust` 0x4000@0x4000, `misc` 0x2000@0x8000, `baseparamer` 0x800@0xA000, `resource` 0x7800@0xA800, `kernel` 0x6000@0x12000, `boot` 0x6000@0x18000, `recovery` 0x10000@0x1E000, `backup`, `cache`, `metadata`, `kpanic`, `system` 0x600000@0x98000 (3 GiB), `userdata` (o resto).

Leitura por ADB: o `dd` do Android não aceita `bs=1M`; use `bs=1048576`.

# Wi-Fi SSV6006C (driver `ssv6x5x`) no Armbian `rk322x-box`, ARMv7

**Funciona** em kernel 6.18.68 (Armbian), 32 bits, com o porte [cdhigh/armbian_sv6256p](https://github.com/cdhigh/armbian_sv6256p) no commit `d0c7c5a`, **sem alterar o código**. Relato no projeto: [issue #9](https://github.com/cdhigh/armbian_sv6256p/issues/9). O porte é feito para ARM64; aqui roda em ARMv7.

O chip aparece como SDIO `0x3030:0x3030` e o driver imprime `CHIP ID: SSV6006C0`. O módulo `ssv6051` que o Armbian carrega **não serve** (trata o chip como SSV6051Q e dá `Unexpected register value`): bloqueie-o (`templates/blacklist-ssv6051.conf`).

## Medições (iperf3, TCP, 8 s, até um PC com fio)

| Enlace | caixa → PC | PC → caixa |
|---|---|---|
| 5 GHz (MCS 7, 40 MHz, ~-59 dBm) | 61,9 Mbit/s | 68,9 Mbit/s |
| 2,4 GHz (MCS 7, 72,2 Mbit/s, ~-43 dBm) | 41,6 Mbit/s | 41,7 Mbit/s |
| cabo (PHY de 100 Mbit, para comparar) | 93,9 Mbit/s | 94,1 Mbit/s |

Associação WPA2-PSK em 5 GHz e em 2,4 GHz, e também contra um AP que anuncia PMF opcional (`ieee80211w=1`). **Não testado:** SAE/WPA3, modo AP, Bluetooth, suspensão, estabilidade de longa duração.

## Compilar sem compilador na caixa (no PC, x86_64 Debian 13)

1. Na caixa: `apt-get download linux-headers-current-rockchip`; no PC: `dpkg -x` e `apt install gcc-arm-linux-gnueabihf bison libssl-dev libelf-dev`.
2. Os utilitários do pacote são binários ARM: apague os ELF ARM de `scripts/` e `tools/` e rode `make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- HOSTCC=gcc modules_prepare`.
3. O pacote não traz `arch/arm/tools/syscall.tbl` nem os `syscall*.sh`: baixe do `git.kernel.org`, na tag da versão do kernel.
4. **vermagic:** o módulo sai com `6.18.68`, mas o kernel é `6.18.68-current-rockchip` (o Armbian passa `LOCALVERSION` na compilação, não no `.config`). Crie `localversion-armbian` com `-current-rockchip` na raiz dos headers. Confira com `modinfo -F vermagic ssv6x5x.ko`.
5. `make ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- HOSTCC=gcc KSRC=<headers>` no repositório do driver (apague `*.o`, `*.ko` e `.*.cmd` antes de refazer).

Instalar: copiar o `.ko` para `/lib/modules/$(uname -r)/kernel/drivers/net/wireless/ssv6256p/`, `depmod -a`, **reiniciar**.

## Pegadinha

Trocar o driver ao vivo (`rmmod ssv6051` seguido de `modprobe ssv6x5x`) deixou o kernel em mau estado: Oops ao ler `/proc/modules`, `modprobe crypto-ccm` preso em estado D e `key addition failed` no `wpa_supplicant`. Depois de reiniciar com o `ssv6051` bloqueado, nada disso aconteceu. Pode não ter relação com o driver novo.

O arquivo de rede de exemplo está em [`templates/netplan-eth0-wifi-rotas-por-origem.yaml`](../templates/netplan-eth0-wifi-rotas-por-origem.yaml), com uma tabela de rotas por interface para medir cada enlace separado.

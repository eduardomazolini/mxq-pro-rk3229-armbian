#!/bin/bash
# Compila no PC (compilação cruzada) o driver Wi-Fi ssv6x5x para o kernel que JÁ ESTÁ instalado num cartão do
# Armbian rk322x-box, e grava o .ko no próprio cartão. Serve para depois de cada atualização de kernel.
#
# Uso:
#   compilar-driver-no-cartao.sh --particao /dev/sdb1          # monta o cartão (sudo), compila e instala
#   compilar-driver-no-cartao.sh --raiz /mnt/cartao            # cartão já montado (precisa de escrita: sudo)
#   opções: --headers-deb ARQ.deb   cabeçalhos do kernel, se o cartão não tiver /usr/src/linux-headers-*
#           --driver-dir PASTA      fonte do driver já baixada (padrão: clona cdhigh/armbian_sv6256p)
#           --commit HASH           commit do driver (padrão: d0c7c5a, o testado)
#           --sem-blacklist         não cria o blacklist do ssv6051 (o rk322x-config NÃO o faz no kernel current)
#           --so-compilar           compila e confere, mas não grava nada no cartão
#
# Precisa no PC (Debian): gcc-arm-linux-gnueabihf bison flex bc libssl-dev libelf-dev make git file curl kmod
# Termina com erro claro se o kernel do cartão não bater com o .ko (arquitetura ou vermagic).
set -euo pipefail
PATH="$PATH:/sbin:/usr/sbin"   # depmod fica em /sbin

COMMIT=d0c7c5a; BLACKLIST=1; SO_COMPILAR=0; PART=""; RAIZ=""; HDEB=""; DRV=""
while [ $# -gt 0 ]; do case "$1" in
  --particao) PART=$2; shift 2;; --raiz) RAIZ=$2; shift 2;; --headers-deb) HDEB=$2; shift 2;;
  --driver-dir) DRV=$2; shift 2;; --commit) COMMIT=$2; shift 2;;
  --sem-blacklist) BLACKLIST=0; shift;; --so-compilar) SO_COMPILAR=1; shift;;
  -h|--help) sed -n 2,17p "$0"; exit 0;; *) echo "opção desconhecida: $1"; exit 2;; esac; done
[ -n "$PART$RAIZ" ] || { sed -n 2,17p "$0"; exit 2; }
for c in arm-linux-gnueabihf-gcc bison flex bc make git file curl depmod; do
  command -v $c >/dev/null || { echo "falta '$c' no PC (apt install gcc-arm-linux-gnueabihf bison flex bc libssl-dev libelf-dev make git file curl kmod)"; exit 1; }; done

SUDO=""; [ "$(id -u)" -eq 0 ] || SUDO="sudo"
TMP=$(mktemp -d /tmp/ssv-cartao.XXXXXX); MNT=""
limpar() { [ -n "$MNT" ] && $SUDO umount "$MNT" 2>/dev/null || true; rm -rf "$TMP"; }
trap limpar EXIT

if [ -n "$PART" ]; then
  [ -b "$PART" ] || { echo "$PART não é dispositivo de bloco"; exit 1; }
  MNT="$TMP/cartao"; mkdir "$MNT"; $SUDO mount "$PART" "$MNT"; RAIZ="$MNT"
fi
[ -d "$RAIZ/lib/modules" ] || { echo "$RAIZ não parece a raiz de um Linux (sem lib/modules)"; exit 1; }

# 1) kernel instalado no cartão (o mais novo da família current-rockchip, a menos que só haja um)
REL=$(ls "$RAIZ/lib/modules" | grep -E '^[0-9]+\.[0-9]+\.[0-9]+.*-rockchip$' | sort -V | tail -1)
[ -n "$REL" ] || { echo "nenhum kernel *-rockchip em $RAIZ/lib/modules"; exit 1; }
BASE=${REL%%-*}; LOCAL=-${REL#*-}
echo ">> kernel do cartão: $REL (base $BASE, localversion $LOCAL)"
ls "$RAIZ/lib/modules" | sed 's/^/   presente: /'

# 2) cabeçalhos do kernel: do cartão ou de um .deb
HDR="$TMP/headers"
if [ -n "$HDEB" ]; then
  mkdir "$TMP/deb"; dpkg -x "$HDEB" "$TMP/deb"; cp -a "$TMP/deb/usr/src/linux-headers-$REL" "$HDR" \
    || { echo "o .deb não traz usr/src/linux-headers-$REL"; exit 1; }
elif [ -d "$RAIZ/usr/src/linux-headers-$REL" ]; then
  cp -a "$RAIZ/usr/src/linux-headers-$REL" "$HDR"
else
  echo "O cartão não tem /usr/src/linux-headers-$REL. Opções: instalar 'linux-headers-current-rockchip' na caixa"
  echo "(apt) e repetir, ou baixar o .deb dessa versão e usar --headers-deb. Sem os cabeçalhos exatos não há como compilar."; exit 1
fi
echo ">> cabeçalhos copiados ($(du -sh "$HDR" | cut -f1))"

# 3) ferramentas de build do pacote são binários ARM: apagar e refazer no PC
find "$HDR/scripts" "$HDR/tools" -type f -exec sh -c 'file -b "$1" | grep -q "ELF 32-bit.*ARM" && rm -f "$1"' _ {} \; 2>/dev/null || true
# arquivos que o pacote de cabeçalhos do Armbian não traz (pegadinha 3 das notas)
for f in arch/arm/tools/syscall.tbl arch/arm/tools/syscallnr.sh arch/arm/tools/syscallhdr.sh arch/arm/tools/gen-mach-types \
         scripts/syscallhdr.sh scripts/syscalltbl.sh; do
  [ -s "$HDR/$f" ] && continue
  mkdir -p "$HDR/$(dirname $f)"
  if curl -fsS -o "$HDR/$f" "https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git/plain/$f?h=v$BASE"; then
    chmod +x "$HDR/$f" 2>/dev/null; echo "   baixado do kernel.org (v$BASE): $f"
  else rm -f "$HDR/$f"; fi
done
# vermagic: o sufixo -current-rockchip vem do LOCALVERSION de compilação, não do .config (pegadinha 4)
printf '%s' "$LOCAL" > "$HDR/localversion-armbian"
echo ">> modules_prepare (cruzado)"
make -C "$HDR" ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- HOSTCC=gcc -j"$(nproc)" modules_prepare >"$TMP/prepare.log" 2>&1 \
  || { tail -25 "$TMP/prepare.log"; echo "modules_prepare falhou (log acima)"; exit 1; }

# 4) fonte do driver e compilação
if [ -z "$DRV" ]; then
  DRV="$TMP/driver"; git clone -q https://github.com/cdhigh/armbian_sv6256p "$DRV"; git -C "$DRV" checkout -q "$COMMIT"
fi
echo ">> driver: $(git -C "$DRV" rev-parse --short HEAD 2>/dev/null || echo 'pasta local')"
find "$DRV" \( -name '*.o' -o -name '*.ko' -o -name '.*.cmd' \) -delete 2>/dev/null || true
make -C "$DRV" ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- KSRC="$HDR" -j"$(nproc)" >"$TMP/build.log" 2>&1 \
  || { tail -30 "$TMP/build.log"; echo "compilação do driver falhou (log acima)"; exit 1; }
KO=$(find "$DRV" -name ssv6x5x.ko | head -1); [ -n "$KO" ] || { echo "ssv6x5x.ko não foi gerado"; exit 1; }

# 5) conferências que evitam um módulo que o kernel recusa
VM=$(modinfo -F vermagic "$KO"); ARQ=$(file -b "$KO")
echo ">> vermagic do módulo: $VM"; echo ">> $ARQ" | cut -c1-110
case "$VM" in "$REL "*) ;; *) echo "ERRO: o vermagic ($VM) não começa com '$REL': o modprobe vai recusar."; exit 1;; esac
echo "$ARQ" | grep -q "ARM" || { echo "ERRO: o módulo não é ARM"; exit 1; }
echo "$ARQ" | grep -q "32-bit" || { echo "ERRO: o módulo não é de 32 bits"; exit 1; }
echo "OK: módulo compatível com $REL ($(sha256sum "$KO" | cut -c1-16)…)"
[ $SO_COMPILAR -eq 1 ] && { cp "$KO" "./ssv6x5x-$REL.ko"; echo "(--so-compilar) copiado para ./ssv6x5x-$REL.ko"; exit 0; }

# 6) gravar no cartão
DEST="$RAIZ/lib/modules/$REL/updates"
$SUDO mkdir -p "$DEST"; $SUDO install -m 644 "$KO" "$DEST/ssv6x5x.ko"
for f in ssv6x5x-wifi.cfg ssv6x5x-sw.bin; do
  [ -f "$RAIZ/lib/firmware/$f" ] || { [ -f "$DRV/$f" ] && $SUDO install -m 644 "$DRV/$f" "$RAIZ/lib/firmware/$f" && echo ">> firmware $f copiado"; }
done
if [ $BLACKLIST -eq 1 ]; then
  echo "blacklist ssv6051" | $SUDO tee "$RAIZ/etc/modprobe.d/blacklist-ssv6051.conf" >/dev/null
  echo ">> blacklist do ssv6051 gravado (o rk322x-config não faz isso no kernel current)"
fi
$SUDO depmod -b "$RAIZ" "$REL"
$SUDO sh -c "printf 'ssv6x5x compilado no PC em %s para %s (driver %s)\n' \"\$(date -Is)\" '$REL' '$(git -C "$DRV" rev-parse --short HEAD 2>/dev/null)' > '$RAIZ/root/ssv6x5x-compilado.txt'"
grep -c ssv6x5x "$RAIZ/lib/modules/$REL/modules.dep" | sed 's/^/>> linhas ssv6x5x no modules.dep: /'
echo "PRONTO: devolva o cartão à caixa e reinicie (não use rmmod/modprobe ao vivo)."

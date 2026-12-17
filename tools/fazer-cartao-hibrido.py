#!/usr/bin/env python3
"""Transforma a imagem ORIGINAL do Armbian `rk322x-box` em imagem HÍBRIDA para TV box RK322x só com NAND.

Por quê: nessas caixas o loader de fábrica fica na NAND e a imagem oficial sozinha não sobe pelo cartão (o
procedimento oficial é "Erase flash" ou "Install Jump Start" do Multitool, que GRAVAM na NAND). O contorno aqui
não toca na NAND: os 32768 primeiros setores vêm do Multitool (idbloader, LOADER e TOS no formato Rockchip) e a
raiz ext4 vem do Armbian, deslocada para o setor 32768, com o mesmo UUID (o `rootdev=UUID` continua valendo).

Uso (não precisa de root; aceita .img ou .img.xz):
    fazer-cartao-hibrido.py multitool.img.xz Armbian_..._rk322x-box_....img.xz saida.img
    fazer-cartao-hibrido.py multitool.img.xz Armbian_....img.xz saida.img --gravar /dev/sdX   (pede confirmação)

Confere: Multitool com MBR e partições; Armbian com a partição 1 ext4 no setor 8192; espaço no destino.
Depois de gravar, para SSH/senha/MAC use os modelos de `templates/` montando a partição 1 (setor 32768).
"""
import argparse, hashlib, lzma, os, shutil, struct, sys

INI = 32768          # setor onde passa a começar a raiz do Armbian
SETOR = 512


def abrir(caminho):
    return lzma.open(caminho, "rb") if caminho.endswith(".xz") else open(caminho, "rb")


def mbr_ok(mbr, nome):
    if mbr[510:512] != b"\x55\xaa":
        sys.exit(f"{nome}: sem assinatura de MBR (55AA)")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("multitool"); ap.add_argument("armbian"); ap.add_argument("saida")
    ap.add_argument("--gravar", metavar="/dev/sdX", help="grava a saída neste dispositivo inteiro (apaga tudo nele)")
    a = ap.parse_args()

    # --- Multitool: só os 32768 primeiros setores
    with abrir(a.multitool) as m:
        cab = m.read(INI * SETOR)
    if len(cab) < INI * SETOR:
        sys.exit("Multitool menor que 16 MiB: arquivo errado ou truncado")
    mbr_ok(cab[:512], "Multitool")
    # o idbloader fica no setor 64 (cabeçalho RKNS/RK32); o LOADER no 16384 e o TOS no 24576
    if cab[16384 * SETOR:16384 * SETOR + 4] != b"LDR " and cab[16384 * SETOR:16384 * SETOR + 4] != b"LOAD":
        print("aviso: não achei a marca 'LDR '/'LOAD' no setor 16384 do Multitool (versão diferente?)", file=sys.stderr)

    # --- Armbian: MBR e partição 1
    arm = abrir(a.armbian)
    mbr = bytearray(arm.read(512)); mbr_ok(mbr, "Armbian")
    e = mbr[446:462]
    ini0, tam = struct.unpack("<II", e[8:16])
    if ini0 != 8192:
        sys.exit(f"Armbian: a partição 1 começa no setor {ini0}, esperado 8192 (imagem diferente da testada)")
    # procura o superbloco ext4 (magic 0xEF53 no deslocamento 1080 da partição)
    # relê o fluxo do começo (um .xz não volta)
    arm.close(); arm = abrir(a.armbian)
    arm.read(ini0 * SETOR)
    sb = arm.read(2048)
    if sb[1080:1082] != b"\x53\xef":
        sys.exit("Armbian: a partição 1 não parece ext4")

    # MBR novo: partição 1 ativa, tipo 83, CHS 'fe ff ff', começando no setor INI
    mbr[446:454] = bytes([0x80, 0xfe, 0xff, 0xff, 0x83, 0xfe, 0xff, 0xff])
    mbr[454:462] = struct.pack("<II", INI, tam)

    total = INI * SETOR + tam * SETOR
    destino = a.gravar or a.saida
    if not a.gravar:
        livre = shutil.disk_usage(os.path.dirname(os.path.abspath(a.saida)) or ".").free
        if livre < total + (64 << 20):
            sys.exit(f"sem espaço: preciso de {total >> 20} MiB livres")

    if a.gravar:
        st = os.stat(a.gravar)
        import stat
        if not stat.S_ISBLK(st.st_mode):
            sys.exit(f"{a.gravar} não é um dispositivo de bloco")
        nome = os.path.basename(a.gravar)
        try:
            tamdisp = int(open(f"/sys/block/{nome}/size").read()) * SETOR
            rem = open(f"/sys/block/{nome}/removable").read().strip()
        except OSError:
            sys.exit("não consegui ler o tamanho do dispositivo em /sys/block")
        print(f"Vai APAGAR {a.gravar}: {tamdisp / 1e9:.1f} GB, removível={rem}. Imagem: {total >> 20} MiB.")
        if tamdisp < total:
            sys.exit("o cartão é menor que a imagem")
        if input("Digite o nome do dispositivo (ex.: sdb) para confirmar: ").strip() != nome:
            sys.exit("cancelado")

    h = hashlib.sha256()
    with open(destino, "r+b" if a.gravar else "wb") as o:
        def escrever(b):
            o.write(b); h.update(b)
        escrever(bytes(mbr) + cab[512:INI * SETOR])
        escrever(sb)                       # primeiros 2048 bytes da raiz (já lidos)
        while True:
            b = arm.read(1 << 20)
            if not b:
                break
            escrever(b)
        o.flush(); os.fsync(o.fileno())
    print(f"pronto: {destino}\nsha256 do conteúdo escrito: {h.hexdigest()}")
    print("Dica: a raiz começa no setor 32768; monte com `losetup -o $((32768*512))`.")


if __name__ == "__main__":
    main()

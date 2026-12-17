#!/usr/bin/env python3
"""Monta a imagem Armbian (rk322x-box) que sobe por cartao em caixas RK322x (MXQ PRO, etc.).

CONTORNO nao oficial. A imagem oficial do Armbian TEM U-Boot mainline (SPL no setor 64, u-boot.itb no 512), mas na MXQ PRO (RK3229, so NAND)
ela nao deu sinal de vida; a causa e desconhecida (falta console serial).
Aqui juntamos: setores 0..32767 do Multitool (idbloader @64, U-Boot LOADER @16384, TEE TOS @24576) +
a particao ext4 do Armbian movida para o setor 32768. Nao precisa de root. Nao mexe na NAND.

Uso: montar-imagem.py multitool.img rk322x-box.img saida.img
Depois (com root): montar a particao e aplicar as predefinicoes (ver LEIA-ME.md).
"""
import struct, sys, shutil
INI = 32768            # setor onde a particao do Armbian passa a comecar
mt, arm, out = sys.argv[1:4]
a = open(arm, "rb"); a.seek(0); mbr = bytearray(a.read(512))
e = mbr[446:462]; ini0, tam = struct.unpack("<II", e[8:16])
assert mbr[510:512] == b"\x55\xaa" and ini0 < INI, "MBR inesperado"
mbr[446:454] = bytes([0x80,0xfe,0xff,0xff,0x83,0xfe,0xff,0xff])  # ativa, CHS "grande" (como o fdisk), tipo 83
mbr[454:462] = struct.pack("<II", INI, tam)
o = open(out, "wb")
m = open(mt, "rb"); o.write(m.read(INI * 512))    # 0..32767 do Multitool
o.seek(0); o.write(mbr)                           # setor 0: MBR do Armbian com a particao deslocada
o.seek(INI * 512); a.seek(ini0 * 512)
shutil.copyfileobj(a, o, 1 << 20)                 # particao ext4 do Armbian
o.close(); print("ok:", out)

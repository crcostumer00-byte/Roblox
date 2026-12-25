"""python3 compresser.py entree.rbxl sortie.rbxl : recompresse un fichier Roblox en zstd (contenu identique, presque deux fois plus léger)."""
import struct,sys,lz4.block,zstandard
b=open(sys.argv[1],"rb").read(); o=bytearray(b[:32]); i=32; c=zstandard.ZstdCompressor(level=19)
while i<len(b):
    n=b[i:i+4]; cl,ul,r=struct.unpack("<III",b[i+4:i+16]); d=b[i+16:i+16+(cl or ul)]; i+=16+len(d)
    if n==b"END\0": o+=n+struct.pack("<III",cl,ul,r)+d; continue
    x=d if cl==0 else lz4.block.decompress(d,uncompressed_size=ul) if d[:4]!=b"\x28\xb5\x2f\xfd" else zstandard.ZstdDecompressor().decompress(d)
    z=c.compress(x); o+=n+struct.pack("<III",len(z),ul,r)+z if len(z)<ul else n+struct.pack("<III",0,ul,r)+x
open(sys.argv[2],"wb").write(o); print(len(b),len(o))

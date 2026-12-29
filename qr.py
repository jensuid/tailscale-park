#!/usr/bin/env python3
"""Cetak QR code sebuah URL ke terminal supaya bisa discan dari HP.

Pemakaian:  python3 qr.py "https://contoh.ts.net/" [--light]
  default   : untuk terminal gelap (modul gelap = ruang kosong)
  --light   : untuk terminal terang (modul gelap = blok)
"""
import sys

def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    url = sys.argv[1]
    light_terminal = "--light" in sys.argv[2:]

    import qrcode  # butuh folder ./vendor (lihat serve.sh)
    qr = qrcode.QRCode(border=2, error_correction=qrcode.constants.ERROR_CORRECT_M)
    qr.add_data(url)
    qr.make(fit=True)
    m = [[bool(c) for c in row] for row in qr.get_matrix()]

    def cell(dark, is_light_term):
        # di terminal gelap: modul gelap digambar sebagai ruang, modul terang sebagai blok
        show_block = dark if is_light_term else (not dark)
        return show_block

    out = []
    for y in range(0, len(m), 2):
        top = m[y]
        bot = m[y + 1] if y + 1 < len(m) else [False] * len(top)
        line = []
        for t, b in zip(top, bot):
            tb, bb = cell(t, light_terminal), cell(b, light_terminal)
            line.append("\u2588" if (tb and bb) else "\u2584" if bb else "\u2580" if tb else " ")
        out.append("".join(line))
    print()
    print("\n".join(out))
    print()
    print("  " + url)
    print("  (QR untuk terminal gelap; pakai --light kalau terminalmu terang)")
    return 0

if __name__ == "__main__":
    sys.exit(main())

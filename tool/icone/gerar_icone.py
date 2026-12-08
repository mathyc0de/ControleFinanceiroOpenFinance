"""Gera os PNGs do ícone do FinancaSync (o "anel do mês").

O desenho vive numa grade de 108 x 108, a mesma do ícone adaptativo do Android: um anel de raio 27 e
traço 10, centrado. O trilho é branco a 28% e o arco cobre 80% da volta, a partir do topo, no sentido
horário, com pontas arredondadas. O anel cabe na zona segura de 66 da grade adaptativa.

Saídas em assets/icon/, todas em 1024 x 1024:
  icon.png        fundo verde-petróleo cheio (iOS e Android antigo; sem transparência)
  foreground.png  só o anel, fundo transparente (camada da frente do ícone adaptativo)
  monochrome.png  igual ao foreground (ícone temático do Android 13+, que usa só o alfa)

Uso, na raiz do repositório: python3 tool/icone/gerar_icone.py   (precisa do Pillow)
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

GRADE = 108
CENTRO = 54
RAIO = 27
TRACO = 10
VOLTA = 0.80  # fração do anel preenchida
OPACIDADE_TRILHO = 0.28
FUNDO = (0x00, 0x6B, 0x62)  # AppColors.light.accent

SAIDA = 1024
SUPER = 4  # desenha em 4x e reduz, para bordas suaves
DESTINO = Path(__file__).resolve().parents[2] / "assets" / "icon"


def _anel() -> Image.Image:
    lado = SAIDA * SUPER
    k = lado / GRADE
    c, r, w = CENTRO * k, RAIO * k, TRACO * k
    caixa = (c - r - w / 2, c - r - w / 2, c + r + w / 2, c + r + w / 2)

    trilho = Image.new("L", (lado, lado), 0)
    ImageDraw.Draw(trilho).ellipse(caixa, outline=255, width=round(w))

    arco = Image.new("L", (lado, lado), 0)
    d = ImageDraw.Draw(arco)
    inicio = -90.0
    fim = inicio + 360 * VOLTA
    d.arc(caixa, inicio, fim, fill=255, width=round(w))
    # pontas arredondadas: um círculo de diâmetro w no meio do traço, em cada extremo
    for ang in (inicio, fim):
        x = c + r * math.cos(math.radians(ang))
        y = c + r * math.sin(math.radians(ang))
        d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)

    alfa = Image.eval(trilho, lambda v: round(v * OPACIDADE_TRILHO))
    alfa = Image.composite(arco, alfa, arco)  # o arco, opaco, cobre o trilho
    anel = Image.new("RGBA", (lado, lado), (255, 255, 255, 0))
    anel.putalpha(alfa)
    return anel.resize((SAIDA, SAIDA), Image.Resampling.LANCZOS)


def main() -> None:
    DESTINO.mkdir(parents=True, exist_ok=True)
    anel = _anel()
    anel.save(DESTINO / "foreground.png")
    anel.save(DESTINO / "monochrome.png")
    cheio = Image.new("RGBA", anel.size, FUNDO + (255,))
    cheio.alpha_composite(anel)
    cheio.convert("RGB").save(DESTINO / "icon.png")
    print(f"ícones gerados em {DESTINO}")


if __name__ == "__main__":
    main()

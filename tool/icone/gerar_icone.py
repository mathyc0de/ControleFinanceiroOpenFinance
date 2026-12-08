"""Gera os ícones do FinancaSync: o "anel do mês" em quatro níveis (25, 50, 75 e 100%).

O anel mostra quanto do salário ainda resta no mês, e o app troca de ícone conforme esse
valor (lib/domain/icon_level.dart). O desenho vive numa grade de 108 x 108, a mesma do ícone
adaptativo do Android: anel de raio 27 e traço 10, centrado, dentro da zona segura de 66. O
trilho é branco a 28% e o arco começa no topo, no sentido horário, com pontas arredondadas.

Saídas:
  assets/icon/icon_<N>.png        1024 px, fundo verde-petróleo cheio (sem transparência)
  assets/icon/foreground_<N>.png  1024 px, só o anel em fundo transparente
  Android, níveis alternativos (25, 50 e 100): mipmap-*/ic_launcher_<N>.png,
    drawable-*/ic_launcher_foreground_<N>.png e mipmap-anydpi-v26/ic_launcher_<N>.xml
  iOS, níveis alternativos: Assets.xcassets/AppIcon-<N>.appiconset (um PNG de 1024)

O nível 75 é o ícone principal: o flutter_launcher_icons o gera a partir de icon_75.png e
foreground_75.png (configuração no pubspec.yaml).

Uso, na raiz do repositório (precisa do Pillow):
  python3 tool/icone/gerar_icone.py && dart run flutter_launcher_icons
"""

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

NIVEIS = (25, 50, 75, 100)
PRINCIPAL = 75

GRADE = 108
CENTRO = 54
RAIO = 27
TRACO = 10
OPACIDADE_TRILHO = 0.28
FUNDO = (0x00, 0x6B, 0x62)  # AppColors.light.accent

LADO = 1024
SUPER = 4  # desenha em 4x e reduz, para bordas suaves

RAIZ = Path(__file__).resolve().parents[2]
ASSETS = RAIZ / "assets" / "icon"
RES = RAIZ / "android" / "app" / "src" / "main" / "res"
XCASSETS = RAIZ / "ios" / "Runner" / "Assets.xcassets"

# densidades do Android: ícone antigo (48 dp) e camada do adaptativo (108 dp)
DENSIDADES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

ADAPTATIVO = """<?xml version="1.0" encoding="utf-8"?>
<!-- Gerado por tool/icone/gerar_icone.py: anel do mês em {n}%. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
  <background android:drawable="@color/ic_launcher_background"/>
  <foreground android:drawable="@drawable/ic_launcher_foreground_{n}"/>
  <monochrome android:drawable="@drawable/ic_launcher_foreground_{n}"/>
</adaptive-icon>
"""


def anel(nivel: int) -> Image.Image:
    """O anel em 1024 px, branco sobre transparente, com o arco cobrindo `nivel`% da volta."""
    lado = LADO * SUPER
    k = lado / GRADE
    c, r, w = CENTRO * k, RAIO * k, TRACO * k
    caixa = (c - r - w / 2, c - r - w / 2, c + r + w / 2, c + r + w / 2)

    trilho = Image.new("L", (lado, lado), 0)
    ImageDraw.Draw(trilho).ellipse(caixa, outline=255, width=round(w))

    arco = Image.new("L", (lado, lado), 0)
    d = ImageDraw.Draw(arco)
    inicio = -90.0
    fim = inicio + 360 * nivel / 100
    d.arc(caixa, inicio, fim, fill=255, width=round(w))
    # pontas arredondadas: um círculo de diâmetro w no meio do traço, em cada extremo
    for ang in (inicio, fim):
        x = c + r * math.cos(math.radians(ang))
        y = c + r * math.sin(math.radians(ang))
        d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)

    alfa = Image.eval(trilho, lambda v: round(v * OPACIDADE_TRILHO))
    alfa = Image.composite(arco, alfa, arco)  # o arco, opaco, cobre o trilho
    img = Image.new("RGBA", (lado, lado), (255, 255, 255, 0))
    img.putalpha(alfa)
    return img.resize((LADO, LADO), Image.Resampling.LANCZOS)


def cheio(frente: Image.Image) -> Image.Image:
    img = Image.new("RGBA", frente.size, FUNDO + (255,))
    img.alpha_composite(frente)
    return img.convert("RGB")


def reduzido(img: Image.Image, px: float) -> Image.Image:
    return img.resize((round(px), round(px)), Image.Resampling.LANCZOS)


def android(nivel: int, frente: Image.Image, icone: Image.Image) -> None:
    for nome, k in DENSIDADES.items():
        mipmap = RES / f"mipmap-{nome}"
        drawable = RES / f"drawable-{nome}"
        mipmap.mkdir(parents=True, exist_ok=True)
        drawable.mkdir(parents=True, exist_ok=True)
        reduzido(icone, 48 * k).save(mipmap / f"ic_launcher_{nivel}.png")
        reduzido(frente, 108 * k).save(drawable / f"ic_launcher_foreground_{nivel}.png")
    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / f"ic_launcher_{nivel}.xml").write_text(ADAPTATIVO.format(n=nivel))


def ios(nivel: int, icone: Image.Image) -> None:
    pasta = XCASSETS / f"AppIcon-{nivel}.appiconset"
    pasta.mkdir(parents=True, exist_ok=True)
    icone.save(pasta / "icon.png")
    contents = {
        "images": [{"filename": "icon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
        "info": {"author": "xcode", "version": 1},
    }
    (pasta / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    for nivel in NIVEIS:
        frente = anel(nivel)
        icone = cheio(frente)
        frente.save(ASSETS / f"foreground_{nivel}.png")
        icone.save(ASSETS / f"icon_{nivel}.png")
        if nivel != PRINCIPAL:
            android(nivel, frente, icone)
            ios(nivel, icone)
    print("ícones gerados; agora rode: dart run flutter_launcher_icons")


if __name__ == "__main__":
    main()

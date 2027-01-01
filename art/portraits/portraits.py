"""Makes the portraits of district leaders and merc captains in assets/portraits/.

None of them is a real person. People in game/sim/people.gd has their names. The pictures come from Z-Image-Turbo (Apache 2.0), which runs on
the processor through stable-diffusion.cpp (MIT). It takes about five minutes a portrait.

    python3 -m venv venv && venv/bin/pip install pillow stable-diffusion-cpp-python==0.4.7
    venv/bin/python art/portraits/portraits.py MODELS [name ...]

MODELS is a folder with three files from huggingface.co:
    z.gguf          leejet/Z-Image-Turbo-GGUF, z_image_turbo-Q4_K.gguf
    q.gguf          unsloth/Qwen3-4B-Instruct-2507-GGUF, Qwen3-4B-Instruct-2507-Q4_K_M.gguf
    ae.safetensors  Comfy-Org/Z-Image-Turbo, split_files/vae/ae.safetensors
"""

import os
import pathlib
import sys

from stable_diffusion_cpp import StableDiffusion

OUT = pathlib.Path(__file__).parents[2] / "assets" / "portraits"
SIDE = 288
STEPS = 6
LEADER = (
    "Corporate staff portrait photograph of a fictional {who}. Head and shoulders, centered, "
    "looking at the camera. Plain dark slate studio background, soft key light from the left, "
    "faint cool rim light, natural skin texture, near-future office wear, high detail."
)
CAPTAIN = (
    "Staff portrait photograph of a fictional {who}. Head and shoulders, centered, looking at the "
    "camera. Plain dark slate studio background, hard key light from the left, faint cool rim "
    "light, natural skin texture, matte black private security uniform with a high collar, no "
    "insignia, no text, high detail."
)
LEADERS = {
    "ines_okafor": "woman of 45 from Lagos with short natural curls and a bright, rehearsed smile, "
    "emerald blazer",
    "park_dae_ho": "Korean man of 58 with neat gray hair and rimless glasses, patient expression, "
    "charcoal suit",
    "lola_vance": "woman of 50 with big auburn waves, red lipstick and a showbiz grin, sequined "
    "lapels on a black jacket",
    "chidi_brandt": "Nigerian-German man of 38 with a shaved head and a trimmed beard, warm "
    "expression, mustard turtleneck",
    "mara_quist": "Scandinavian woman of 42 with a tight blond bun, tired eyes and perfect "
    "posture, pale gray suit",
    "yusuf_adler": "Turkish man of 47 with a thick mustache and slicked dark hair, proud "
    "half-smile, pinstripe suit",
    "seo_yeon_lim": "Korean woman of 31 with a sharp black bob and a calm, unreadable "
    "expression, white high-collar jacket",
    "tunde_marsh": "Nigerian man of 62 with a white beard and a grandfatherly smile, knitted "
    "vest over a shirt and tie",
    "greta_solis": "Spanish woman of 66 with silver hair, large round glasses and a stern, "
    "caring look, plum cardigan with a brooch",
    "ikenna_roe": "Nigerian man of 35 with short dreadlocks and a weathered outdoorsy face, "
    "olive utility suit",
    "hye_jin_castell": "Korean-French woman of 36 with lilac-tinted hair and an eager smile, "
    "translucent designer jacket over a black top",
    "bram_adeyemi": "heavyset Dutch-Nigerian man of 44 with round cheeks and a jolly smile, "
    "sky blue shirt and suspenders",
    "nadia_fell": "woman of 39 with olive skin, dark hair parted in the middle and one raised "
    "eyebrow, black suit",
    "min_jun_ortega": "Korean-Mexican man of 26 with tousled hair and a nervous smile, a suit "
    "one size too big",
    "folake_stern": "Nigerian woman of 54 with a tall patterned head wrap, gold earrings and a "
    "commanding stare, navy suit",
    "otto_balogun": "Nigerian man of 51 with wild gray hair and a dreamy look, velvet burgundy "
    "jacket and bow tie",
    "salma_reyes": "Moroccan woman of 48 with a teal headscarf and a serene smile, cream suit",
    "kwame_lindt": "Ghanaian-Swiss man of 40 with a shaved head, eyes half closed and a blissful "
    "expression, white linen collarless jacket",
}
CAPTAINS = {
    "captain_ruiz": "Mexican man of 57 with a gray crew cut and a scar across one cheek",
    "captain_osei": "Ghanaian woman of 41 with close-cropped hair and a polite smile",
    "captain_han": "Korean man of 68 with white hair, deep wrinkles and a weary look",
    "captain_voss": "German woman of 46 with a blond undercut and one cybernetic eye",
}


def main():
    models = pathlib.Path(sys.argv[1])
    people = {name: LEADER.format(who=who) for name, who in LEADERS.items()}
    people |= {name: CAPTAIN.format(who=who) for name, who in CAPTAINS.items()}
    names = sys.argv[2:] or list(people)
    OUT.mkdir(parents=True, exist_ok=True)
    painter = StableDiffusion(
        diffusion_model_path=str(models / "z.gguf"),
        llm_path=str(models / "q.gguf"),
        vae_path=str(models / "ae.safetensors"),
        diffusion_flash_attn=True,
        n_threads=os.cpu_count(),
    )
    for name in names:
        seed = 100 + list(people).index(name)
        made = painter.generate_image(
            prompt=people[name], width=SIDE, height=SIDE, sample_steps=STEPS, cfg_scale=1.0, seed=seed
        )
        made[0].save(OUT / f"{name}.webp", quality=90)
        print(name, flush=True)


main()

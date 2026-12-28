---
name: add-asset
description: Add or replace a model, texture, sound, music track or font in assets/ with a valid license record.
---
1. Confirm the license from the original source page. Allowed licenses are listed in `tools/check_assets.py`. Stop if it is unclear, non-commercial or limited to certain countries.
2. For assets made here, put the script or source file in `art/` and generate the output from it. For downloads, keep the original page's address.
3. Save the file in `assets/` with a lowercase name using underscores.
4. Add a row to `docs/asset-licenses.csv`: path, author, license, and the source script or address. For AI models, name the model and version in the author column.
5. Run `tools/check.sh`, then `tools/screenshot.sh` for anything visible, and look at the image.

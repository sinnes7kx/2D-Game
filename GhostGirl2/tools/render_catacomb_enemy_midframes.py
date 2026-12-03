"""Generate pose midpoints from bundled atlases. Requires OpenCV and NumPy."""
import argparse
from pathlib import Path

import cv2
import numpy as np


CELL = 256
ROOT = Path(__file__).resolve().parents[1] / "assets/enemies"
GRID_X, GRID_Y = np.meshgrid(np.arange(CELL, dtype=np.float32), np.arange(CELL, dtype=np.float32))


def midpoint(first, second, flow):
    """Warp both premultiplied images toward the shared midpoint."""
    gray_first = cv2.cvtColor(first, cv2.COLOR_BGRA2GRAY)
    gray_second = cv2.cvtColor(second, cv2.COLOR_BGRA2GRAY)
    warped = []
    for frame, start, end in ((first, gray_first, gray_second), (second, gray_second, gray_first)):
        vectors = flow.calc(start, end, None)
        color = frame.astype(np.float32) / 255.0
        color[:, :, :3] *= color[:, :, 3:4]
        warped.append(cv2.remap(color, GRID_X - vectors[:, :, 0] * 0.5,
                                GRID_Y - vectors[:, :, 1] * 0.5,
                                cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT))
    result = (warped[0] + warped[1]) * 0.5
    alpha = result[:, :, 3:4]
    result[:, :, :3] /= np.maximum(alpha, 0.004)
    result[:, :, 3:4] = np.clip((alpha - 0.12) / 0.88, 0.0, 1.0)
    result[result[:, :, 3] < 0.015] = 0.0
    return np.rint(np.clip(result, 0.0, 1.0) * 255).astype(np.uint8)


def silhouette(frame):
    gray = cv2.cvtColor(frame, cv2.COLOR_BGRA2GRAY).astype(np.float32)
    return np.rint((gray * 0.45 + 110.0) * (frame[:, :, 3] / 255.0)).astype(np.uint8)


def fall_midpoint(first, second, flow, landing):
    # Warping a single drawing keeps the armor and weapon on the same opaque
    # silhouette. The kneel-to-prone cut changes camera-facing geometry too
    # much for optical flow, so give the grounded pose its own contact frame.
    color = second.astype(np.float32) / 255.0
    color[:, :, :3] *= color[:, :, 3:4]
    if landing:
        x, y, width, height = cv2.boundingRect(second[:, :, 3])
        anchor = (x + width * 0.5, y + height - 2)
        transform = cv2.getRotationMatrix2D(anchor, 0.0, 1.0)
        transform[0, 0] = 0.96
        transform[0, 2] = anchor[0] * 0.04
        transform[1, 1] = 1.11
        transform[1, 2] = -anchor[1] * 0.11 - 5.0
        result = cv2.warpAffine(color, transform, (CELL, CELL), flags=cv2.INTER_CUBIC)
        result = np.clip(result, 0.0, 1.0)
    else:
        vectors = flow.calc(silhouette(second), silhouette(first), None)
        vectors = cv2.GaussianBlur(np.clip(vectors, -22.0, 22.0), (5, 5), 0.0)
        result = cv2.remap(color, GRID_X - vectors[:, :, 0] * 0.5,
                          GRID_Y - vectors[:, :, 1] * 0.5,
                          cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    alpha = result[:, :, 3:4]
    result[:, :, :3] /= np.maximum(alpha, 0.004)
    result[result[:, :, 3] < 0.015] = 0.0
    return np.rint(np.clip(result, 0.0, 1.0) * 255).astype(np.uint8)


def render(path, action, flow):
    loop = action == "walk"
    source = cv2.imread(str(path), cv2.IMREAD_UNCHANGED)
    if source.shape != (CELL * 4, CELL * 8, 4):
        raise ValueError(f"Expected 8 × 4 RGBA atlas: {path}")
    target = np.empty_like(source)
    for row in range(4):
        strip = np.split(source[row * CELL:(row + 1) * CELL], 8, axis=1)
        for column, first in enumerate(strip):
            next_column = (column + 1) % 8 if loop else min(column + 1, 7)
            cell = target[row * CELL:(row + 1) * CELL, column * CELL:(column + 1) * CELL]
            if column == next_column:
                cell[:] = first
            elif action == "death":
                cell[:] = fall_midpoint(first, strip[next_column], flow, landing=column == 3)
            else:
                cell[:] = midpoint(first, strip[next_column], flow)
    destination = path.with_stem(path.stem + "_mid")
    if not cv2.imwrite(str(destination), target, [cv2.IMWRITE_PNG_COMPRESSION, 9]):
        raise OSError(f"Could not write {destination}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    selection = parser.add_mutually_exclusive_group()
    selection.add_argument("--reactions-only", action="store_true", help="Render defensive, hit and death poses only.")
    selection.add_argument("--falls-only", action="store_true", help="Render only fall poses.")
    args = parser.parse_args()
    cv2.setNumThreads(1)
    flow = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    warden_actions = ("guard", "evade", "hit", "death")
    variant_actions = ("hit", "death")
    if args.falls_only:
        warden_actions = variant_actions = ("death",)
    elif not args.reactions_only:
        warden_actions += ("walk", "slash")
        variant_actions += ("walk", "windup", "attack", "recover")
    for name in ("bundled_shield", "bundled_greatblade", "pike"):
        for action in warden_actions:
            render(ROOT / "warden_v352" / name / f"warden_{action}_8.png", action, flow)
    for name in ("pilgrim", "jailer", "bellbound"):
        for action in variant_actions:
            render(ROOT / "catacomb_variants" / name / f"{action}.png", action, flow)


if __name__ == "__main__":
    main()

"""Generate three single-silhouette intermediates per original walk key."""
from pathlib import Path
import cv2
import numpy as np

from render_catacomb_enemy_midframes import silhouette

GHOST = Path(__file__).resolve().parents[1] / "assets/ghost"


def warp(image, vectors, amount, x, y):
    premultiplied = image.astype(np.float32) / 255.0
    premultiplied[:, :, :3] *= premultiplied[:, :, 3:4]
    step = cv2.remap(premultiplied, x - vectors[:, :, 0] * amount,
                     y - vectors[:, :, 1] * amount, cv2.INTER_LINEAR)
    step[:, :, :3] /= np.maximum(step[:, :, 3:4], 0.004)
    step[step[:, :, 3] < 0.015] = 0.0
    return np.rint(np.clip(step, 0.0, 1.0) * 255).astype(np.uint8)


def render(face, flow):
    keys = [cv2.imread(str(GHOST / "weapon_body_v110" / f"walk_{face}_{index:02}.png"),
                      cv2.IMREAD_UNCHANGED) for index in range(8)]
    y, x = np.indices(keys[0].shape[:2], dtype=np.float32)
    rows = [[], [], []]
    for index, first in enumerate(keys):
        second = keys[(index + 1) % len(keys)]
        forward = flow.calc(silhouette(first), silhouette(second), None)
        backward = flow.calc(silhouette(second), silhouette(first), None)
        forward = cv2.GaussianBlur(np.clip(forward, -15.0, 15.0), (5, 5), 0.0)
        backward = cv2.GaussianBlur(np.clip(backward, -15.0, 15.0), (5, 5), 0.0)
        for row, (source, vectors, amount) in enumerate(((first, forward, .25),
                                                        (second, backward, .50),
                                                        (second, backward, .25))):
            rows[row].append(warp(source, vectors, amount, x, y))
    output = np.concatenate([np.concatenate(row, axis=1) for row in rows], axis=0)
    if not cv2.imwrite(str(GHOST / "walk_detail" / f"{face}.png"), output,
                       [cv2.IMWRITE_PNG_COMPRESSION, 9]):
        raise OSError(face)


if __name__ == "__main__":
    cv2.setNumThreads(1)
    (GHOST / "walk_detail").mkdir(exist_ok=True)
    flow = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    for direction in ("front", "right", "back", "left"):
        render(direction, flow)

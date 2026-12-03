"""Insert opaque, motion-warped frames into the legacy hunter SpriteFrames."""
import re

import cv2
import numpy as np

from render_catacomb_enemy_midframes import ROOT, silhouette


def warp(first, second, flow):
    """Use one silhouette so distant weapons never create a second outline."""
    vectors = flow.calc(silhouette(second), silhouette(first), None)
    vectors = cv2.GaussianBlur(np.clip(vectors, -16.0, 16.0), (5, 5), 0.0)
    y, x = np.indices(second.shape[:2], dtype=np.float32)
    color = second.astype(np.float32) / 255.0
    color[:, :, :3] *= color[:, :, 3:4]
    result = cv2.remap(color, x - vectors[:, :, 0] * 0.5,
                      y - vectors[:, :, 1] * 0.5, cv2.INTER_LINEAR)
    result[:, :, :3] /= np.maximum(result[:, :, 3:4], 0.004)
    result[result[:, :, 3] < 0.015] = 0.0
    return np.rint(np.clip(result, 0.0, 1.0) * 255).astype(np.uint8)


def render(folder, flow):
    path = folder / "animations.tres"
    original = path.read_text()
    original = re.sub(r'^\[ext_resource[^\n]*id="inbetween_[^\n]*\n', '', original, flags=re.M)
    original = re.sub(r', \{\n"duration": [0-9.]+,\n"texture": ExtResource\("inbetween_[^"]+"\)\n\}', '', original)
    pairs = {}

    def add_frames(match):
        source, loop = match.groups()
        frames = re.findall(r'"texture": ExtResource\("tex_(\d+)"\)', source)
        output = []
        for i, index in enumerate(frames):
            following = frames[(i + 1) % len(frames)]
            interpolate = index != following and (i < len(frames) - 1 or loop == "1")
            output.append((index, 0.5 if interpolate else 1.0))
            if interpolate:
                key = f"{index}_{following}"
                pairs[key] = (index, following)
                output.append((f"inbetween_{key}", 0.5))
        entries = []
        for index, duration in output:
            rid = index if index.startswith("inbetween_") else f"tex_{index}"
            entries.append(f'{{\n"duration": {duration},\n"texture": ExtResource("{rid}")\n}}')
        return '"frames": [' + ', '.join(entries) + f'],\n"loop": {loop}'

    result = re.sub(r'"frames": \[(.*?)\],\n"loop": ([01])', add_frames, original, flags=re.S)
    declarations = []
    for key, (first, second) in pairs.items():
        name = f"inbetween_{key}.png"
        a = cv2.imread(str(folder / f"frame_{first}.png"), cv2.IMREAD_UNCHANGED)
        b = cv2.imread(str(folder / f"frame_{second}.png"), cv2.IMREAD_UNCHANGED)
        if not cv2.imwrite(str(folder / name), warp(a, b, flow)):
            raise OSError(name)
        declarations.append(f'[ext_resource type="Texture2D" path="res://assets/enemies/{folder.name}/{name}" id="inbetween_{key}"]')
    path.write_text(result.replace("\n[resource]", "\n".join(declarations) + "\n\n[resource]"))


def render_moor(name, flow):
    path = ROOT / f"{name}_v130_4frames.png"
    atlas = cv2.imread(str(path), cv2.IMREAD_UNCHANGED)
    columns = np.split(atlas, 4, axis=1)
    frames = []
    for index, image in enumerate(columns):
        frames.extend((image, warp(image, columns[(index + 1) % 4], flow)))
    if not cv2.imwrite(str(path.with_name(f"{name}_v130_8frames.png")), np.concatenate(frames, axis=1)):
        raise OSError(name)


if __name__ == "__main__":
    cv2.setNumThreads(1)
    flow = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    for name in ("blade_hunter", "occultist"):
        render(ROOT / name, flow)
    for name in ("hush_moth", "gloom_lantern"):
        render_moor(name, flow)

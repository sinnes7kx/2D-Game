shader_type canvas_item;
// v1.52 — physically separate cloth dye and enchanted-weapon highlights.
// The compact mask tracks dress/skirt pixels in both unarmed and armed frames.
// This material never uses weapon_strength to activate the dress dye.
uniform vec4 dress_tint : source_color = vec4(1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 weapon_accent : source_color = vec4(0.87, 0.65, 0.95, 1.0);
uniform float weapon_strength : hint_range(0.0, 1.0) = 0.0;
uniform float cloth_filagree_strength : hint_range(0.0, 1.0) = 0.0;
uniform float cloth_filagree_phase = 0.0;
// Spectral dress appearance; body only, never child weapon renderers.
uniform float ethereal_opacity : hint_range(0.0, 1.0) = 1.0;
uniform float ethereal_shine : hint_range(0.0, 2.0) = 0.0;
uniform vec4 ethereal_ink : source_color = vec4(0.78, 0.85, 1.0, 1.0);
uniform float ethereal_phase = 0.0;
// Legacy baked weapon frames: preserve the authored blade corridor.
uniform vec4 ethereal_weapon_span = vec4(0.0);
uniform float ethereal_weapon_width = 0.0;
// v1.92.3: baked body art has no trustworthy per-frame fabric/weapon mask.
// Never infer hair, skin or equipment from hue or whole-atlas UV coordinates.
// Preserve the approved original pixels until authored cloth masks exist.
// v2.26: optional, bounded secondary movement in approximate outer hair
// and lower hem zones. No hue-derived masks. Only supported 256x220 poses
// enable this branch; the face, central torso and weapon poses are protected.
// Original cardinal finish: luminance detail only, no silhouette or hue changes.
uniform int attached_cloth_finish = 0;
uniform float attached_cloth_gain : hint_range(0.0, 1.5) = 0.0;
uniform float attached_cloth_time = 0.0;
uniform float attached_cloth_seed_v358 = 0.0;
uniform vec4 attached_cloth_ink : source_color = vec4(0.86,0.79,1.0,1.0);
uniform float cardinal_finish : hint_range(0.0, 1.0) = 0.0;
uniform float silk_enabled : hint_range(0.0, 1.0) = 0.0;
uniform vec4 silk_flow = vec4(0.0);
uniform vec3 silk_state = vec3(0.0);
varying vec2 silk_local;
varying vec4 silk_ink;
void vertex() {
    silk_local = VERTEX;
    silk_ink = COLOR;
}
void fragment() {
    vec2 sample_uv = UV;
    if (silk_enabled > 0.5 && silk_state.z > 0.001) {
        vec2 p = silk_local;
        // Spatial envelopes are deliberately small and zero near the face,
        // wrists, frame borders, and upper torso. No pixel-color inference.
        float outer = smoothstep(38.0, 55.0, abs(p.x)) * (1.0 - smoothstep(76.0, 94.0, abs(p.x)));
        float hair = outer * smoothstep(-87.0, -65.0, p.y) * (1.0 - smoothstep(-28.0, -14.0, p.y));
        float hem = (1.0 - smoothstep(37.0, 55.0, abs(p.x))) * smoothstep(58.0, 80.0, p.y) * (1.0 - smoothstep(95.0, 106.0, p.y));
        // Skip all oscillation work outside the two deformation envelopes.
        // Face/central torso still use the untouched default texture sample.
        vec2 shift = vec2(0.0);
        if (hair > 0.001 || hem > 0.001) {
            float phase = silk_state.x;
            float gain = (0.55 + 0.45 * clamp(silk_state.y, 0.0, 1.0)) * clamp(silk_state.z, 0.0, 1.0);
            if (hair > 0.001) {
                // Separate left/right tip phases avoid mirrored rigid sway.
                float side_phase = p.x < 0.0 ? -0.55 : 0.55;
                float wave = sin(phase + p.y * 0.075 + side_phase);
                float tip_wave = sin(phase * 1.17 + p.y * 0.105 - side_phase);
                float tips = smoothstep(-65.0, -30.0, p.y);
                shift += hair * vec2(0.50 * wave + 0.25 * tips * tip_wave + 1.4 * silk_flow.x,
                                     0.45 * silk_flow.y + 0.18 * tips * tip_wave);
            }
            if (hem > 0.001) {
                // Soft independent fold phases across the skirt width.
                float fold = sin(phase * 0.83 + p.x * 0.09 - p.y * 0.035);
                float hem_wave = sin(phase * 1.13 - p.y * 0.052 + p.x * 0.035);
                shift += hem * vec2(0.75 * hem_wave + 1.35 * silk_flow.z,
                    0.7 * sin(phase * 1.2 + p.x * 0.06) + 0.65 * silk_flow.w + fold * 0.35 * abs(silk_flow.z));
            }
            shift = clamp(shift * gain, vec2(-2.5), vec2(2.5));
        }
        if (dot(shift, shift) > 0.000001) {
            // UV offset is in actual backing-texture pixels. Local frame
            // borders are never sampled by either deformation envelope.
            sample_uv = UV - shift * TEXTURE_PIXEL_SIZE;
            COLOR = texture(TEXTURE, sample_uv) * silk_ink;
        }
    }
    // Interior-only, alpha-gated unsharp detail. No sampling of adjacent atlas
    // cells, no color bleed at transparent edges and no alpha modification.
    // Match the source-image pass's protected head and upper hand areas.
    if (cardinal_finish > 0.001 && COLOR.a > 0.97 && abs(silk_local.x) < 121.0 && silk_local.y >= -5.0 && silk_local.y < 103.0 && (silk_local.y >= 45.0 || abs(silk_local.x) <= 32.0)) {
        vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
        vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
        vec4 c = texture(TEXTURE, sample_uv);
        vec4 a = texture(TEXTURE, sample_uv - dx);
        vec4 b = texture(TEXTURE, sample_uv + dx);
        vec4 d = texture(TEXTURE, sample_uv - dy);
        vec4 e = texture(TEXTURE, sample_uv + dy);
        if (min(c.a, min(min(a.a,b.a),min(d.a,e.a))) > 0.97) {
            vec3 avg = (a.rgb+b.rgb+d.rgb+e.rgb)*0.25;
            float detail = dot(c.rgb-avg, vec3(0.2126,0.7152,0.0722));
            float gain = clamp(detail*0.55,-0.035,0.035)*cardinal_finish;
            COLOR.rgb = clamp(COLOR.rgb+vec3(gain)*silk_ink.rgb,vec3(0.0),vec3(1.0));
        }
    }
    float weapon_keep = 0.0;
    if (ethereal_weapon_width > 0.0) {
        vec2 a = ethereal_weapon_span.xy;
        vec2 ab = ethereal_weapon_span.zw - a;
        float t = clamp(dot(silk_local - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
        float dist = length(silk_local - (a + ab * t));
        weapon_keep = 1.0 - smoothstep(ethereal_weapon_width, ethereal_weapon_width + 2.0, dist);
    }
    if (ethereal_shine > 0.001) {
        // A broad, gentle moving band preserves the painted silhouette.
        float sweep = 0.5 + 0.5 * sin(silk_local.y * 0.037 - silk_local.x * 0.018 - ethereal_phase);
        float shimmer = (0.28 + 0.23 * pow(sweep, 3.0)) * ethereal_shine;
        vec3 moonlight = mix(ethereal_ink.rgb, vec3(1.0), 0.48);
        COLOR.rgb = mix(COLOR.rgb, moonlight, clamp(shimmer, 0.0, 0.84) * (1.0 - weapon_keep));
    }
    // Deliberately conservative lower skirt zone: no face, hair, hands or
    // external weapon renderer; preserve source alpha and silhouette.
    if (attached_cloth_finish > 0 && attached_cloth_gain > 0.001 && COLOR.a > 0.85) {
        vec2 p = silk_local;
        float cloth = (1.0-smoothstep(29.0,42.0,abs(p.x)))*smoothstep(54.0,65.0,p.y)*(1.0-smoothstep(92.0,103.0,p.y));
        float t = attached_cloth_time + attached_cloth_seed_v358 * 6.283;
        float light = 0.0;
        if (attached_cloth_finish == 1) {
            light = 0.13 + 0.17*pow(0.5+0.5*sin(p.x*0.085-p.y*0.04-t*0.6),4.0);
        } else if (attached_cloth_finish == 2) {
            vec2 tile = floor(p/7.0);
            float h = fract(sin(dot(tile,vec2(12.9898,78.233)))*43758.5453);
            vec2 offset = fract(p/7.0)-vec2(0.5);
            float star = max(0.0,1.0-(abs(offset.x)+abs(offset.y))*5.0);
            light = star*(0.22+0.78*pow(0.5+0.5*sin(t*2.1+h*6.283),4.0))*step(0.42,h)*0.95;
        } else if (attached_cloth_finish == 3) {
            light = 0.22+0.09*sin(t*1.2+p.y*0.06);
        } else if (attached_cloth_finish == 4) {
            light = pow(0.5+0.5*sin(p.y*0.16+p.x*0.08-t*1.25),8.0)*0.40;
        }
        COLOR.rgb=mix(COLOR.rgb,mix(attached_cloth_ink.rgb,vec3(1.0),0.50),clamp(cloth*light*attached_cloth_gain*(1.0-weapon_keep),0.0,0.75));
    }
    COLOR.a *= mix(ethereal_opacity, 1.0, weapon_keep);
}

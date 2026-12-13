#include <metal_stdlib>
using namespace metal;

static float glow(float distance, float spread) {
    return exp(-abs(distance) * spread);
}

static float filament(float distance) {
    return glow(distance, 43.0) + 0.24 * glow(distance, 14.0);
}

static float travelingLine(float2 position, float head, float lane, float progress) {
    float along = position.x - head;
    float taper = smoothstep(-0.69, -0.14, along) * (1.0 - smoothstep(0.02, 0.18, along));
    float bend = 0.075 * sin(4.0 * along - 2.0 * progress);
    return filament(position.y - lane - bend) * taper;
}

static float spark(float2 position, float2 center) {
    return exp(-length((position - center) * float2(1.0, 0.65)) * 15.0);
}

[[ stitchable ]] half4 notchShortcut(
    float2 position, float2 size, float progress, float action, float cameraClearance
) {
    float2 fromLens = position - size * 0.5;
    float2 centered = fromLens / (size * 0.5);
    bool isModifier = action >= 2.5;
    if (isModifier) {
        progress = fract(progress);
    }
    float phase = progress * 6.2831853;
    float cameraMask = 1.0;
    float routedLight = 0.0;
    if (cameraClearance > 0.0) {
        float distanceFromLens = length(fromLens);
        float routeRadius = cameraClearance + 2.1;
        cameraMask = smoothstep(cameraClearance, cameraClearance + 1.8, distanceFromLens);

        // Bend the effect field into two lanes that rejoin farther from the camera.
        float span = fromLens.x / (routeRadius * 1.55);
        float rise = routeRadius * exp(-span * span);
        float halfHeight = size.y * 0.5;
        float routedY = max(0.0, abs(fromLens.y) - rise) / max(1.0, halfHeight - rise);
        centered.y = copysign(routedY, fromLens.y);

        // A highlight runs along the upper and lower curves as the effect passes the lens.
        bool crossesFromLeft = action >= 0.5 && action < 1.5;
        float travel = crossesFromLeft ? smoothstep(0.23, 0.66, progress) : smoothstep(0.07, 0.55, progress);
        float arcX = clamp(fromLens.x / routeRadius, -1.0, 1.0);
        float arcProgress = crossesFromLeft ? arcX * 0.5 + 0.5 : abs(arcX);
        float arc = glow(distanceFromLens - routeRadius, 0.95);
        float rail = smoothstep(0.25, 0.60, abs(fromLens.y) / routeRadius);
        float highlight = isModifier ? 0.36 + 0.16 * cos(phase - arcX * 2.0)
                                     : 0.14 + 0.65 * glow(arcProgress - travel, 4.5);
        routedLight = arc * rail * highlight;
    }
    float2 side = float2(abs(centered.x), centered.y);

    float start = smoothstep(0.0, 0.08, progress);
    float fade = isModifier ? 1.0 : start * (1.0 - smoothstep(0.48, 1.0, progress));
    float edge = smoothstep(0.03, 0.86, abs(centered.y));
    float easeOut = 1.0 - pow(1.0 - progress, 2.0);
    float3 tint;
    float energy;

    if (action < 0.5) {
        // Cut: two angled blades peel apart, with hot sparks behind them.
        float sweep = 0.14 + easeOut * 0.94;
        float blade = side.x - sweep + side.y * 0.16;
        float core = filament(blade) * (1.0 - abs(side.y) * 0.48);
        float trail = glow(blade + 0.085, 28.0) * (1.0 - abs(side.y) * 0.62);
        float sparks = spark(side, float2(sweep - 0.09, -0.52 + progress * 0.45))
                     + spark(side, float2(sweep - 0.22, 0.58 - progress * 0.27));
        energy = core + 0.32 * trail + 0.42 * sparks;
        tint = mix(float3(1.0, 0.16, 0.28), float3(1.0, 0.75, 0.31), saturate(core + 0.30 * sparks));
    } else if (action < 1.5) {
        // Copy: two tapered blue lines sweep across the upper and lower lanes.
        float travel = smoothstep(0.08, 0.78, progress);
        float head = mix(-0.57, 1.14, travel);
        float front = travelingLine(centered, head, -0.29, progress);
        float echo = travelingLine(centered, head - 0.18, 0.27, progress);
        energy = front + 0.78 * echo;
        tint = mix(float3(0.18, 0.39, 1.0), float3(0.40, 0.97, 1.0), saturate(front + 0.55 * echo));
    } else if (action < 2.5) {
        // Paste: two mint ripples roll out across the notch from either side of the lens.
        float2 origin = side - float2(0.22, 0.0);
        float radius = length(origin * float2(1.0, 0.32));
        float wave = radius - easeOut * 0.83;
        float rim = filament(wave);
        float ripple = filament(wave + 0.16) * smoothstep(0.13, 0.35, progress);
        energy = rim + 0.65 * ripple;
        tint = mix(float3(0.05, 0.74, 0.49), float3(0.72, 1.0, 0.65), saturate(rim + 0.35 * ripple));
    } else if (action < 3.5) {
        // Shift: a slim sweep rises on each wing and dissolves before it restarts.
        float rise = smoothstep(0.0, 1.0, progress);
        float crest = mix(0.76, -0.76, rise);
        float wing = side.x - 0.55;
        float path = side.y - crest + 0.78 * wing * wing;
        float taper = smoothstep(0.08, 0.36, side.x) * (1.0 - smoothstep(0.68, 0.94, side.x));
        float window = smoothstep(0.0, 0.15, progress) * (1.0 - smoothstep(0.64, 1.0, progress));
        float sweep = filament(path);
        float wake = 0.24 * glow(path - 0.16, 18.0);
        energy = (sweep + wake) * taper * window;
        tint = mix(float3(0.07, 0.67, 0.67), float3(0.76, 1.0, 0.94), saturate(sweep));
    } else {
        // Caps Lock: one anchored accent on each wing holds steady as a glint travels along it.
        float wing = side.x - 0.54;
        float curve = side.y - 0.36 - 0.94 * wing * wing;
        float taper = smoothstep(0.12, 0.40, side.x) * (1.0 - smoothstep(0.71, 0.98, side.x));
        float glintCenter = 0.53 + 0.33 * cos(phase);
        float glint = glow(side.x - glintCenter, 19.0);
        energy = filament(curve) * taper * (0.36 + 0.63 * glint);
        tint = mix(float3(0.36, 0.34, 0.92), float3(0.85, 0.84, 1.0), glint);
    }

    float ambient = (0.04 + 0.04 * edge) * (1.0 - smoothstep(0.75, 1.0, side.x));
    float alpha = saturate((energy * 0.73 + ambient + routedLight) * fade) * cameraMask;
    return half4(half3(tint * alpha), half(alpha));
}

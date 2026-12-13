#include <metal_stdlib>
using namespace metal;

static float glow(float distance, float spread) {
    return exp(-abs(distance) * spread);
}

[[ stitchable ]] half4 notchShortcut(float2 position, float2 size, float progress, float action) {
    float2 uv = position / size;
    float2 centered = uv - 0.5;
    float fade = smoothstep(0.0, 0.05, progress) * (1.0 - smoothstep(0.54, 1.0, progress));
    float3 tint;
    float energy;

    if (action < 0.5) {
        // Cut: a diagonal slice splits into two moving ember trails.
        tint = mix(float3(1.0, 0.23, 0.38), float3(1.0, 0.66, 0.22), uv.x);
        float diagonal = centered.x + centered.y * 0.19;
        float split = progress * 0.85;
        energy = glow(diagonal - split, 41.0) + glow(diagonal + split, 41.0);
    } else if (action < 1.5) {
        // Copy: two offset cyan scans sweep across the notch.
        tint = mix(float3(0.2, 0.50, 1.0), float3(0.23, 0.92, 1.0), uv.y);
        float scan = uv.x - progress * 1.54 + 0.10 + centered.y * 0.15;
        energy = glow(scan, 21.0) + 0.72 * glow(scan + 0.17, 25.0);
    } else {
        // Paste: a mint pulse ripples outward from the center.
        tint = mix(float3(0.13, 0.78, 0.46), float3(0.67, 1.0, 0.42), uv.x);
        float radius = length(centered * float2(1.0, 0.30));
        float wave = radius - progress * 0.78;
        energy = glow(wave, 33.0) + 0.55 * glow(wave + 0.09, 29.0);
    }

    float edge = 0.40 + 0.60 * smoothstep(0.04, 0.48, abs(centered.y));
    float alpha = saturate(energy * edge * fade * 0.60);
    return half4(half3(tint * alpha), half(alpha));
}

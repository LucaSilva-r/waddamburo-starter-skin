// Festival Paper menu light (Entry & Song Select): warm watercolor washes and a soft audio-reactive ribbon glow
// designed to sit gently over bright paper and blurred song backgrounds.
//
// u_skin_param0: (accentR, accentG, accentB, intensity)
// u_skin_param1: (centerX, centerY, washX, washY) in 0..1 stage coordinates
// u_skin_audio:  (bass, mid, high, energy)

float4 effect(float2 uv, float4 colorMul, float4 colorAdd) {
    float3 accent   = u_skin_param0.rgb;
    float intensity = u_skin_param0.a * colorMul.a;
    float2 center   = u_skin_param1.xy;
    float bass = u_skin_audio.x;
    float mid  = u_skin_audio.y;
    float high = u_skin_audio.z;

    float aspect = u_skin_time.z / max(u_skin_time.w, 1.0);
    float2 d = (uv - center) * float2(aspect, 1.0);
    float dist = length(d);

    // 1. Soft central sunbeam pulse tied to bass.
    float sun = exp(-dist * dist * 3.8) * (0.10 + 0.18 * bass);

    // 2. Two drifting festival washes (warm coral & sky/gold tint).
    float2 p0 = u_skin_param1.zw;
    float2 p1 = float2(1.0, 0.94) - p0;
    float2 d0 = (uv - p0) * float2(aspect, 1.0);
    float2 d1 = (uv - p1) * float2(aspect, 1.0);
    float wash0 = exp(-dot(d0, d0) * 2.6) * (0.08 + 0.14 * mid);
    float wash1 = exp(-dot(d1, d1) * 2.8) * (0.07 + 0.12 * high);

    // 3. Subtle horizontal spectrum ribbon along the bottom edge.
    float band = (uv.y - 0.88) * 9.0;
    float ribbon = 0.0;
    if (abs(band) < 2.8) {
        float spec = sampleAudioSpectrum(clamp(uv.x * 0.85 + 0.05, 0.0, 1.0));
        ribbon = exp(-band * band) * spec * 0.22;
    }

    float3 warmWash = lerp(accent, float3(1.0, 0.78, 0.32), 0.35);
    float3 coolWash = lerp(accent, float3(0.22, 0.68, 0.88), 0.45);
    float3 rgb = (accent * (sun + ribbon) + warmWash * wash0 + coolWash * wash1);
    float alpha = saturate((sun + wash0 + wash1 + ribbon) * 0.65 * intensity);

    // Subtle dither to prevent 8-bit banding.
    float2 pixel = floor(uv * u_skin_time.zw);
    float noise = frac(52.9829189 * frac(dot(pixel, float2(0.06711056, 0.00583715))));
    rgb = saturate(rgb + (noise - 0.5) / 255.0);

    return premultiply(float4(rgb, alpha));
}

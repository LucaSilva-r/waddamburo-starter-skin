#pragma pack_matrix(column_major)
#ifdef SLANG_HLSL_ENABLE_NVAPI
#include "nvHLSLExtns.h"
#endif

#ifndef __DXC_VERSION_MAJOR
// warning X3557: loop doesn't seem to do anything, forcing loop to unroll
#pragma warning(disable : 3557)
#endif

struct SLANG_ParameterGroup_SkinUniforms_0
{
    float4 u_skin_time_0;
    float4 u_skin_param0_0;
    float4 u_skin_param1_0;
    float4 u_skin_uv_rect_0;
    float4 u_skin_audio_0;
};

cbuffer SkinUniforms_0 : register(b0)
{
    SLANG_ParameterGroup_SkinUniforms_0 SkinUniforms_0;
}
Texture2D<float4 > s_audioTexture_0 : register(t1);

SamplerState s_audioSampler_0 : register(s1);

float sampleAudioSpectrum_0(float freq_0)
{
    return s_audioTexture_0.Sample(s_audioSampler_0, float2(clamp(freq_0, 0.0f, 1.0f), 0.25f)).x;
}

float4 premultiply_0(float4 straightColor_0)
{
    float4 c_0 = clamp(straightColor_0, (float4)0.0f, (float4)1.0f);
    float _S1 = c_0.w;
    return float4(c_0.xyz * _S1, _S1);
}

float4 effect_0(float2 uv_0, float4 colorMul_0, float4 colorAdd_0)
{
    float3 accent_0 = SkinUniforms_0.u_skin_param0_0.xyz;
    float intensity_0 = SkinUniforms_0.u_skin_param0_0.w * colorMul_0.w;
    float2 _S2 = float2(SkinUniforms_0.u_skin_time_0.z / max(SkinUniforms_0.u_skin_time_0.w, 1.0f), 1.0f);
    float dist_0 = length((uv_0 - SkinUniforms_0.u_skin_param1_0.xy) * _S2);
    float sun_0 = exp(- dist_0 * dist_0 * 3.7999999523162842f) * (0.10000000149011612f + 0.18000000715255737f * SkinUniforms_0.u_skin_audio_0.x);
    float2 p0_0 = SkinUniforms_0.u_skin_param1_0.zw;
    float2 d0_0 = (uv_0 - p0_0) * _S2;
    float2 d1_0 = (uv_0 - (float2(1.0f, 0.93999999761581421f) - p0_0)) * _S2;
    float wash0_0 = exp(- dot(d0_0, d0_0) * 2.5999999046325684f) * (0.079999998211860657f + 0.14000000059604645f * SkinUniforms_0.u_skin_audio_0.y);
    float wash1_0 = exp(- dot(d1_0, d1_0) * 2.7999999523162842f) * (0.070000000298023224f + 0.11999999731779099f * SkinUniforms_0.u_skin_audio_0.z);
    float band_0 = (uv_0.y - 0.87999999523162842f) * 9.0f;
    float ribbon_0;
    if((abs(band_0)) < 2.7999999523162842f)
    {
        ribbon_0 = exp(- band_0 * band_0) * sampleAudioSpectrum_0(clamp(uv_0.x * 0.85000002384185791f + 0.05000000074505806f, 0.0f, 1.0f)) * 0.2199999988079071f;
    }
    else
    {
        ribbon_0 = 0.0f;
    }
    return premultiply_0(float4(saturate(accent_0 * (sun_0 + ribbon_0) + lerp(accent_0, float3(1.0f, 0.77999997138977051f, 0.31999999284744263f), (float3)0.34999999403953552f) * wash0_0 + lerp(accent_0, float3(0.2199999988079071f, 0.68000000715255737f, 0.87999999523162842f), (float3)0.44999998807907104f) * wash1_0 + (frac(52.982917785644531f * frac(dot(floor(uv_0 * SkinUniforms_0.u_skin_time_0.zw), float2(0.067110560834407806f, 0.0058371499180793762f)))) - 0.5f) / 255.0f), saturate((sun_0 + wash0_0 + wash1_0 + ribbon_0) * 0.64999997615814209f * intensity_0)));
}

struct VsOut_0
{
    float4 v_color0_0 : COLOR0;
    float4 v_color1_0 : COLOR1;
    float2 v_texcoord0_0 : TEXCOORD0;
};

float4 main(VsOut_0 input_0) : SV_TARGET
{
    if((SkinUniforms_0.u_skin_time_0.y) < -1.0f)
    {
        return SkinUniforms_0.u_skin_param0_0 + SkinUniforms_0.u_skin_param1_0 + SkinUniforms_0.u_skin_uv_rect_0 + SkinUniforms_0.u_skin_audio_0;
    }
    return effect_0(input_0.v_texcoord0_0, input_0.v_color0_0, input_0.v_color1_0);
}


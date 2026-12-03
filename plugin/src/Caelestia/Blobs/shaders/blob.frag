#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float paddedX;
    float paddedY;
    float paddedW;
    float paddedH;
    float smoothFactor;
    int rectCount;
    int myIndex;
    vec4 color;
    int hasInverted;
    float invertedRadius;
    vec4 invertedOuter;
    vec4 invertedInner;
    vec4 rectData[80];
    vec4 glassParams;      // x: enabled, y: specular, z: bevelPx, w: chromatic
    vec4 glassBorderColor; // rgb: specular tint, a: border opacity
    vec4 backdropMetrics;   // x: screenW, y: screenH, z: texW, w: texH
    vec4 refractParams;     // x: refractStrengthPx, y: refractMix, z: hasBackdrop, w: frostLod
    vec4 interactiveParams; // x: pointerX, y: pointerY, z: pointerActive, w: audioBeat
};

layout(binding = 1) uniform sampler2D backdropTex;

vec2 screenToBackdropUV(vec2 p) {
    vec2 uv = p / max(backdropMetrics.xy, vec2(1.0));
    float screenAspect = backdropMetrics.x / max(backdropMetrics.y, 1.0);
    float texAspect = backdropMetrics.z / max(backdropMetrics.w, 1.0);
    if (texAspect > screenAspect) {
        float scale = screenAspect / texAspect;
        uv.x = (uv.x - 0.5) * scale + 0.5;
    } else {
        float scale = texAspect / screenAspect;
        uv.y = (uv.y - 0.5) * scale + 0.5;
    }
    return clamp(uv, vec2(0.001), vec2(0.999));
}

vec3 sampleFrostedBackdrop(vec2 p, float lod) {
    return textureLod(backdropTex, screenToBackdropUV(p), lod).rgb;
}

float sdRoundedBox(vec2 p, vec2 center, vec2 halfSize, float radius) {
    vec2 d = abs(p - center) - halfSize + vec2(radius);
    return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

float sdRoundedBox4(vec2 p, vec2 center, vec2 halfSize, vec4 r) {
    // r = (topRight, bottomRight, bottomLeft, topLeft)
    p -= center;
    r.xy = (p.x > 0.0) ? r.xy : r.wz;
    r.x  = (p.y > 0.0) ? r.y : r.x;
    vec2 q = abs(p) - halfSize + r.x;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r.x;
}

float sdBox(vec2 p, vec2 center, vec2 halfSize) {
    vec2 d = abs(p - center) - halfSize;
    return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

float smin(float a, float b, float k) {
    // Circular smooth min — the blend fillet is a true circular arc of radius k,
    // tangent to both surfaces (not a polynomial/squircle curve). Deviates from
    // min(a, b) only in the corner region where BOTH a < k and b < k (unlike the
    // cubic it replaced, which deviated over the whole band |a - b| < k). Always
    // <= min(a, b); max blend depth at a == b is (sqrt(2) - 1) * k. It is C1 but
    // not C2 at the support boundary, so a circular-arc fillet shows the usual
    // line-meets-arc curvature step — by design, that is the "circular" look.
    return max(k, min(a, b)) - length(max(vec2(k) - vec2(a, b), vec2(0.0)));
}

float smax(float a, float b, float k) {
    // Circular smooth max — dual of smin: -smin(-a, -b, k). Always >= max(a, b).
    return min(-k, max(a, b)) + length(max(vec2(a, b) + vec2(k), vec2(0.0)));
}

float smaxSharpA(float a, float b, float k) {
    // Circular smax variant that keeps a's boundary sharp (no inward rounding at
    // a = 0). Used for the frame outer edge so it always fills to the edges.
    float sm = min(-k, max(a, b)) + length(max(vec2(a, b) + vec2(k), vec2(0.0)));
    float blend = (sm - max(a, b)) * smoothstep(0.0, k * 0.5, -a);
    return max(a, b) + blend;
}

void main() {
    vec2 pixel = vec2(paddedX, paddedY) + qt_TexCoord0 * vec2(paddedW, paddedH);

    // Phase 1: compute per-rect SDF, track owner. We can't smin yet because excluded
    // pairs need to skip the smooth blend, which requires pairwise pass below.
    float dArr[16];
    int owner = -2;
    float minDist = 1e10;

    for (int i = 0; i < rectCount; i++) {
        vec4 rect = rectData[i * 5];         // cx, cy, hw, hh
        vec4 props = rectData[i * 5 + 1];    // excludeMask(int bits), offsetX, offsetY, minEig
        vec4 invDm = rectData[i * 5 + 2];    // inverse deform matrix
        vec4 sh = rectData[i * 5 + 3];       // screenHalfX, screenHalfY, 0, 0
        vec4 radii = rectData[i * 5 + 4];    // effective per-corner radii (tr, br, bl, tl)

        // Offset center for asymmetric deformation
        vec2 center = rect.xy + props.yz;

        // AABB early-out: skip rects far from this pixel
        vec2 extent = sh.xy + vec2(smoothFactor * 1.5);
        if (abs(pixel.x - center.x) > extent.x || abs(pixel.y - center.y) > extent.y) {
            dArr[i] = 1e10;
            continue;
        }

        // Apply pre-computed inverse deformation to the evaluation point
        mat2 invDeform = mat2(invDm.xy, invDm.zw);
        vec2 transformedPixel = center + invDeform * (pixel - center);

        // Use pre-computed effective per-corner radii
        float d = sdRoundedBox4(transformedPixel, center, rect.zw, radii);

        // Use pre-computed minimum eigenvalue for SDF correction
        d *= max(props.w, 0.01);

        // Scale SDF on the axis facing a nearby border to narrow the smin blend zone
        // in that direction only, without reducing k (which would cause sharp edges).
        if (hasInverted != 0) {
            vec2 screenHalf = sh.xy;

            float distY0 = (center.y + screenHalf.y) - (invertedInner.y - invertedInner.w);
            float distY1 = (invertedInner.y + invertedInner.w) - (center.y - screenHalf.y);
            float distX0 = (center.x + screenHalf.x) - (invertedInner.x - invertedInner.z);
            float distX1 = (invertedInner.x + invertedInner.z) - (center.x - screenHalf.x);

            // 0 = far from border, 1 = at border (max compression)
            float yProx = 1.0 - min(
                smoothstep(0.0, smoothFactor, distY0),
                smoothstep(0.0, smoothFactor, distY1)
            );
            float xProx = 1.0 - min(
                smoothstep(0.0, smoothFactor, distX0),
                smoothstep(0.0, smoothFactor, distX1)
            );

            // Smooth axis weights: gradient-based at corners, face-based inside.
            vec2 q = abs(pixel - center) - screenHalf;
            vec2 qp = max(q, vec2(0.0));
            float cornerLen = length(qp);

            // Gradient direction in corner region (smooth 90-degree rotation)
            float gradX = qp.x / max(cornerLen, 0.001);
            float gradY = qp.y / max(cornerLen, 0.001);

            // Smooth face weights for inside/edge (no hard branch)
            float faceY = smoothstep(-4.0, 4.0, q.y - q.x);
            float faceX = 1.0 - faceY;

            // Blend: gradient in corner region, face-based inside
            float t = smoothstep(0.0, 2.0, cornerLen);
            float xWeight = mix(faceX, gradX, t);
            float yWeight = mix(faceY, gradY, t);

            float boost = 3.0;
            float scale = 1.0 + (xProx * xWeight + yProx * yWeight) * boost;
            d *= scale;
        }

        dArr[i] = d;
        if (d < smoothFactor && d < minDist) {
            minDist = d;
            owner = i;
        }
    }

    // Phase 2: hard-min baseline over all rects.
    float mergedSdf = 1e10;
    for (int i = 0; i < rectCount; i++) {
        mergedSdf = min(mergedSdf, dArr[i]);
    }

    // Phase 3: pair-wise smin contributions, skipping excluded pairs. Pair smin <= min,
    // so taking the min over all non-excluded pair smins gives the smoothly-merged SDF.
    for (int i = 0; i < rectCount; i++) {
        if (dArr[i] >= 1e9)
            continue;
        int excludeMask = floatBitsToInt(rectData[i * 5 + 1].x);
        for (int j = i + 1; j < rectCount; j++) {
            if (dArr[j] >= 1e9)
                continue;
            if ((excludeMask & (1 << j)) != 0)
                continue;
            // Circular smin deviates from min only where BOTH dArr are < smoothFactor.
            if (max(dArr[i], dArr[j]) >= smoothFactor)
                continue;
            mergedSdf = min(mergedSdf, smin(dArr[i], dArr[j], smoothFactor));
        }
    }

    if (hasInverted != 0) {
        float dOuter = sdBox(pixel, invertedOuter.xy, invertedOuter.zw) - 1.0;
        float dInner = sdRoundedBox(pixel, invertedInner.xy, invertedInner.zw, invertedRadius);

        // Border sinks: track the opposite rect edge, clamped to border thickness
        float innerTop = invertedInner.y - invertedInner.w;
        float innerBot = invertedInner.y + invertedInner.w;
        float innerLeft = invertedInner.x - invertedInner.z;
        float innerRight = invertedInner.x + invertedInner.z;
        float outerTop = invertedOuter.y - invertedOuter.w;
        float outerBot = invertedOuter.y + invertedOuter.w;
        float outerLeft = invertedOuter.x - invertedOuter.z;
        float outerRight = invertedOuter.x + invertedOuter.z;

        float sinkValue = 0.0;
        for (int i = 0; i < rectCount; i++) {
            vec4 rect = rectData[i * 5];
            vec4 sinkProps = rectData[i * 5 + 1];
            vec2 sinkSh = rectData[i * 5 + 3].xy;

            // Screen-space center (with offset) and pre-computed AABB half-extents
            vec2 ctr = rect.xy + sinkProps.yz;

            // Sink onset / residual overlap: how far a rect must penetrate the border before
            // the inner wall recedes to form its pocket. Too low and the wall recedes faster
            // than the junction can stay convex, denting the inner edge inward near the rect's
            // (squared) corners; too high and the rect nestles too deep before the wall yields.
            // Tuned between the old cubic blend depth (k/6, too shallow) and the circular blend
            // depth ((sqrt2-1)k): half the circular smin gap-closing distance, (2-sqrt2)k/2.
            float preOff = smoothFactor * (2.0 - sqrt(2.0)) * 0.5;

            // Top border: track rect's BOTTOM edge, only within border thickness
            float topPen = clamp(innerTop - (ctr.y + sinkSh.y) - preOff, 0.0, innerTop - outerTop);

            // Bottom border: track rect's TOP edge
            float botPen = clamp((ctr.y - sinkSh.y) - innerBot - preOff, 0.0, outerBot - innerBot);

            // Left border: track rect's RIGHT edge
            float leftPen = clamp(innerLeft - (ctr.x + sinkSh.x) - preOff, 0.0, innerLeft - outerLeft);

            // Right border: track rect's LEFT edge
            float rightPen = clamp((ctr.x - sinkSh.x) - innerRight - preOff, 0.0, outerRight - innerRight);

            // Lateral distance from pixel to rect's extent along each edge
            float hLat = max(abs(pixel.x - ctr.x) - sinkSh.x, 0.0);
            float vLat = max(abs(pixel.y - ctr.y) - sinkSh.y, 0.0);

            // Perpendicular proximity: full strength in border, fade inside inner area
            float topZone = 1.0 - smoothstep(innerTop, innerTop + smoothFactor, pixel.y);
            float botZone = smoothstep(innerBot - smoothFactor, innerBot, pixel.y);
            float leftZone = 1.0 - smoothstep(innerLeft, innerLeft + smoothFactor, pixel.x);
            float rightZone = smoothstep(innerRight - smoothFactor, innerRight, pixel.x);

            float s = smoothFactor * 2.0;
            float sink = max(
                max(topPen * smoothstep(s, 0.0, hLat) * topZone,
                    botPen * smoothstep(s, 0.0, hLat) * botZone),
                max(leftPen * smoothstep(s, 0.0, vLat) * leftZone,
                    rightPen * smoothstep(s, 0.0, vLat) * rightZone)
            );
            sinkValue = max(sinkValue, sink);
        }

        dInner -= sinkValue;

        // The circular smax fillet has radius kFrame; when it exceeds the border thickness
        // it can't complete inside the border, so the sharp outer-box term bleeds onto the
        // inner edge and bulges the inner corners (worst when thickness < smoothFactor — the
        // default border is thinner than the blend radius). Clamp kFrame to the thinnest side
        // so the inner edge stays a clean constant-radius arc. Each inner corner is bounded by
        // its thinner adjacent side, so the global min is correct for every corner.
        float minThick = min(min(innerTop - outerTop, outerBot - innerBot),
                             min(innerLeft - outerLeft, outerRight - innerRight));
        float kFrame = clamp(min(smoothFactor, minThick - 1.0), 1.0, smoothFactor);
        float dFrame = smaxSharpA(dOuter, -dInner, kFrame);

        mergedSdf = smin(mergedSdf, dFrame, smoothFactor);
        if (dFrame < minDist) {
            owner = -1;
        }
    }

    // Compute screen-space derivatives before any discard so 2x2 quad derivatives stay artifact-free
    float fw = max(fwidth(mergedSdf), 0.5);
    vec2 sdfGrad = vec2(dFdx(mergedSdf), dFdy(mergedSdf));

    bool glassOn = glassParams.x >= 0.5;

    // Each renderer only outputs pixels it owns.
    // In Liquid Glass mode, strict ownership avoids double-blending semi-transparent blend zones.
    if (glassOn) {
        if (owner != myIndex)
            discard;
    } else {
        if (owner != myIndex && mergedSdf > smoothFactor)
            discard;
    }

    float coverage = 1.0 - smoothstep(-fw, fw, mergedSdf);

    if (!glassOn) {
        if (coverage <= 0.001)
            discard;
        fragColor = vec4(color.rgb * coverage, coverage) * qt_Opacity;
        return;
    }

    // Zero-cost SDF ambient drop shadow outside the glass edge (replaces full-screen MultiEffect FBO!)
    if (mergedSdf > fw) {
        float shadowDist = mergedSdf;
        float shadowAlpha = exp(-shadowDist * 0.14) * 0.34 * smoothstep(24.0, 0.0, shadowDist);
        if (shadowAlpha <= 0.004)
            discard;
        fragColor = vec4(0.0, 0.0, 0.0, shadowAlpha) * qt_Opacity;
        return;
    }

    // --- Lucidia Optimized Optical Refraction Liquid Glass ---
    float specularStrength = glassParams.y;
    float bevelWidth = max(glassParams.z, 6.0);
    float chromaticStrength = glassParams.w;
    float refractStrength = refractParams.x;
    float refractMix = refractParams.y;
    bool hasBackdrop = refractParams.z >= 0.5;
    float frostLod = max(0.5, refractParams.w);

    // Distance inward from the curved glass edge (0 at edge, 1 deep inside)
    float distIn = max(-mergedSdf, 0.0);
    float bevelNorm = clamp(distIn / bevelWidth, 0.0, 1.0);

    // FAST PATH: Flat interior pixels (~85-90% of screen area) skip all 3D normal/specular/prism math!
    // Single hardware mipmap fetch + vibrancy + glass tint = huge FPS win on integrated GPUs.
    if (bevelNorm >= 0.999) {
        vec3 bodyRgb = color.rgb;
        float bodyAlpha = color.a;
        if (hasBackdrop) {
            vec3 baseSample = sampleFrostedBackdrop(pixel, frostLod);
            float luma = dot(baseSample, vec3(0.299, 0.587, 0.114));
            vec3 vibrant = mix(vec3(luma), baseSample, 1.24);
            float colorLuma = dot(color.rgb, vec3(0.299, 0.587, 0.114));
            float tintAmt = colorLuma > 0.55
                ? clamp(color.a * 0.85, 0.50, 0.68)
                : clamp(color.a * 0.40, 0.05, 0.18);
            bodyRgb = mix(vibrant, color.rgb, tintAmt);
            bodyAlpha = mix(color.a, colorLuma > 0.55 ? 0.88 : 0.80, refractMix);
        }
        float outA = bodyAlpha * coverage;
        fragColor = vec4(bodyRgb * outA, outA) * qt_Opacity;
        return;
    }

    // CURVED BEVEL PATH: Full Snell-inspired optical lens refraction + RGB dispersion + specular rim
    float gradLen = length(sdfGrad);
    vec2 normal2D = gradLen > 1e-4 ? (sdfGrad / gradLen) : vec2(0.0, -1.0);

    // Smooth cubic convex dome curvature for liquid-smooth glass edges
    float invB = 1.0 - bevelNorm;
    float curve = invB * invB * (0.45 + 0.55 * invB);
    vec3 normal3D = normalize(vec3(normal2D * curve * 0.94, sqrt(max(0.03, 1.0 - curve * curve * 0.88))));

    // Directional key light (top-left) + opposing caustic rim bounce (bottom-right)
    vec3 keyLight = normalize(vec3(-0.62, -0.72, 0.34));
    vec3 bounceLight = normalize(vec3(0.62, 0.72, 0.42));

    float keySpec = pow(max(dot(normal3D, keyLight), 0.0), 7.5);
    float bounceSpec = pow(max(dot(normal3D, bounceLight), 0.0), 9.5) * 0.48;

    // Subtle grazing Fresnel sheen along the curved rim
    float fresnel = pow(1.0 - clamp(normal3D.z, 0.0, 1.0), 2.2);
    float bevelGlow = curve * fresnel * specularStrength * 0.25;

    // Razor-thin directional specular rim hairline + cursor-tracked shimmer + audio-reactive beat glow
    float rimMask = smoothstep(-1.75, -0.2, mergedSdf) * smoothstep(0.55, -0.15, mergedSdf);
    float rimDir = 0.14
        + 0.74 * pow(max(dot(normal2D, normalize(vec2(-0.65, -0.75))), 0.0), 1.35)
        + 0.40 * pow(max(dot(normal2D, normalize(vec2(0.65, 0.75))), 0.0), 1.55);

    // Cursor-tracked optical rim shimmer (follows pointer smoothly along curved glass edges!)
    float ptrDist = length(pixel - interactiveParams.xy);
    float ptrGlow = exp(-ptrDist * 0.009) * interactiveParams.z;
    float beatGlow = interactiveParams.w * 0.55;

    float rimStrength = rimMask * (glassBorderColor.a * (rimDir + beatGlow) + ptrGlow * 0.75);

    vec3 refractedRgb = color.rgb;
    float outAlpha = color.a;

    if (hasBackdrop) {
        // Curved lens inward magnification/bending along SDF normal
        vec2 refractDisp = -normal2D * refractStrength * curve;

        // Crystal-sharp refractive lensing at the rim, smoothly blending into interior mipmap frost
        float localLod = mix(0.25, frostLod, smoothstep(0.06, 0.85, bevelNorm));

        // Real RGB chromatic prism dispersion along curved glass corners & metaball fillets
        float dispScale = chromaticStrength * 0.40 * curve;
        vec3 baseSample = sampleFrostedBackdrop(pixel + refractDisp, localLod);
        if (dispScale > 0.01) {
            float rCh = textureLod(backdropTex, screenToBackdropUV(pixel + refractDisp * (1.0 + dispScale)), 0.35).r;
            float bCh = textureLod(backdropTex, screenToBackdropUV(pixel + refractDisp * (1.0 - dispScale)), 0.35).b;
            float edgeBlend = smoothstep(0.02, 0.30, curve);
            baseSample.r = mix(baseSample.r, rCh, edgeBlend * 0.92);
            baseSample.b = mix(baseSample.b, bCh, edgeBlend * 0.92);
        }

        // Apple-style glass vibrancy
        float luma = dot(baseSample, vec3(0.299, 0.587, 0.114));
        vec3 vibrant = mix(vec3(luma), baseSample, 1.24);

        float colorLuma = dot(color.rgb, vec3(0.299, 0.587, 0.114));
        float tintAmt = colorLuma > 0.55
            ? clamp(color.a * 0.85, 0.50, 0.68)
            : clamp(color.a * 0.40, 0.05, 0.18);
        refractedRgb = mix(vibrant, color.rgb, tintAmt);
        outAlpha = mix(color.a, colorLuma > 0.55 ? 0.88 : 0.80, refractMix);
    }

    float specEnergy = (keySpec + bounceSpec) * specularStrength * 0.56 + bevelGlow + ptrGlow * curve * 0.32 + beatGlow * curve * 0.22;
    float highlightAlpha = clamp(specEnergy + rimStrength, 0.0, 0.94);

    vec3 glassRgb = mix(refractedRgb, glassBorderColor.rgb, clamp(highlightAlpha * 0.80, 0.0, 0.90));
    float finalAlpha = clamp(outAlpha + highlightAlpha * 0.40, outAlpha, 0.94) * coverage;

    fragColor = vec4(glassRgb * finalAlpha, finalAlpha) * qt_Opacity;
}

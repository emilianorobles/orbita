#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// La luna de "Respira con la luna" (#19, D-071): una esfera con cráteres y
// mares que gira sobre sí misma. La luz va pegada a la luna, así al girar se
// ve su cara iluminada y su cara oscura: al inhalar la luz entra por la
// derecha y al exhalar sale también por la derecha, como las fases reales.
//
// Todo se calcula por píxel, sin texturas: cada píxel es un punto de la
// esfera, se gira al marco de la luna y ahí se buscan cráteres y mares.

// MARK: - Ruido

static float hash31(float3 p) {
    p = fract(p * 0.3183099 + 0.1);
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

static float noise3(float3 x) {
    float3 i = floor(x);
    float3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash31(i + float3(0, 0, 0)), hash31(i + float3(1, 0, 0)), f.x),
                   mix(hash31(i + float3(0, 1, 0)), hash31(i + float3(1, 1, 0)), f.x), f.y),
               mix(mix(hash31(i + float3(0, 0, 1)), hash31(i + float3(1, 0, 1)), f.x),
                   mix(hash31(i + float3(0, 1, 1)), hash31(i + float3(1, 1, 1)), f.x), f.y), f.z);
}

static float fbm(float3 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; i++) {
        value += amplitude * noise3(p);
        p *= 2.03;
        amplitude *= 0.5;
    }
    return value;
}

// MARK: - Cráteres

// Unos cuantos cráteres grandes a mano: dirección del centro y radio angular.
constant float4 craters[8] = {
    float4( 0.20, -0.55,  0.80, 0.15),  // uno brillante y joven, como Tycho
    float4(-0.45,  0.30,  0.84, 0.20),
    float4( 0.55,  0.45,  0.70, 0.11),
    float4(-0.75, -0.35,  0.55, 0.13),
    float4( 0.90,  0.20, -0.38, 0.17),
    float4(-0.85,  0.40, -0.35, 0.12),
    float4( 0.10, -0.30, -0.95, 0.19),
    float4( 0.50, -0.70, -0.50, 0.11),
};

/// Un cráter: hunde el fondo (la pared mira al centro), levanta un borde
/// suave (mira hacia afuera) y oscurece un poco el piso. `d` es la distancia
/// al centro en radios del cráter y `outward` la dirección hacia afuera.
static void crater(float d, float3 outward, float depth, thread float3 &normal, thread float &albedo) {
    if (d > 1.35) { return; }
    float wall = d < 1.0 ? -depth * smoothstep(0.0, 1.0, d) : 0.0;
    float rim = depth * 0.6 * exp(-pow((d - 1.08) / 0.13, 2.0));
    normal += outward * (wall + rim);
    albedo += d < 1.0 ? -0.05 * (1.0 - d * d) : 0.0;
    albedo += 0.025 * exp(-pow((d - 1.0) / 0.08, 2.0));
}

/// Campo de cráteres chicos: una rejilla 3D con, a lo mucho, un cráter por
/// celda, de tamaño al azar. `density` es la parte de celdas que tienen uno.
static void craterField(float3 p, float frequency, float density, float depth, thread float3 &normal, thread float &albedo) {
    float3 q = p * frequency;
    float3 cell = floor(q);
    for (int x = -1; x <= 1; x++)
    for (int y = -1; y <= 1; y++)
    for (int z = -1; z <= 1; z++) {
        float3 c = cell + float3(x, y, z);
        float h = hash31(c);
        if (h > density) { continue; }
        float3 center = c + float3(hash31(c + 1.7), hash31(c + 3.1), hash31(c + 5.3));
        float radius = 0.22 + 0.3 * hash31(c + 7.9);
        float3 v = q - center;
        float d = length(v) / radius;
        float3 tangent = v - p * dot(v, p);
        crater(d, normalize(tangent + 1e-5), depth, normal, albedo);
    }
}

// MARK: - Luna

/// - `size`: tamaño de la vista en puntos.
/// - `angle`: cuánto ha girado la luna, en radianes. 0 = nueva (cara oscura
///   al frente), π = llena, 2π = nueva otra vez.
/// - `tint`: color de la luz (el `starLight` de Órbita).
[[ stitchable ]] half4 moon(float2 position, half4 color, float2 size, float angle, half4 tint) {
    float radius = min(size.x, size.y) * 0.5;
    float2 uv = (position - size * 0.5) / radius;
    float r2 = dot(uv, uv);
    // Medio píxel de borde suave.
    float edge = 1.5 / radius;
    if (r2 > (1.0 + edge) * (1.0 + edge)) { return half4(0); }

    // Punto de la esfera visto de frente (y hacia arriba, z hacia ti).
    float3 n = float3(uv.x, -uv.y, sqrt(max(0.0, 1.0 - r2)));

    // Al marco de la luna: gira sobre su eje vertical, un poco inclinado
    // para que los cráteres no corran en línea recta.
    float tilt = 0.25;
    float3 t = float3(n.x, n.y * cos(tilt) - n.z * sin(tilt), n.y * sin(tilt) + n.z * cos(tilt));
    float ca = cos(angle);
    float sa = sin(angle);
    float3 p = float3(t.x * ca + t.z * sa, t.y, -t.x * sa + t.z * ca);

    // Mares: manchas grandes, oscuras y lisas, con borde irregular.
    float maria = smoothstep(0.40, 0.54, fbm(p * 1.0 + 3.1));
    // Textura fina del suelo; en los mares casi no hay.
    float detail = fbm(p * 11.0);
    float albedo = 0.80 + 0.16 * (detail - 0.5) * (1.0 - 0.6 * maria) - 0.46 * maria;

    // Cráteres: los grandes a mano y muchos chicos, menos en los mares.
    float3 normal = p;
    for (int i = 0; i < 8; i++) {
        float3 c = normalize(craters[i].xyz);
        float d = acos(clamp(dot(p, c), -1.0, 1.0)) / craters[i].w;
        crater(d, normalize(p - c * dot(p, c) + 1e-5), 0.45, normal, albedo);
    }
    // Uno joven y brillante, con rayos que salen de él.
    float3 young = normalize(craters[0].xyz);
    float youngD = acos(clamp(dot(p, young), -1.0, 1.0)) / craters[0].w;
    float rays = pow(noise3(normalize(p - young * dot(p, young) + 1e-5) * 9.0), 3.0);
    albedo += 0.10 * exp(-youngD * 0.35) * rays + 0.08 * exp(-pow(youngD / 0.9, 2.0));
    craterField(p, 7.0, 0.55 * (1.0 - 0.7 * maria), 0.35, normal, albedo);
    craterField(p, 16.0, 0.45 * (1.0 - 0.7 * maria), 0.25, normal, albedo);
    normal = normalize(normal);

    // La luz viene del lado -z de la luna (su cara iluminada), un poco desde
    // arriba y la derecha: así los cráteres tienen sombra aun con luna llena.
    float3 light = normalize(float3(0.22, 0.30, -1.0));
    float lambert = dot(normal, light);
    // Qué tan de frente está ese punto a la luz, sin los cráteres: marca el
    // terminador, que se ve suave y no como un corte.
    float day = smoothstep(-0.06, 0.18, dot(p, light));
    // Superficie mate: la luna se ve casi pareja de frente, como la real.
    float lit = day * clamp(0.35 + 0.75 * lambert, 0.0, 1.15);
    // Un poco más oscura en el borde.
    float limb = mix(0.78, 1.0, sqrt(n.z));

    // Gris cálido: el color de las estrellas de Órbita, apagado.
    float3 surface = mix(float3(0.62, 0.62, 0.64), float3(tint.rgb), 0.45);
    float3 bright = surface * albedo * lit * limb;
    // La cara oscura se alcanza a ver con la luz que refleja la Tierra: azul
    // grisácea, tenue, con sus cráteres apenas marcados.
    float earth = clamp(0.55 + 0.6 * dot(normal, -light), 0.0, 1.0);
    float3 earthshine = float3(0.30, 0.33, 0.46) * 0.42 * albedo * earth * (1.0 - day) * limb;
    float3 rgb = bright + earthshine;

    float alpha = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, sqrt(r2));
    return half4(half3(rgb) * half(alpha), half(alpha));
}

#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uPower; // 0 apagada, 1 encendida; más de 1, avivada
uniform vec3 uOuter;
uniform vec3 uMid;
uniform vec3 uCore;

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
  return (0.5 * noise(p) + 0.25 * noise(p * 2.03 + 17.0) + 0.125 * noise(p * 4.1 + 31.0)) / 0.875;
}

// Cuánto se mete un punto dentro de una llama de alto 1: 1 en su eje, 0 en el borde.
float flame(vec2 q, float seed) {
  float y = clamp(q.y, 0.0, 1.0);
  float slow = fbm(vec2(q.x * 2.2 + seed, q.y * 1.7 - uTime * 1.3));
  float fast = fbm(vec2(q.x * 5.0 - seed, q.y * 3.2 - uTime * 2.6));
  float x = q.x + ((slow - 0.5) * 0.62 + (fast - 0.5) * 0.22) * smoothstep(0.05, 0.9, q.y);
  float radius = 0.3 * sin(3.14159 * pow(y, 0.55));
  float inside = (radius - abs(x)) / 0.3;
  // Por arriba se deshilacha en lenguas que se sueltan.
  inside += (fast - 0.56) * 1.5 * smoothstep(0.35, 1.1, q.y);
  return inside - 4.0 * max(0.0, -q.y) - 2.5 * max(0.0, q.y - 1.12);
}

void main() {
  // En altos de llama encendida, desde su base: el lienzo mide 1.7 y deja aire para avivarse.
  vec2 frag = FlutterFragCoord().xy;
  vec2 p = vec2(frag.x - 0.5 * uSize.x, 0.95 * uSize.y - frag.y) * 1.7 / uSize.y;
  float width = mix(0.6, 1.05, min(uPower, 1.0)) * (1.0 + 0.12 * max(0.0, uPower - 1.0));
  vec2 q = vec2(p.x / width, p.y / sqrt(max(uPower, 0.0001)));

  float outer = flame(q, 0.0);
  float mid = flame(vec2(q.x / 0.74, (q.y - 0.015) / 0.76), 7.3);
  float core = flame(vec2(q.x / 0.46, (q.y - 0.03) / 0.5), 13.7);

  vec3 color = mix(uOuter, mix(uOuter, uMid, 0.55), smoothstep(0.0, 0.55, outer) * (1.0 - 0.5 * q.y));
  color = mix(color, mix(uMid, uCore, 0.35 * (1.0 - q.y)), smoothstep(0.0, 0.16, mid));
  color = mix(color, uCore, smoothstep(0.0, 0.3, core));

  float lit = smoothstep(0.0, 0.25, uPower);
  float alpha = smoothstep(0.0, 0.07, outer) * lit;
  float glow = exp(3.2 * min(outer, 0.0)) * 0.34 * lit * (1.0 - alpha);
  fragColor = vec4(color * alpha + uOuter * glow, alpha + glow * 0.55);
}

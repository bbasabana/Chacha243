uniform Cadre {
  mat4 vue;
  vec4 oeil;
  vec4 soleil;
  vec4 lumiere;
  vec4 ambHaut;
  vec4 ambBas;
  vec4 brume;
} cadre;
uniform sampler2D image;
uniform sampler2D bruit;
in vec2 v_uv;
in vec4 v_couleur;  // teinte, opacité
in vec4 v_effet;    // x : noirceur de l'orage, y : éclair, z : brume, w : mode (0 nuage, sa partie décimale le distingue des autres ; 1 lueur, 2 image, 3 bulle)
out vec4 frag_color;
void main() {
  vec4 t = texture(image, v_uv);
  if (v_effet.w > 2.5) {
    // Une bulle de verre : son bord brille, son cœur est teinté.
    vec2 q = v_uv * 2.0 - 1.0;
    float d2 = dot(q, q);
    if (d2 > 1.0) discard;
    vec3 n = vec3(q.x, -q.y, sqrt(1.0 - d2));
    float fr = pow(1.0 - n.z, 2.2);
    vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
    vec3 col = mix(v_couleur.rgb * (0.55 + 0.45 * n.y), mix(cadre.brume.rgb, cadre.ambHaut.rgb, clamp(r.y * 0.5 + 0.5, 0.0, 1.0)), 0.25 + 0.6 * fr);
    float hl = pow(max(dot(n, normalize(cadre.soleil.xyz + vec3(0.0, 0.0, 1.0))), 0.0), 70.0);
    float hb = pow(max(dot(n, normalize(vec3(0.5, -0.6, 0.6))), 0.0), 18.0) * 0.35;
    col += vec3(1.0) * (hl * 1.6 + hb);
    float a = clamp(v_couleur.a * (0.55 + 0.45 * fr) + hl + hb * 0.5, 0.0, 1.0) * smoothstep(1.0, 0.96, d2);
    frag_color = vec4(col * a, a);
    return;
  }
  if (v_effet.w > 0.5) {
    if (v_effet.w > 1.5) { frag_color = vec4(t.rgb * v_couleur.rgb, 1.0) * t.a * v_couleur.a; return; }
    vec2 q = v_uv * 2.0 - 1.0;
    float g = max(0.0, 1.0 - dot(q, q));
    g = g * g * (0.5 + 0.5 * g);
    frag_color = vec4(v_couleur.rgb * g * v_couleur.a, g * v_couleur.a * v_effet.x);
    return;
  }
  // Le nuage vit : ses volutes roulent et bourgeonnent. Deux images décalées se relaient pour que ça ne s'arrête jamais.
  float temps = cadre.oeil.w;
  vec2 q0 = v_uv * vec2(2.2, 2.9) + v_effet.w * vec2(7.3, 3.1);
  vec4 b1 = texture(bruit, q0 + vec2(temps * 0.006, temps * 0.010));
  vec4 b2 = texture(bruit, q0 * 2.7 - vec2(temps * 0.013, -temps * 0.021));
  vec2 flux = (vec2(b1.g + b1.a, b1.a + b2.g) - 1.0) * vec2(0.075, 0.060) + vec2(0.0, 0.010);
  // Près du bord de son image, le nuage ne se déforme plus : sinon son pied serait coupé net.
  vec2 cel = fract(v_uv * vec2(2.0, 4.0));
  cel = min(cel, 1.0 - cel);
  flux *= smoothstep(0.0, 0.10, cel.x) * smoothstep(0.02, 0.24, cel.y);
  float f0 = fract(temps * 0.11 + v_effet.w * 3.0);
  float f1 = fract(f0 + 0.5);
  vec4 t0 = texture(image, v_uv + flux * (f0 - 0.5));
  vec4 t1 = texture(image, v_uv + flux * (f1 - 0.5));
  t = mix(t0, t1, abs(1.0 - 2.0 * f0));
  // L'image est multipliée par sa transparence : on retrouve la vraie couleur, sans le noir caché autour du nuage.
  t.rgb = clamp(t.rgb / max(t.a, 0.02), 0.0, 1.0);
  // Le bord s'effiloche et se reforme.
  t.a = clamp(t.a - (1.0 - t.a) * max(b2.a - 0.30, 0.0) * 0.9 * step(0.001, t.a), 0.0, 1.0);
  float noir = v_effet.x;
  vec3 sol = cadre.lumiere.rgb * cadre.soleil.w * t.r * mix(0.86, 0.20, noir);
  vec3 ciel = cadre.ambHaut.rgb * (0.28 + 0.72 * t.g) * mix(1.0, 0.34, noir);
  vec3 bas = cadre.ambBas.rgb * (1.0 - t.g) * mix(0.45, 0.10, noir);
  vec3 col = (sol + ciel + bas) * v_couleur.rgb;
  col += cadre.lumiere.rgb * t.b * 0.10 * (1.0 - noir);
  // Le bord mince laisse passer la lumière : il est plus clair que le cœur.
  col += (cadre.lumiere.rgb * 0.34 + cadre.ambHaut.rgb * 0.30) * cadre.soleil.w * (1.0 - smoothstep(0.15, 0.95, t.a)) * (1.0 - 0.85 * noir);
  float e = v_effet.y;
  col += vec3(0.72, 0.80, 1.0) * e * (0.35 + 1.1 * (1.0 - t.g)) * (0.35 + 0.65 * t.a);
  col = col / (1.0 + max(col - 0.75, vec3(0.0)) * 0.7);
  col = pow(max(col, vec3(0.0)), vec3(0.4545));
  col = mix(col, cadre.brume.rgb, v_effet.z);
  float a = smoothstep(0.12, 0.95, t.a) * v_couleur.a;
  frag_color = vec4(col * a, a);
}

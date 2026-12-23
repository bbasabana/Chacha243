uniform Cadre {
  mat4 vue;
  vec4 oeil;      // position de l'œil, w : temps
  vec4 soleil;    // direction vers le soleil, w : force
  vec4 lumiere;   // couleur du soleil
  vec4 ambHaut;   // lumière du ciel
  vec4 ambBas;    // lumière qui remonte
  vec4 brume;     // couleur, w : distance
} cadre;
uniform Objet {
  mat4 modele;
  vec4 teinte;    // couleur du sol, w : opacité
  vec4 effet;     // x : défilement, y : genre (0 terre et herbe, 1 eau, 2 forêt), z : taille du grain, w : temps
  vec4 coupe;     // seconde couleur, w : contraste
} objet;
uniform sampler2D image;
in vec3 v_monde;
in vec3 v_normale;
in vec4 v_couleur;
in vec2 v_uv;
in float v_coupe;
out vec4 frag_color;
void main() {
  vec3 dv = cadre.oeil.xyz - v_monde;
  float dist = length(dv);
  vec3 v = dv / dist;
  vec2 p = vec2(v_monde.x + objet.effet.x, v_monde.z) / objet.effet.z;
  // Sans mipmaps, le grain s'efface avec la distance : rien ne scintille à l'horizon.
  float rase = dist / (objet.effet.z * max(v.y, 0.02));
  float net = clamp(1.0 - rase * 0.10, 0.0, 1.0);
  float net2 = clamp(1.0 - rase * 0.018, 0.0, 1.0);
  vec4 g1 = texture(image, p);
  vec4 g2 = texture(image, p * 0.17 + 0.31);
  vec3 sol = cadre.lumiere.rgb * cadre.soleil.w;
  vec3 c;
  if (objet.effet.y > 0.5 && objet.effet.y < 1.5) {
    float t = objet.effet.w;
    vec4 a = texture(image, p * 1.3 + vec2(t * 0.021, t * 0.013));
    vec4 b = texture(image, p * 0.7 - vec2(t * 0.016, -t * 0.011));
    vec4 a2 = texture(image, p * 0.23 + vec2(t * 0.006, 0.0));
    vec3 n = normalize(vec3((a.r - b.a) * 0.42 * net + (a2.a - 0.5) * 0.10, 1.0, (a.a - b.r) * 0.42 * net + (a2.r - 0.5) * 0.10));
    float fr = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
    vec3 r = reflect(-v, n);
    vec3 ciel = mix(cadre.brume.rgb * cadre.brume.rgb * vec3(0.52, 0.62, 0.72), cadre.ambHaut.rgb, clamp(r.y * 1.6, 0.0, 1.0));
    vec3 eau = mix(objet.teinte.rgb, objet.coupe.rgb, g2.g);
    eau = eau * eau * (sol * 0.75 + cadre.ambHaut.rgb);
    float nh = max(dot(n, normalize(cadre.soleil.xyz + v)), 0.0);
    c = mix(eau, ciel, clamp(fr, 0.0, 0.62)) + sol * (pow(nh, 260.0) * 1.8 + pow(nh, 36.0) * 0.10);
  } else {
    float m = objet.effet.y > 1.5 ? smoothstep(0.45, 1.0, g2.g * 0.7 + g2.a * 0.45) : smoothstep(0.38, 0.62, g2.g);
    c = mix(objet.teinte.rgb, objet.coupe.rgb, m);
    float grain = objet.effet.y > 1.5 ? (g1.b - 0.42) * net + 0.02 : (g1.r - 0.5) * net;
    float large = (g2.a - 0.5) * net2;
    c *= 1.0 + objet.coupe.w * (grain * 1.5 + large * 0.7);
    c = c * c * (0.35 + 0.65 * c);
    c = c * (sol * max(cadre.soleil.y, 0.0) + cadre.ambHaut.rgb);
  }
  c = c / (1.0 + max(c - 0.72, vec3(0.0)) * 0.75);
  c = pow(max(c, vec3(0.0)), vec3(0.4545));
  float d = clamp(max(-v_monde.z, distance(v_monde.xz, cadre.oeil.xz) * 0.92) / max(cadre.brume.w, 1.0), 0.0, 1.0);
  c = mix(c, cadre.brume.rgb, d * d * (3.0 - 2.0 * d));
  float al = objet.teinte.a * v_couleur.a * 4.0;
  al = clamp(al, 0.0, 1.0);
  frag_color = vec4(c * al, al);
}

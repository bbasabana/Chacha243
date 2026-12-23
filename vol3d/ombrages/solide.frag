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
  vec4 teinte;    // multiplie la couleur, w : opacité
  vec4 effet;     // x : lueur propre, y : noirci, z : profondeur de brume, w : éclair
  vec4 coupe;
} objet;
uniform sampler2D image;
in vec3 v_monde;
in vec3 v_normale;
in vec4 v_couleur;
in vec2 v_uv;
in float v_coupe;
out vec4 frag_color;
void main() {
  vec4 t = texture(image, v_uv);
  if (t.a < 0.35 || v_coupe < 0.0) discard;
  if (objet.coupe.w > 0.5) {
    vec2 q = v_uv * 2.0 - 1.0;
    float o = max(0.0, 1.0 - dot(q, q));
    o = o * o * (3.0 - 2.0 * o) * objet.teinte.a;
    frag_color = vec4(objet.teinte.rgb * o, o);
    return;
  }
  float code = v_couleur.a * 4.0;
  vec3 c = t.rgb * v_couleur.rgb * objet.teinte.rgb;
  c = c * c * (0.35 + 0.65 * c) ;
  c = mix(c, vec3(0.018, 0.014, 0.012), objet.effet.y);
  vec3 n = normalize(v_normale);
  vec3 v = normalize(cadre.oeil.xyz - v_monde);
  if (dot(n, v) < 0.0) n = -n;
  vec3 l = cadre.soleil.xyz;
  float mat_ = step(code, 0.5);
  float metal = step(1.5, code) * step(code, 2.5);
  float verre = step(2.5, code) * step(code, 3.5);
  float emis = step(3.5, code);
  float ndl = dot(n, l);
  float diff = max(ndl, 0.0) * 0.88 + max(ndl * 0.5 + 0.5, 0.0) * 0.12;
  float haut = n.y * 0.5 + 0.5;
  vec3 amb = mix(cadre.ambBas.rgb, cadre.ambHaut.rgb, haut);
  vec3 sol = cadre.lumiere.rgb * cadre.soleil.w;
  vec3 r = reflect(-v, n);
  float rh = clamp(r.y * 1.4 + 0.35, 0.0, 1.0);
  vec3 ciel = mix(cadre.ambBas.rgb * 0.8, cadre.brume.rgb * cadre.brume.rgb, smoothstep(0.0, 0.42, rh));
  ciel = mix(ciel, cadre.ambHaut.rgb * 1.25, smoothstep(0.42, 1.0, rh));
  float fr = pow(1.0 - max(dot(n, v), 0.0), 5.0);
  vec3 h = normalize(l + v);
  float nh = max(dot(n, h), 0.0);
  float vernis = (1.0 - mat_) * (1.0 - emis);
  float spec = vernis * (pow(nh, 220.0) * 2.4 + pow(nh, 40.0) * 0.22) + mat_ * pow(nh, 12.0) * 0.03;
  float refl = vernis * (0.045 + 0.80 * fr) + metal * 0.34 + verre * 0.30;
  vec3 col = c * (sol * diff + amb) * (1.0 - metal * 0.45);
  col = mix(col, ciel, clamp(refl, 0.0, 0.92)) + sol * spec;
  col = mix(col, t.rgb * v_couleur.rgb * objet.teinte.rgb * 1.25, emis);
  col += c * objet.effet.x + vec3(0.75, 0.82, 1.0) * objet.effet.w * (0.25 + 0.5 * haut) * (0.2 + c);
  col += vec3(1.0, 0.86, 0.5) * objet.coupe.z * exp(-v_coupe * 0.45);
  col = col / (1.0 + max(col - 0.72, vec3(0.0)) * 0.75);
  col = pow(max(col, vec3(0.0)), vec3(0.4545));
  float d = clamp(objet.effet.z + max(0.0, -v_monde.z) / max(cadre.brume.w, 1.0), 0.0, 1.0);
  col = mix(col, cadre.brume.rgb, d * d * (3.0 - 2.0 * d));
  float a = objet.teinte.a;
  frag_color = vec4(col * a, a);
}

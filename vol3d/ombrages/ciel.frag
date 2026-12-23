uniform Cadre {
  mat4 vue;
  vec4 oeil;
  vec4 soleil;
  vec4 lumiere;
  vec4 ambHaut;
  vec4 ambBas;
  vec4 brume;
} cadre;
uniform Ciel {
  vec4 haut;
  vec4 milieu;
  vec4 bas;
  vec4 astre;    // x, y sur l'écran (0..1), rayon, largeur/hauteur
  vec4 astreCouleur;
  vec4 voile;    // la brume sous l'horizon, w : hauteur de l'horizon
} ciel;
uniform sampler2D image;
in vec2 v_uv;
in vec4 v_couleur;
in vec4 v_effet;
out vec4 frag_color;
void main() {
  float y = clamp(v_uv.y / max(ciel.voile.w, 0.05), 0.0, 1.0);
  vec3 c = y < 0.66 ? mix(ciel.haut.rgb, ciel.milieu.rgb, y / 0.66) : mix(ciel.milieu.rgb, ciel.bas.rgb, smoothstep(0.0, 1.0, (y - 0.66) / 0.34));
  vec2 d = (v_uv - ciel.astre.xy) * vec2(ciel.astre.w, 1.0);
  float r = length(d) / max(ciel.astre.z, 0.001);
  float g = exp(-r * 0.55) * 0.55 + exp(-r * 1.6) * 0.45;
  c += ciel.astreCouleur.rgb * g * ciel.astreCouleur.a * 0.55;
  c = mix(c, vec3(1.0, 0.985, 0.92), smoothstep(1.05, 0.88, r) * ciel.astreCouleur.a);
  c = mix(c, ciel.voile.rgb, step(1.0, y));
  float n = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453);
  frag_color = vec4(c + (n - 0.5) / 255.0, 1.0) + texture(image, v_uv) * 0.00001;
}

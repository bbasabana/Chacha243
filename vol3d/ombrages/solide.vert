uniform Cadre {
  mat4 vue;
  vec4 oeil;
  vec4 soleil;
  vec4 lumiere;
  vec4 ambHaut;
  vec4 ambBas;
  vec4 brume;
} cadre;
uniform Objet {
  mat4 modele;
  vec4 teinte;
  vec4 effet;
  vec4 coupe;     // coupe le modèle à x : position, sens
} objet;
in vec3 position;
in vec3 normale;
in vec4 couleur;
in vec2 uv;
out vec3 v_monde;
out vec3 v_normale;
out vec4 v_couleur;
out vec2 v_uv;
out float v_coupe;
void main() {
  vec4 m = objet.modele * vec4(position, 1.0);
  v_monde = m.xyz;
  v_normale = mat3(objet.modele) * normale;
  v_couleur = couleur;
  v_uv = uv;
  v_coupe = (position.x - objet.coupe.x) * objet.coupe.y;
  gl_Position = cadre.vue * m;
}

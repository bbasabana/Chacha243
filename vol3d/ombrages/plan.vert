uniform Cadre {
  mat4 vue;
  vec4 oeil;
  vec4 soleil;
  vec4 lumiere;
  vec4 ambHaut;
  vec4 ambBas;
  vec4 brume;
} cadre;
in vec3 position;
in vec2 uv;
in vec4 couleur;
in vec4 effet;
out vec2 v_uv;
out vec4 v_couleur;
out vec4 v_effet;
void main() {
  v_uv = uv;
  v_couleur = couleur;
  v_effet = effet;
  gl_Position = cadre.vue * vec4(position, 1.0);
}

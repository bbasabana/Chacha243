#!/bin/zsh
# Compile les ombrages pour Metal (iPhone), OpenGL ES et Vulkan (Android). À refaire si la version de Flutter change.
cd ${0:a:h}; C=$(dirname $(dirname $(readlink -f $(which flutter))))/bin/cache/artifacts/engine/darwin-x64/impellerc
B='{"SolideV":{"type":"vertex","file":"solide.vert"},"SolideF":{"type":"fragment","file":"solide.frag"},"PlanV":{"type":"vertex","file":"plan.vert"},"NuageF":{"type":"fragment","file":"nuage.frag"},"SolF":{"type":"fragment","file":"sol.frag"},"CielF":{"type":"fragment","file":"ciel.frag"}}'
$C --sl=../../assets/3d/ombrages.shaderbundle --shader-bundle="$B" --include=${C:h}/shader_lib && ls -la ../../assets/3d/ombrages.shaderbundle

/// La carte graphique : la vraie sur téléphone ; sur le web elle n'existe pas, et le jeu garde ses dessins.
library;

export 'package:flutter_gpu/gpu.dart' if (dart.library.js_interop) 'gpu_absent.dart';

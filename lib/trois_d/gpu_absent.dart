/// Le web n'a pas flutter_gpu. Ces noms vides permettent de compiler ; [Moteur3D.charge] n'y démarre jamais,
/// donc rien d'ici n'est appelé et le jeu reste en dessins.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

const dynamic gpuContext = null;

Never _absent() => throw UnsupportedError('Pas de 3D sur le web');

enum StorageMode { hostVisible, devicePrivate, deviceTransient }

enum TextureCoordinateSystem { uploadFromHost, renderToTexture }

enum StoreAction { dontCare, store, multisampleResolve, storeAndMultisampleResolve }

enum CompareFunction { never, always, less, equal, lessEqual, greater, notEqual, greaterEqual }

enum MinMagFilter { nearest, linear }

enum SamplerAddressMode { clampToEdge, repeat, mirror }

enum IndexType { int16, int32 }

class Shader {
  UniformSlot getUniformSlot(String nom) => _absent();
}

class UniformSlot {}

class ShaderLibrary {
  static ShaderLibrary? fromAsset(String nom) => null;
  Shader? operator [](String nom) => null;
}

class Texture {
  int get width => _absent();
  int get height => _absent();
  void overwrite(ByteData d) => _absent();
  ui.Image asImage() => _absent();
}

class DeviceBuffer {
  int get sizeInBytes => _absent();
}

class BufferView {
  const BufferView(this.buffer, {required this.offsetInBytes, required this.lengthInBytes});
  final DeviceBuffer buffer;
  final int offsetInBytes, lengthInBytes;
}

class HostBuffer {
  BufferView emplace(ByteData d) => _absent();
  void reset() => _absent();
}

class RenderPipeline {
  Shader get vertexShader => _absent();
  Shader get fragmentShader => _absent();
}

class SamplerOptions {
  SamplerOptions({
    this.minFilter = MinMagFilter.nearest,
    this.magFilter = MinMagFilter.nearest,
    this.widthAddressMode = SamplerAddressMode.clampToEdge,
    this.heightAddressMode = SamplerAddressMode.clampToEdge,
  });
  final MinMagFilter minFilter, magFilter;
  final SamplerAddressMode widthAddressMode, heightAddressMode;
}

class ColorBlendEquation {}

class ColorAttachment {
  ColorAttachment({required this.texture, this.resolveTexture, this.storeAction = StoreAction.store});
  final Texture texture;
  final Texture? resolveTexture;
  final StoreAction storeAction;
}

class DepthStencilAttachment {
  DepthStencilAttachment({required this.texture, this.depthClearValue = 0});
  final Texture texture;
  final double depthClearValue;
}

class RenderTarget {
  RenderTarget.singleColor(this.couleur, {this.depthStencilAttachment});
  final ColorAttachment couleur;
  final DepthStencilAttachment? depthStencilAttachment;
}

class CommandBuffer {
  RenderPass createRenderPass(RenderTarget c) => _absent();
  void submit() => _absent();
}

class RenderPass {
  void bindPipeline(RenderPipeline p) => _absent();
  void clearBindings() => _absent();
  void bindUniform(UniformSlot s, BufferView v) => _absent();
  void bindTexture(UniformSlot s, Texture t, {SamplerOptions? sampler}) => _absent();
  void bindVertexBuffer(BufferView v, int n) => _absent();
  void bindIndexBuffer(BufferView v, IndexType t, int n) => _absent();
  void setDepthWriteEnable(bool b) => _absent();
  void setDepthCompareOperation(CompareFunction f) => _absent();
  void setColorBlendEnable(bool b, {int colorAttachmentIndex = 0}) => _absent();
  void setColorBlendEquation(ColorBlendEquation e, {int colorAttachmentIndex = 0}) => _absent();
  void draw() => _absent();
}

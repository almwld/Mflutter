package com.luma.softbody;

import io.flutter.embedding.engine.plugins.FlutterPlugin;

/** Registers the Android artifact that packages the native LUMA XPBD library. */
public final class LumaSoftBodyPlugin implements FlutterPlugin {
    @Override
    public void onAttachedToEngine(FlutterPlugin.FlutterPluginBinding binding) {
        // Dart FFI loads libvrix_soft_body.so directly from this plugin artifact.
    }

    @Override
    public void onDetachedFromEngine(FlutterPlugin.FlutterPluginBinding binding) {}
}

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart';
import 'package:path_provider/path_provider.dart';

class GgufDownloadProgress {
  final int receivedBytes;
  final int? totalBytes;

  const GgufDownloadProgress(this.receivedBytes, this.totalBytes);

  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0);
  }
}

/// Private-storage GGUF lifecycle and llama.cpp runtime for Android.
///
/// An imported file is not treated as a loaded model until its GGUF
/// header is checked and llama.cpp successfully loads it.
class LocalGgufRuntimeService extends ChangeNotifier {
  LocalGgufRuntimeService._();
  static final LocalGgufRuntimeService instance = LocalGgufRuntimeService._();

  static const modelFileName = '3arabLM-4B-islamic-v2.Q4_K_M.gguf';
  static const modelUrl =
      'https://huggingface.co/mradermacher/3arabLM-4B-islamic-v2-GGUF/resolve/main/3arabLM-4B-islamic-v2.Q4_K_M.gguf';
  static const _minimumGgufBytes = 1024 * 1024;
  static const _minimumDefaultModelBytes = 2650000000;
  LlamaController? _controller;
  String _status = 'لم يتم تثبيت نموذج GGUF محلي';
  bool _busy = false;
  bool _generating = false;
  bool _loaded = false;
  double? _downloadProgress;
  String? _loadedPath;
  String get status => _status;
  bool get isBusy => _busy;
  bool get isGenerating => _generating;
  bool get isLoaded => _loaded;
  double? get downloadProgress => _downloadProgress;
  String? get loadedPath => _loadedPath;
  Future<Directory> _modelDirectory() async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/mudabbir_models');
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  Future<File> modelFile() async {
    final directory = await _modelDirectory();
    final marker = File('${directory.path}/selected-model.txt');
    if (!await marker.exists()) {
      throw StateError('لم يتم استيراد نموذج GGUF من ذاكرة الهاتف.');
    }

    final selected = (await marker.readAsString()).trim();
    if (!selected.toLowerCase().endsWith('.gguf') ||
        selected.contains('/') ||
        selected.contains(String.fromCharCode(92)) ||
        selected == '.' ||
        selected == '..') {
      throw StateError('اسم ملف النموذج المحلي المحدد غير صالح.');
    }

    final file = File('${directory.path}/$selected');
    if (!await file.exists()) {
      throw StateError('ملف النموذج المستورد غير موجود؛ أعد استيراده من ذاكرة الهاتف.');
    }
    return file;
  }

  Future<void> _selectModel(String fileName) async {
    final directory = await _modelDirectory();
    await File('${directory.path}/selected-model.txt')
        .writeAsString(fileName, flush: true);
  }

  /// Checks the selected imported file's header. Native model loading remains
  /// the final compatibility check and is the only point that enables inference.
  Future<bool> hasValidModel() async {
    try {
      return await _isValidGguf(await modelFile());
    } catch (_) {
      return false;
    }
  }

  Future<File> downloadDefaultModel({
    void Function(GgufDownloadProgress progress)? onProgress,
    int maxAttempts = 5,
  }) async {
    _ensureAndroid();
    if (_busy || _generating || _loaded) throw StateError('أوقف التوليد وأفرغ النموذج قبل تنزيل نموذج آخر.');
    _busy = true;
    _downloadProgress = 0;
    _status = 'جارٍ تنزيل النموذج مع دعم الاستئناف...';
    notifyListeners();

    Object? lastError;

    try {
      if (maxAttempts < 1) throw ArgumentError.value(maxAttempts, 'maxAttempts');
      final directory = await _modelDirectory();
      final target = File('${directory.path}/$modelFileName');
      final partial = File('${target.path}.part');
      if (await _isValidDefaultModel(target)) {
        await _selectModel(modelFileName);
        _status = 'النموذج موجود وموقّع ببنية GGUF صحيحة.';
        return target;
      }

      for (var attempt = 1; attempt <= maxAttempts; attempt++) {
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 30)
          ..idleTimeout = const Duration(seconds: 60);
        RandomAccessFile? output;
        try {
          var offset = await partial.exists() ? await partial.length() : 0;
          final request = await client.getUrl(Uri.parse(modelUrl));
          request.headers.set(HttpHeaders.userAgentHeader, 'Mudabbir-Mflutter/2.0');
          request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
          if (offset > 0) {
            request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
          }

          final response = await request.close().timeout(const Duration(minutes: 2));
          if (response.statusCode != HttpStatus.ok &&
              response.statusCode != HttpStatus.partialContent) {
            final statusCode = response.statusCode;
            await response.drain<void>();
            if (statusCode == HttpStatus.requestedRangeNotSatisfiable &&
                await partial.exists()) {
              await partial.delete();
            }
            throw HttpException('خادم النموذج أعاد HTTP $statusCode.');
          }

          if (offset > 0 && response.statusCode == HttpStatus.ok) {
            // The server ignored Range. Restart from byte zero rather than
            // appending a complete response to an old partial file.
            offset = 0;
          } else if (response.statusCode == HttpStatus.partialContent) {
            final range = response.headers.value(HttpHeaders.contentRangeHeader);
            final match = range == null
                ? null
                : RegExp(r'^bytes (\d+)-(\d+)/(\d+)
    _ensureAndroid();
    if (_busy || _generating || _loaded) {
      throw StateError('أوقف التوليد وأفرغ النموذج قبل استبدال ملف GGUF.');
    }
    _busy = true;
    _status = 'جارٍ فحص ملف GGUF المستورد...';
    notifyListeners();
    try {
      final source = File(sourcePath);
      final sourceName = source.uri.pathSegments.isEmpty
          ? ''
          : source.uri.pathSegments.last;
      if (!sourceName.toLowerCase().endsWith('.gguf') ||
          sourceName == '.' ||
          sourceName == '..' ||
          sourceName.contains('/') ||
          sourceName.contains(String.fromCharCode(92))) {
        throw const FormatException('اختر ملفًا بامتداد .gguf من الهاتف.');
      }
      if (!await _isValidGguf(source)) {
        throw const FormatException(
          'الملف ليس GGUF صالحًا أو أنه غير مكتمل (الترويسة/الحجم غير صالحين).',
        );
      }
      final directory = await _modelDirectory();
      final target = File('${directory.path}/$sourceName');
      if (source.absolute.path == target.absolute.path) {
        await _selectModel(sourceName);
        _status = 'النموذج المحدد موجود بالفعل في مساحة التطبيق: $sourceName';
        return target;
      }
      final temp = File('${target.path}.importing');
      if (await temp.exists()) await temp.delete();
      await source.openRead().pipe(temp.openWrite());
      if (!await _isValidGguf(temp)) {
        await temp.delete();
        throw const FormatException('فشل التحقق من نسخة GGUF بعد الاستيراد.');
      }
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
      await _selectModel(sourceName);
      _status = 'تم استيراد النموذج $sourceName إلى مساحة التطبيق الخاصة.';
      return target;
    } catch (error) {
      _status = 'فشل استيراد النموذج: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> loadModel({int threads = 4, int contextSize = 2048}) async {
    _ensureAndroid();
    if (_busy || _generating) throw StateError('أوقف العملية الحالية قبل تحميل النموذج.');
    _busy = true;
    _status = 'جارٍ تحميل النموذج داخل llama.cpp...';
    notifyListeners();
    try {
      final file = await modelFile();
      if (!await _isValidGguf(file)) {
        throw StateError('لم يُعثر على ملف GGUF صالح في مساحة التطبيق. استورد نموذجًا من الهاتف أولًا.');
      }
      final previousController = _controller;
      _controller = null;
      _loaded = false;
      _loadedPath = null;
      try {
        await previousController?.dispose();
      } catch (_) {
        // Continue with a fresh controller; the old native instance is no
        // longer exposed to chat even if its cleanup reports an error.
      }
      final controller = LlamaController();
      // A quantized 4B model can still exhaust RAM even when its GGUF header
      // is valid. Probe available memory first and reduce KV-cache context on
      // constrained phones. If probing is unavailable, use a conservative
      // context rather than assuming the device has enough free memory.
      var effectiveContextSize = recommendedContextSize(
        freeRamBytes: 0,
        requestedContextSize: contextSize,
      );
      try {
        try {
          final gpuInfo = await controller.detectGpu();
          effectiveContextSize = recommendedContextSize(
            freeRamBytes: gpuInfo.freeRamBytes,
            requestedContextSize: contextSize,
          );
        } catch (_) {
          // Some devices/builds cannot report GPU/RAM details. CPU loading
          // remains available with the conservative fallback context.
        }
        await controller.loadModel(
          modelPath: file.path,
          threads: threads.clamp(1, 8).toInt(),
          contextSize: effectiveContextSize,
          gpuLayers: 0,
        );
      } catch (_) {
        // A failed native load can still allocate partial native resources.
        try {
          await controller.dispose();
        } catch (_) {}
        rethrow;
      }
      _controller = controller;
      _loadedPath = file.path;
      _loaded = true;
      _status = 'تم تحميل النموذج محليًا؛ الاستدلال يعمل على الجهاز دون خادم. سياق الذاكرة: $effectiveContextSize رمز (تقدير RAM تقريبي).';
    } catch (error) {
      _status = 'فشل تحميل GGUF في محرك الاستدلال: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String> generateGroundedAnswer({
    required String question,
    required String evidence,
    int maxTokens = 512,
  }) async {
    if (!canStartGeneration(
      isLoaded: _loaded,
      hasController: _controller != null,
      isBusy: _busy,
      isGenerating: _generating,
    )) {
      if (_busy) {
        throw StateError('النموذج مشغول بعملية تحميل أو استيراد؛ لم يبدأ التوليد.');
      }
      if (_generating) {
        throw StateError('يوجد توليد محلي جارٍ بالفعل؛ انتظر اكتماله أو أوقفه أولًا.');
      }
      throw StateError('لا يوجد نموذج GGUF محمّل؛ لم يُنفّذ استدلال توليدي.');
    }
    final controller = _controller!;
    final prompt = 'أنت مساعد عربي يعمل محليًا داخل تطبيق مُدَبِّر. '
        'أجب باللغة العربية. استخدم الأدلة المرفقة فقط للادعاءات المتعلقة بالقرآن. '
        'لا تخترع آيات أو مراجع أو أسماء مصادر. إذا لم تكف الأدلة فصرّح بذلك. '
        'ميّز بين نص المصدر والاستنتاج المولّد.\n\n'
        'السؤال: $question\n\nالأدلة المحلية:\n$evidence';
    final buffer = StringBuffer();
    _generating = true;
    _status = 'جارٍ التوليد محليًا...';
    notifyListeners();
    try {
      await for (final token in controller.generateChat(
        messages: [
          ChatMessage(role: 'system', content: 'مساعد عربي حذر، يذكر حدود الأدلة ولا يختلق المراجع.'),
          ChatMessage(role: 'user', content: prompt),
        ],
        template: 'chatml',
        maxTokens: maxTokens.clamp(32, 1024).toInt(),
        temperature: 0.25,
        topP: 0.9,
      ).timeout(const Duration(seconds: 120))) {
        buffer.write(token);
      }
      final answer = buffer.toString().trim();
      if (answer.isEmpty) throw StateError('أعاد النموذج إجابة فارغة.');
      _status = 'اكتمل الاستدلال المحلي.';
      return answer;
    } catch (error) {
      _status = 'فشل الاستدلال المحلي: $error';
      rethrow;
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  Future<void> stopGeneration() async {
    await _controller?.stop();
  }

  Future<void> unloadModel() async {
    if (_busy || _generating) {
      throw StateError('أوقف العملية الحالية قبل تحرير النموذج.');
    }
    final controller = _controller;
    _controller = null;
    _loaded = false;
    _loadedPath = null;
    try {
      if (controller != null) await controller.dispose();
      _status = 'تم إيقاف النموذج وتحرير موارده.';
    } catch (error) {
      _status = 'تم فصل النموذج عن الواجهة، لكن تحرير المورد الأصلي أبلغ عن خطأ: $error';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Prevents simultaneous native generations and generation during model
  /// lifecycle operations. This check runs synchronously before generation
  /// marks the controller busy.
  @visibleForTesting
  static bool canStartGeneration({
    required bool isLoaded,
    required bool hasController,
    required bool isBusy,
    required bool isGenerating,
  }) =>
      isLoaded && hasController && !isBusy && !isGenerating;

  /// Chooses a conservative KV-cache context from available system RAM.
  /// This is only a heuristic: free RAM can change and does not guarantee
  /// that a large model will fit. The caller may request a smaller context.
  @visibleForTesting
  static int recommendedContextSize({
    required int freeRamBytes,
    int requestedContextSize = 2048,
  }) {
    final requested = requestedContextSize.clamp(512, 4096).toInt();
    if (freeRamBytes <= 0) return math.min(requested, 1024);
    const gib = 1024 * 1024 * 1024;
    if (freeRamBytes < 3 * gib) return 512;
    if (freeRamBytes < 5 * gib) return math.min(requested, 1024);
    return requested;
  }

  /// Parses and validates a server Content-Range header for resumable transfer.
  @visibleForTesting
  static ({int start, int end, int? total})? parseContentRange(String value) {
    final match = RegExp(r'^bytes ([0-9]+)-([0-9]+)/([0-9]+|[*])$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final start = int.tryParse(match.group(1)!);
    final end = int.tryParse(match.group(2)!);
    final total = match.group(3) == '*' ? null : int.tryParse(match.group(3)!);
    if (start == null || end == null || end < start) return null;
    if (match.group(3) != '*' && (total == null || total <= end)) return null;
    return (start: start, end: end, total: total);
  }

  /// Checks the fixed GGUF v2/v3 header before any large native allocation.
  /// This is an early structural check, not a substitute for llama.cpp loading
  /// the complete model and validating its metadata/tensor payload.
  @visibleForTesting
  static bool isGgufHeaderValid(List<int> header, int fileLength) {
    if (fileLength < 24 || header.length < 24) return false;
    if (header[0] != 0x47 ||
        header[1] != 0x47 ||
        header[2] != 0x55 ||
        header[3] != 0x46) {
      return false;
    }
    final bytes = Uint8List.fromList(header.take(24).toList(growable: false));
    final data = ByteData.sublistView(bytes);
    final version = data.getUint32(4, Endian.little);
    if (version != 2 && version != 3) return false;
    final tensorCount = data.getUint64(8, Endian.little);
    final metadataCount = data.getUint64(16, Endian.little);
    return tensorCount > 0 &&
        tensorCount <= 1000000 &&
        metadataCount > 0 &&
        metadataCount <= 100000;
  }

  Future<bool> _isValidDefaultModel(File file) async {
    try {
      return await file.length() >= _minimumDefaultModelBytes &&
          await _isValidGguf(file);
    } catch (_) {
      return false;
    }
  }

  int? _responseTotalBytes(HttpClientResponse response) {
    final range = response.headers.value(HttpHeaders.contentRangeHeader);
    if (range != null) {
      final match = RegExp(r'^bytes (\\d+)-(\\d+)/(\\d+)
    try {
      final length = await file.length();
      if (!await file.exists() || length < _minimumGgufBytes) return false;
      final handle = await file.open();
      try {
        final header = await handle.read(24);
        return isGgufHeaderValid(header, length);
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  void _ensureAndroid() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('محرك llama_flutter_android متاح على Android فقط.');
    }
  }
}
).firstMatch(range);
            if (match == null || int.parse(match.group(1)!) != offset) {
              await response.drain<void>();
              await partial.delete().catchError((_) => partial);
              throw HttpException('استجابة Range غير متوافقة؛ أُزيل الجزء غير القابل للاستئناف.');
            }
          }

          final totalBytes = _responseTotalBytes(response);
          output = await partial.open(
            mode: offset > 0 && response.statusCode == HttpStatus.partialContent
                ? FileMode.append
                : FileMode.write,
          );
          var received = offset;
          _downloadProgress = totalBytes != null && totalBytes > 0
              ? (received / totalBytes).clamp(0.0, 1.0).toDouble()
              : null;
          onProgress?.call(GgufDownloadProgress(received, totalBytes));
          notifyListeners();

          await for (final chunk in response.timeout(const Duration(seconds: 90))) {
            await output.writeFrom(chunk);
            received += chunk.length;
            _downloadProgress = totalBytes != null && totalBytes > 0
                ? (received / totalBytes).clamp(0.0, 1.0)
                : null;
            onProgress?.call(GgufDownloadProgress(received, totalBytes));
            notifyListeners();
          }
          await output.flush();
          await output.close();
          output = null;

          final actualBytes = await partial.length();
          if (totalBytes != null && actualBytes != totalBytes) {
            throw HttpException('اكتمل الاتصال قبل اكتمال الملف: $actualBytes من $totalBytes بايت.');
          }
          if (!await _isValidDefaultModel(partial)) {
            throw const FormatException('الملف المكتمل لا يحتوي ترويسة GGUF صالحة أو حجمه غير كافٍ.');
          }

          if (await target.exists()) await target.delete();
          await partial.rename(target.path);
          _downloadProgress = 1;
          await _selectModel(modelFileName);
          _status = 'اكتمل التنزيل والتحقق البنيوي من GGUF.';
          return target;
        } catch (error) {
          lastError = error;
          // A full-sized file with an invalid GGUF magic is corrupt, not a
          // resumable partial. Remove it so retries do not loop at EOF.
          if (await partial.exists() &&
              await partial.length() >= _minimumDefaultModelBytes &&
              !await _isValidGguf(partial)) {
            await partial.delete();
          }
          _status = 'انقطع التنزيل؛ الاحتفاظ بالجزء الصالح لاستئنافه (محاولة $attempt/$maxAttempts).';
          notifyListeners();
          if (attempt < maxAttempts) {
            await Future<void>.delayed(Duration(seconds: math.min(attempt * 3, 15)));
          }
        } finally {
          try {
            await output?.close();
          } catch (_) {}
          client.close(force: true);
        }
      }
      throw StateError('تعذر إكمال تنزيل GGUF بعد $maxAttempts محاولات: $lastError');
    } catch (error) {
      _status = 'فشل تنزيل النموذج: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<File> importModel(String sourcePath) async {
    _ensureAndroid();
    if (_busy || _generating || _loaded) {
      throw StateError('أوقف التوليد وأفرغ النموذج قبل استبدال ملف GGUF.');
    }
    _busy = true;
    _status = 'جارٍ فحص ملف GGUF المستورد...';
    notifyListeners();
    try {
      final source = File(sourcePath);
      final sourceName = source.uri.pathSegments.isEmpty
          ? ''
          : source.uri.pathSegments.last;
      if (!sourceName.toLowerCase().endsWith('.gguf') ||
          sourceName == '.' ||
          sourceName == '..' ||
          sourceName.contains('/') ||
          sourceName.contains(String.fromCharCode(92))) {
        throw const FormatException('اختر ملفًا بامتداد .gguf من الهاتف.');
      }
      if (!await _isValidGguf(source)) {
        throw const FormatException(
          'الملف ليس GGUF صالحًا أو أنه غير مكتمل (الترويسة/الحجم غير صالحين).',
        );
      }
      final directory = await _modelDirectory();
      final target = File('${directory.path}/$sourceName');
      if (source.absolute.path == target.absolute.path) {
        await _selectModel(sourceName);
        _status = 'النموذج المحدد موجود بالفعل في مساحة التطبيق: $sourceName';
        return target;
      }
      final temp = File('${target.path}.importing');
      if (await temp.exists()) await temp.delete();
      await source.openRead().pipe(temp.openWrite());
      if (!await _isValidGguf(temp)) {
        await temp.delete();
        throw const FormatException('فشل التحقق من نسخة GGUF بعد الاستيراد.');
      }
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
      await _selectModel(sourceName);
      _status = 'تم استيراد النموذج $sourceName إلى مساحة التطبيق الخاصة.';
      return target;
    } catch (error) {
      _status = 'فشل استيراد النموذج: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> loadModel({int threads = 4, int contextSize = 2048}) async {
    _ensureAndroid();
    if (_busy || _generating) throw StateError('أوقف العملية الحالية قبل تحميل النموذج.');
    _busy = true;
    _status = 'جارٍ تحميل النموذج داخل llama.cpp...';
    notifyListeners();
    try {
      final file = await modelFile();
      if (!await _isValidGguf(file)) {
        throw StateError('لم يُعثر على ملف GGUF صالح في مساحة التطبيق. استورد نموذجًا من الهاتف أولًا.');
      }
      final previousController = _controller;
      _controller = null;
      _loaded = false;
      _loadedPath = null;
      try {
        await previousController?.dispose();
      } catch (_) {
        // Continue with a fresh controller; the old native instance is no
        // longer exposed to chat even if its cleanup reports an error.
      }
      final controller = LlamaController();
      // A quantized 4B model can still exhaust RAM even when its GGUF header
      // is valid. Probe available memory first and reduce KV-cache context on
      // constrained phones. If probing is unavailable, use a conservative
      // context rather than assuming the device has enough free memory.
      var effectiveContextSize = recommendedContextSize(
        freeRamBytes: 0,
        requestedContextSize: contextSize,
      );
      try {
        try {
          final gpuInfo = await controller.detectGpu();
          effectiveContextSize = recommendedContextSize(
            freeRamBytes: gpuInfo.freeRamBytes,
            requestedContextSize: contextSize,
          );
        } catch (_) {
          // Some devices/builds cannot report GPU/RAM details. CPU loading
          // remains available with the conservative fallback context.
        }
        await controller.loadModel(
          modelPath: file.path,
          threads: threads.clamp(1, 8).toInt(),
          contextSize: effectiveContextSize,
          gpuLayers: 0,
        );
      } catch (_) {
        // A failed native load can still allocate partial native resources.
        try {
          await controller.dispose();
        } catch (_) {}
        rethrow;
      }
      _controller = controller;
      _loadedPath = file.path;
      _loaded = true;
      _status = 'تم تحميل النموذج محليًا؛ الاستدلال يعمل على الجهاز دون خادم. سياق الذاكرة: $effectiveContextSize رمز (تقدير RAM تقريبي).';
    } catch (error) {
      _status = 'فشل تحميل GGUF في محرك الاستدلال: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String> generateGroundedAnswer({
    required String question,
    required String evidence,
    int maxTokens = 512,
  }) async {
    if (!canStartGeneration(
      isLoaded: _loaded,
      hasController: _controller != null,
      isBusy: _busy,
      isGenerating: _generating,
    )) {
      if (_busy) {
        throw StateError('النموذج مشغول بعملية تحميل أو استيراد؛ لم يبدأ التوليد.');
      }
      if (_generating) {
        throw StateError('يوجد توليد محلي جارٍ بالفعل؛ انتظر اكتماله أو أوقفه أولًا.');
      }
      throw StateError('لا يوجد نموذج GGUF محمّل؛ لم يُنفّذ استدلال توليدي.');
    }
    final controller = _controller!;
    final prompt = 'أنت مساعد عربي يعمل محليًا داخل تطبيق مُدَبِّر. '
        'أجب باللغة العربية. استخدم الأدلة المرفقة فقط للادعاءات المتعلقة بالقرآن. '
        'لا تخترع آيات أو مراجع أو أسماء مصادر. إذا لم تكف الأدلة فصرّح بذلك. '
        'ميّز بين نص المصدر والاستنتاج المولّد.\n\n'
        'السؤال: $question\n\nالأدلة المحلية:\n$evidence';
    final buffer = StringBuffer();
    _generating = true;
    _status = 'جارٍ التوليد محليًا...';
    notifyListeners();
    try {
      await for (final token in controller.generateChat(
        messages: [
          ChatMessage(role: 'system', content: 'مساعد عربي حذر، يذكر حدود الأدلة ولا يختلق المراجع.'),
          ChatMessage(role: 'user', content: prompt),
        ],
        template: 'chatml',
        maxTokens: maxTokens.clamp(32, 1024).toInt(),
        temperature: 0.25,
        topP: 0.9,
      ).timeout(const Duration(seconds: 120))) {
        buffer.write(token);
      }
      final answer = buffer.toString().trim();
      if (answer.isEmpty) throw StateError('أعاد النموذج إجابة فارغة.');
      _status = 'اكتمل الاستدلال المحلي.';
      return answer;
    } catch (error) {
      _status = 'فشل الاستدلال المحلي: $error';
      rethrow;
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  Future<void> stopGeneration() async {
    await _controller?.stop();
  }

  Future<void> unloadModel() async {
    if (_busy || _generating) {
      throw StateError('أوقف العملية الحالية قبل تحرير النموذج.');
    }
    final controller = _controller;
    _controller = null;
    _loaded = false;
    _loadedPath = null;
    try {
      if (controller != null) await controller.dispose();
      _status = 'تم إيقاف النموذج وتحرير موارده.';
    } catch (error) {
      _status = 'تم فصل النموذج عن الواجهة، لكن تحرير المورد الأصلي أبلغ عن خطأ: $error';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Prevents simultaneous native generations and generation during model
  /// lifecycle operations. This check runs synchronously before generation
  /// marks the controller busy.
  @visibleForTesting
  static bool canStartGeneration({
    required bool isLoaded,
    required bool hasController,
    required bool isBusy,
    required bool isGenerating,
  }) =>
      isLoaded && hasController && !isBusy && !isGenerating;

  /// Chooses a conservative KV-cache context from available system RAM.
  /// This is only a heuristic: free RAM can change and does not guarantee
  /// that a large model will fit. The caller may request a smaller context.
  @visibleForTesting
  static int recommendedContextSize({
    required int freeRamBytes,
    int requestedContextSize = 2048,
  }) {
    final requested = requestedContextSize.clamp(512, 4096).toInt();
    if (freeRamBytes <= 0) return math.min(requested, 1024);
    const gib = 1024 * 1024 * 1024;
    if (freeRamBytes < 3 * gib) return 512;
    if (freeRamBytes < 5 * gib) return math.min(requested, 1024);
    return requested;
  }

  /// Parses and validates a server Content-Range header for resumable transfer.
  @visibleForTesting
  static ({int start, int end, int? total})? parseContentRange(String value) {
    final match = RegExp(r'^bytes ([0-9]+)-([0-9]+)/([0-9]+|[*])$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final start = int.tryParse(match.group(1)!);
    final end = int.tryParse(match.group(2)!);
    final total = match.group(3) == '*' ? null : int.tryParse(match.group(3)!);
    if (start == null || end == null || end < start) return null;
    if (match.group(3) != '*' && (total == null || total <= end)) return null;
    return (start: start, end: end, total: total);
  }

  /// Checks the fixed GGUF v2/v3 header before any large native allocation.
  /// This is an early structural check, not a substitute for llama.cpp loading
  /// the complete model and validating its metadata/tensor payload.
  @visibleForTesting
  static bool isGgufHeaderValid(List<int> header, int fileLength) {
    if (fileLength < 24 || header.length < 24) return false;
    if (header[0] != 0x47 ||
        header[1] != 0x47 ||
        header[2] != 0x55 ||
        header[3] != 0x46) {
      return false;
    }
    final bytes = Uint8List.fromList(header.take(24).toList(growable: false));
    final data = ByteData.sublistView(bytes);
    final version = data.getUint32(4, Endian.little);
    if (version != 2 && version != 3) return false;
    final tensorCount = data.getUint64(8, Endian.little);
    final metadataCount = data.getUint64(16, Endian.little);
    return tensorCount > 0 &&
        tensorCount <= 1000000 &&
        metadataCount > 0 &&
        metadataCount <= 100000;
  }

  Future<bool> _isValidGguf(File file) async {
    try {
      final length = await file.length();
      if (!await file.exists() || length < _minimumGgufBytes) return false;
      final handle = await file.open();
      try {
        final header = await handle.read(24);
        return isGgufHeaderValid(header, length);
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  void _ensureAndroid() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('محرك llama_flutter_android متاح على Android فقط.');
    }
  }
}
).firstMatch(range);
      if (match != null) return int.tryParse(match.group(3)!);
    }
    return response.contentLength > 0 ? response.contentLength : null;
  }

  Future<bool> _isValidGguf(File file) async {
    try {
      final length = await file.length();
      if (!await file.exists() || length < _minimumGgufBytes) return false;
      final handle = await file.open();
      try {
        final header = await handle.read(24);
        return isGgufHeaderValid(header, length);
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  void _ensureAndroid() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('محرك llama_flutter_android متاح على Android فقط.');
    }
  }
}
).firstMatch(range);
            if (match == null || int.parse(match.group(1)!) != offset) {
              await response.drain<void>();
              await partial.delete().catchError((_) => partial);
              throw HttpException('استجابة Range غير متوافقة؛ أُزيل الجزء غير القابل للاستئناف.');
            }
          }

          final totalBytes = _responseTotalBytes(response);
          output = await partial.open(
            mode: offset > 0 && response.statusCode == HttpStatus.partialContent
                ? FileMode.append
                : FileMode.write,
          );
          var received = offset;
          _downloadProgress = totalBytes != null && totalBytes > 0
              ? (received / totalBytes).clamp(0.0, 1.0).toDouble()
              : null;
          onProgress?.call(GgufDownloadProgress(received, totalBytes));
          notifyListeners();

          await for (final chunk in response.timeout(const Duration(seconds: 90))) {
            await output.writeFrom(chunk);
            received += chunk.length;
            _downloadProgress = totalBytes != null && totalBytes > 0
                ? (received / totalBytes).clamp(0.0, 1.0)
                : null;
            onProgress?.call(GgufDownloadProgress(received, totalBytes));
            notifyListeners();
          }
          await output.flush();
          await output.close();
          output = null;

          final actualBytes = await partial.length();
          if (totalBytes != null && actualBytes != totalBytes) {
            throw HttpException('اكتمل الاتصال قبل اكتمال الملف: $actualBytes من $totalBytes بايت.');
          }
          if (!await _isValidDefaultModel(partial)) {
            throw const FormatException('الملف المكتمل لا يحتوي ترويسة GGUF صالحة أو حجمه غير كافٍ.');
          }

          if (await target.exists()) await target.delete();
          await partial.rename(target.path);
          _downloadProgress = 1;
          await _selectModel(modelFileName);
          _status = 'اكتمل التنزيل والتحقق البنيوي من GGUF.';
          return target;
        } catch (error) {
          lastError = error;
          // A full-sized file with an invalid GGUF magic is corrupt, not a
          // resumable partial. Remove it so retries do not loop at EOF.
          if (await partial.exists() &&
              await partial.length() >= _minimumDefaultModelBytes &&
              !await _isValidGguf(partial)) {
            await partial.delete();
          }
          _status = 'انقطع التنزيل؛ الاحتفاظ بالجزء الصالح لاستئنافه (محاولة $attempt/$maxAttempts).';
          notifyListeners();
          if (attempt < maxAttempts) {
            await Future<void>.delayed(Duration(seconds: math.min(attempt * 3, 15)));
          }
        } finally {
          try {
            await output?.close();
          } catch (_) {}
          client.close(force: true);
        }
      }
      throw StateError('تعذر إكمال تنزيل GGUF بعد $maxAttempts محاولات: $lastError');
    } catch (error) {
      _status = 'فشل تنزيل النموذج: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<File> importModel(String sourcePath) async {
    _ensureAndroid();
    if (_busy || _generating || _loaded) {
      throw StateError('أوقف التوليد وأفرغ النموذج قبل استبدال ملف GGUF.');
    }
    _busy = true;
    _status = 'جارٍ فحص ملف GGUF المستورد...';
    notifyListeners();
    try {
      final source = File(sourcePath);
      final sourceName = source.uri.pathSegments.isEmpty
          ? ''
          : source.uri.pathSegments.last;
      if (!sourceName.toLowerCase().endsWith('.gguf') ||
          sourceName == '.' ||
          sourceName == '..' ||
          sourceName.contains('/') ||
          sourceName.contains(String.fromCharCode(92))) {
        throw const FormatException('اختر ملفًا بامتداد .gguf من الهاتف.');
      }
      if (!await _isValidGguf(source)) {
        throw const FormatException(
          'الملف ليس GGUF صالحًا أو أنه غير مكتمل (الترويسة/الحجم غير صالحين).',
        );
      }
      final directory = await _modelDirectory();
      final target = File('${directory.path}/$sourceName');
      if (source.absolute.path == target.absolute.path) {
        await _selectModel(sourceName);
        _status = 'النموذج المحدد موجود بالفعل في مساحة التطبيق: $sourceName';
        return target;
      }
      final temp = File('${target.path}.importing');
      if (await temp.exists()) await temp.delete();
      await source.openRead().pipe(temp.openWrite());
      if (!await _isValidGguf(temp)) {
        await temp.delete();
        throw const FormatException('فشل التحقق من نسخة GGUF بعد الاستيراد.');
      }
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
      await _selectModel(sourceName);
      _status = 'تم استيراد النموذج $sourceName إلى مساحة التطبيق الخاصة.';
      return target;
    } catch (error) {
      _status = 'فشل استيراد النموذج: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> loadModel({int threads = 4, int contextSize = 2048}) async {
    _ensureAndroid();
    if (_busy || _generating) throw StateError('أوقف العملية الحالية قبل تحميل النموذج.');
    _busy = true;
    _status = 'جارٍ تحميل النموذج داخل llama.cpp...';
    notifyListeners();
    try {
      final file = await modelFile();
      if (!await _isValidGguf(file)) {
        throw StateError('لم يُعثر على ملف GGUF صالح في مساحة التطبيق. استورد نموذجًا من الهاتف أولًا.');
      }
      final previousController = _controller;
      _controller = null;
      _loaded = false;
      _loadedPath = null;
      try {
        await previousController?.dispose();
      } catch (_) {
        // Continue with a fresh controller; the old native instance is no
        // longer exposed to chat even if its cleanup reports an error.
      }
      final controller = LlamaController();
      // A quantized 4B model can still exhaust RAM even when its GGUF header
      // is valid. Probe available memory first and reduce KV-cache context on
      // constrained phones. If probing is unavailable, use a conservative
      // context rather than assuming the device has enough free memory.
      var effectiveContextSize = recommendedContextSize(
        freeRamBytes: 0,
        requestedContextSize: contextSize,
      );
      try {
        try {
          final gpuInfo = await controller.detectGpu();
          effectiveContextSize = recommendedContextSize(
            freeRamBytes: gpuInfo.freeRamBytes,
            requestedContextSize: contextSize,
          );
        } catch (_) {
          // Some devices/builds cannot report GPU/RAM details. CPU loading
          // remains available with the conservative fallback context.
        }
        await controller.loadModel(
          modelPath: file.path,
          threads: threads.clamp(1, 8).toInt(),
          contextSize: effectiveContextSize,
          gpuLayers: 0,
        );
      } catch (_) {
        // A failed native load can still allocate partial native resources.
        try {
          await controller.dispose();
        } catch (_) {}
        rethrow;
      }
      _controller = controller;
      _loadedPath = file.path;
      _loaded = true;
      _status = 'تم تحميل النموذج محليًا؛ الاستدلال يعمل على الجهاز دون خادم. سياق الذاكرة: $effectiveContextSize رمز (تقدير RAM تقريبي).';
    } catch (error) {
      _status = 'فشل تحميل GGUF في محرك الاستدلال: $error';
      rethrow;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String> generateGroundedAnswer({
    required String question,
    required String evidence,
    int maxTokens = 512,
  }) async {
    if (!canStartGeneration(
      isLoaded: _loaded,
      hasController: _controller != null,
      isBusy: _busy,
      isGenerating: _generating,
    )) {
      if (_busy) {
        throw StateError('النموذج مشغول بعملية تحميل أو استيراد؛ لم يبدأ التوليد.');
      }
      if (_generating) {
        throw StateError('يوجد توليد محلي جارٍ بالفعل؛ انتظر اكتماله أو أوقفه أولًا.');
      }
      throw StateError('لا يوجد نموذج GGUF محمّل؛ لم يُنفّذ استدلال توليدي.');
    }
    final controller = _controller!;
    final prompt = 'أنت مساعد عربي يعمل محليًا داخل تطبيق مُدَبِّر. '
        'أجب باللغة العربية. استخدم الأدلة المرفقة فقط للادعاءات المتعلقة بالقرآن. '
        'لا تخترع آيات أو مراجع أو أسماء مصادر. إذا لم تكف الأدلة فصرّح بذلك. '
        'ميّز بين نص المصدر والاستنتاج المولّد.\n\n'
        'السؤال: $question\n\nالأدلة المحلية:\n$evidence';
    final buffer = StringBuffer();
    _generating = true;
    _status = 'جارٍ التوليد محليًا...';
    notifyListeners();
    try {
      await for (final token in controller.generateChat(
        messages: [
          ChatMessage(role: 'system', content: 'مساعد عربي حذر، يذكر حدود الأدلة ولا يختلق المراجع.'),
          ChatMessage(role: 'user', content: prompt),
        ],
        template: 'chatml',
        maxTokens: maxTokens.clamp(32, 1024).toInt(),
        temperature: 0.25,
        topP: 0.9,
      ).timeout(const Duration(seconds: 120))) {
        buffer.write(token);
      }
      final answer = buffer.toString().trim();
      if (answer.isEmpty) throw StateError('أعاد النموذج إجابة فارغة.');
      _status = 'اكتمل الاستدلال المحلي.';
      return answer;
    } catch (error) {
      _status = 'فشل الاستدلال المحلي: $error';
      rethrow;
    } finally {
      _generating = false;
      notifyListeners();
    }
  }

  Future<void> stopGeneration() async {
    await _controller?.stop();
  }

  Future<void> unloadModel() async {
    if (_busy || _generating) {
      throw StateError('أوقف العملية الحالية قبل تحرير النموذج.');
    }
    final controller = _controller;
    _controller = null;
    _loaded = false;
    _loadedPath = null;
    try {
      if (controller != null) await controller.dispose();
      _status = 'تم إيقاف النموذج وتحرير موارده.';
    } catch (error) {
      _status = 'تم فصل النموذج عن الواجهة، لكن تحرير المورد الأصلي أبلغ عن خطأ: $error';
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Prevents simultaneous native generations and generation during model
  /// lifecycle operations. This check runs synchronously before generation
  /// marks the controller busy.
  @visibleForTesting
  static bool canStartGeneration({
    required bool isLoaded,
    required bool hasController,
    required bool isBusy,
    required bool isGenerating,
  }) =>
      isLoaded && hasController && !isBusy && !isGenerating;

  /// Chooses a conservative KV-cache context from available system RAM.
  /// This is only a heuristic: free RAM can change and does not guarantee
  /// that a large model will fit. The caller may request a smaller context.
  @visibleForTesting
  static int recommendedContextSize({
    required int freeRamBytes,
    int requestedContextSize = 2048,
  }) {
    final requested = requestedContextSize.clamp(512, 4096).toInt();
    if (freeRamBytes <= 0) return math.min(requested, 1024);
    const gib = 1024 * 1024 * 1024;
    if (freeRamBytes < 3 * gib) return 512;
    if (freeRamBytes < 5 * gib) return math.min(requested, 1024);
    return requested;
  }

  /// Parses and validates a server Content-Range header for resumable transfer.
  @visibleForTesting
  static ({int start, int end, int? total})? parseContentRange(String value) {
    final match = RegExp(r'^bytes ([0-9]+)-([0-9]+)/([0-9]+|[*])$')
        .firstMatch(value.trim());
    if (match == null) return null;
    final start = int.tryParse(match.group(1)!);
    final end = int.tryParse(match.group(2)!);
    final total = match.group(3) == '*' ? null : int.tryParse(match.group(3)!);
    if (start == null || end == null || end < start) return null;
    if (match.group(3) != '*' && (total == null || total <= end)) return null;
    return (start: start, end: end, total: total);
  }

  /// Checks the fixed GGUF v2/v3 header before any large native allocation.
  /// This is an early structural check, not a substitute for llama.cpp loading
  /// the complete model and validating its metadata/tensor payload.
  @visibleForTesting
  static bool isGgufHeaderValid(List<int> header, int fileLength) {
    if (fileLength < 24 || header.length < 24) return false;
    if (header[0] != 0x47 ||
        header[1] != 0x47 ||
        header[2] != 0x55 ||
        header[3] != 0x46) {
      return false;
    }
    final bytes = Uint8List.fromList(header.take(24).toList(growable: false));
    final data = ByteData.sublistView(bytes);
    final version = data.getUint32(4, Endian.little);
    if (version != 2 && version != 3) return false;
    final tensorCount = data.getUint64(8, Endian.little);
    final metadataCount = data.getUint64(16, Endian.little);
    return tensorCount > 0 &&
        tensorCount <= 1000000 &&
        metadataCount > 0 &&
        metadataCount <= 100000;
  }

  Future<bool> _isValidGguf(File file) async {
    try {
      final length = await file.length();
      if (!await file.exists() || length < _minimumGgufBytes) return false;
      final handle = await file.open();
      try {
        final header = await handle.read(24);
        return isGgufHeaderValid(header, length);
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  void _ensureAndroid() {
    if (!Platform.isAndroid) {
      throw UnsupportedError('محرك llama_flutter_android متاح على Android فقط.');
    }
  }
}

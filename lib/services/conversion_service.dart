import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:video_to_audio/models/conversion_job.dart';

import 'package:permission_handler/permission_handler.dart';

class ConversionService {
  static final ConversionService _instance = ConversionService._internal();
  factory ConversionService() => _instance;
  ConversionService._internal() {
    _loadJobs();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'updateProgress') {
        final jobId = call.arguments['jobId'];
        final progress = (call.arguments['progress'] as num).toDouble();
        final job = _jobs.where((j) => j.id == jobId).firstOrNull;
        if (job != null) {
          job.progress = progress;
          _notify();
        }
      }
    });
  }

  static const _channel = MethodChannel('com.example.video_to_audio/video_converter');

  Future<bool> saveToDownloads(ConversionJob job) async {
    try {
      if (await Permission.storage.request().isGranted || 
          await Permission.manageExternalStorage.request().isGranted ||
          // Generic checks for Android 10+ scoped storage often don't need explicit permission for public downloads
           Platform.isAndroid) {
        
        final sourceFile = File(job.outputPath);
        if (!await sourceFile.exists()) return false;

        Directory? downloadsDir;
        if (Platform.isAndroid) {
          downloadsDir = Directory('/storage/emulated/0/Download/VideoToAudio');
        } else {
           // Fallback for others, though this app is Android focused
           downloadsDir = await getDownloadsDirectory(); 
        }

        if (downloadsDir != null) {
          if (!await downloadsDir.exists()) {
             await downloadsDir.create(recursive: true);
          }
          final newPath = p.join(downloadsDir.path, job.outputFileName);
          await sourceFile.copy(newPath);
          return true;
        }
      }
      return false;
    } catch (e) {
      print("Error saving to downloads: $e");
      return false;
    }
  }

  Future<void> _loadJobs() async {
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(appDocDir.path, 'jobs.json'));
      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> jsonList = json.decode(content);
        _jobs.clear();
        _jobs.addAll(jsonList.map((j) => ConversionJob.fromJson(j)));
        _notify();
      }
    } catch (e) {
      print("Error loading jobs: $e");
    }
  }

  Future<void> _saveJobs() async {
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final file = File(p.join(appDocDir.path, 'jobs.json'));
      final content = json.encode(_jobs.map((j) => j.toJson()).toList());
      await file.writeAsString(content);
    } catch (e) {
      print("Error saving jobs: $e");
    }
  }

  void _notify() {
    _jobsController.add(List.from(_jobs));
    _saveJobs();
  }

  Future<double> getVideoDuration(String inputPath) async {
    try {
      final int durationMs = await _channel.invokeMethod('getVideoDuration', {'inputPath': inputPath});
      return durationMs / 1000.0;
    } catch (e) {
      print("Error fetching duration: $e");
      return 0.0;
    }
  }

  final _jobsController = StreamController<List<ConversionJob>>.broadcast();
  Stream<List<ConversionJob>> get jobsStream => _jobsController.stream;

  final List<ConversionJob> _jobs = [];
  List<ConversionJob> get jobs => List.unmodifiable(_jobs);

  Future<ConversionJob> convert(
    String inputPath, {
    String format = 'm4a',
    double? trimStart,
    double? trimEnd,
    String? quality,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final appDocDir = await getApplicationDocumentsDirectory();
    final outputDir = Directory(p.join(appDocDir.path, 'converted_audio'));
    if (!await outputDir.exists()) {
      await outputDir.create(recursive: true);
    }

    final inputFileName = p.basenameWithoutExtension(inputPath);
    // Native extractor works best with m4a (AAC)
    final actualFormat = format.toLowerCase() == 'mp3' ? 'm4a' : format.toLowerCase();
    final outputPath = p.join(outputDir.path, '$inputFileName.$actualFormat');

    String fileSizeStr = "0 MB";
    try {
      final file = File(inputPath);
      final bytes = await file.length();
      fileSizeStr = "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
    } catch (_) {}

    final job = ConversionJob(
      id: id,
      inputPath: inputPath,
      outputPath: outputPath,
      fileSize: fileSizeStr,
      metadata: quality ?? "High Quality",
      trimStart: trimStart,
      trimEnd: trimEnd,
    );

    _jobs.add(job);
    _notify();

    _processJob(job);

    return job;
  }

  Future<void> _processJob(ConversionJob job) async {
    try {
      job.status = ConversionStatus.running;
      job.progress = 0.1;
      _notify();

      final file = File(job.inputPath);
      if (!await file.exists()) {
        throw Exception("File does not exist");
      }

      // Native extraction
      await _channel.invokeMethod('extractAudio', {
        'inputPath': job.inputPath,
        'outputPath': job.outputPath,
        'trimStart': job.trimStart != null ? (job.trimStart! * 1000000).round() : null,
        'trimEnd': job.trimEnd != null ? (job.trimEnd! * 1000000).round() : null,
        'jobId': job.id,
      });

      job.status = ConversionStatus.completed;
      job.progress = 1.0;
      job.endTime = DateTime.now();
      _notify();

    } catch (e) {
      job.status = ConversionStatus.failed;
      job.error = e.toString();
      job.endTime = DateTime.now();
      _notify();
    }
  }

  Future<void> cancel(String jobId) async {
    final jobs = _jobs.where((j) => j.id == jobId);
    if (jobs.isNotEmpty) {
      final job = jobs.first;
      if (job.status == ConversionStatus.running) {
        await _channel.invokeMethod('cancelExtraction');
      }
    }
  }

  Future<void> deleteJob(String jobId) async {
    try {
      final index = _jobs.indexWhere((j) => j.id == jobId);
      if (index != -1) {
        final job = _jobs[index];
        final file = File(job.outputPath);
        if (await file.exists()) {
          await file.delete();
        }
        _jobs.removeAt(index);
        _notify();
      }
    } catch (e) {
      print("Error deleting job: $e");
    }
  }
}

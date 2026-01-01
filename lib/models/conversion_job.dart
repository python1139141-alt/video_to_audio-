enum ConversionStatus {
  pending,
  validating,
  running,
  completed,
  failed,
}

class ConversionJob {
  final String id;
  final String inputPath;
  final String outputPath;
  ConversionStatus status;
  double progress;
  String? error;
  DateTime? startTime;
  DateTime? endTime;
  String? fileSize;
  String? metadata;
  double? trimStart;
  double? trimEnd;

  ConversionJob({
    required this.id,
    required this.inputPath,
    required this.outputPath,
    this.status = ConversionStatus.pending,
    this.progress = 0.0,
    this.error,
    this.startTime,
    this.endTime,
    this.fileSize,
    this.metadata,
    this.trimStart,
    this.trimEnd,
  });

  String get fileName => inputPath.split('/').last;
  String get outputFileName => outputPath.split('/').last;

  Map<String, dynamic> toJson() => {
        'id': id,
        'inputPath': inputPath,
        'outputPath': outputPath,
        'status': status.index,
        'progress': progress,
        'error': error,
        'startTime': startTime?.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'fileSize': fileSize,
        'metadata': metadata,
        'trimStart': trimStart,
        'trimEnd': trimEnd,
      };

  factory ConversionJob.fromJson(Map<String, dynamic> json) {
    return ConversionJob(
      id: json['id'],
      inputPath: json['inputPath'],
      outputPath: json['outputPath'],
      status: ConversionStatus.values[json['status'] ?? 0],
      progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
      error: json['error'],
      startTime: json['startTime'] != null ? DateTime.parse(json['startTime']) : null,
      endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
      fileSize: json['fileSize'],
      metadata: json['metadata'],
      trimStart: (json['trimStart'] as num?)?.toDouble(),
      trimEnd: (json['trimEnd'] as num?)?.toDouble(),
    );
  }
}

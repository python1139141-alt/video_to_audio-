import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:video_to_audio/services/conversion_service.dart';
import 'package:video_to_audio/models/conversion_job.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

class ProcessingScreen extends StatefulWidget {
  final String jobId;
  const ProcessingScreen({super.key, required this.jobId});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
  }

  String _calculateRemainingTime(double progress) {
    if (progress <= 0 || progress >= 1) return "";
    if (_startTime == null) return "";

    final elapsed = DateTime.now().difference(_startTime!);
    if (elapsed.inMilliseconds == 0) return "";

    final totalEstimated = elapsed.inMilliseconds / progress;
    final remaining = totalEstimated - elapsed.inMilliseconds;
    
    final seconds = (remaining / 1000).round();
    if (seconds < 1) return "~1 sec remaining";
    return "~$seconds sec remaining";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Converting",
          style: TextStyle(
            fontSize: 18, 
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<ConversionJob>>(
        stream: ConversionService().jobsStream,
        initialData: ConversionService().jobs,
        builder: (context, snapshot) {
          final jobs = snapshot.data ?? [];
          final job = jobs.firstWhere(
            (j) => j.id == widget.jobId, 
            orElse: () => ConversionJob(id: '', inputPath: '', outputPath: '')
          );
          
          if (job.id.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Job not found or already removed", style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Go Back"),
                  ),
                ],
              ),
            );
          }

          final bool isDone = job.status == ConversionStatus.completed;
          final bool isFailed = job.status == ConversionStatus.failed;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              children: [
                const SizedBox(height: 20),
                _buildLargePreview(job),
                const SizedBox(height: 32),
                Text(
                  job.fileName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "${job.fileSize ?? '0 MB'} • ${job.metadata ?? 'Audio'}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                _buildProgressSection(job),
                const Spacer(),
                if (isDone) ...[
                   SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Share.shareXFiles([XFile(job.outputPath)], text: job.fileName);
                      },
                      icon: const Icon(Icons.share, color: Colors.white),
                      label: const Text("Share Converted Audio", style: TextStyle(color: Colors.white, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final success = await ConversionService().saveToDownloads(job);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(success ? "Saved to Downloads" : "Failed to save file")),
                          );
                        }
                      },
                      icon: const Icon(Icons.download, color: Colors.white),
                      label: const Text("Save to Device", style: TextStyle(color: Colors.white, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () {
                      if (isDone || isFailed) {
                        Navigator.pop(context);
                      } else {
                        ConversionService().cancel(job.id);
                        Navigator.pop(context);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.white.withOpacity(0.15)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: isDone ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.transparent,
                    ),
                    child: Text(
                      isDone ? "Back to Home" : (isFailed ? "Dismiss" : "Cancel Conversion"),
                      style: const TextStyle(
                        color: Colors.white, 
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "Keep this screen open while converting",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _buildLargePreview(ConversionJob job) {
    final inputExt = job.inputPath.split('.').last.toUpperCase();
    final outputExt = job.outputPath.split('.').last.toUpperCase();

    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        image: const DecorationImage(
          image: NetworkImage('https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&q=80&w=1000'),
          fit: BoxFit.cover,
          opacity: 0.6,
        ),
        color: const Color(0xFF1E293B),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Semi-transparent overlay to make it darker
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Colors.black.withOpacity(0.2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.black38,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12, width: 1),
            ),
            child: Icon(
              job.status == ConversionStatus.completed ? Icons.check : Icons.music_note, 
              color: Colors.white, 
              size: 32
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "$inputExt → $outputExt", 
                style: const TextStyle(
                  color: Colors.white, 
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                )
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection(ConversionJob job) {
    final isDone = job.status == ConversionStatus.completed;
    final isFailed = job.status == ConversionStatus.failed;
    final remainingTime = _calculateRemainingTime(job.progress);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isDone ? "COMPLETED" : (isFailed ? "FAILED" : "PROCESSING"),
              style: TextStyle(
                color: isFailed ? Colors.redAccent : const Color(0xFF3B82F6),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                fontSize: 13,
              ),
            ),
            if (!isDone && !isFailed && remainingTime.isNotEmpty)
              Text(
                remainingTime,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 13,
                ),
              ),
            if (isFailed && job.error != null)
               Expanded(
                 child: Text(
                   job.error!,
                   maxLines: 1,
                   overflow: TextOverflow.ellipsis,
                   style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                 ),
               ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          "${(job.progress * 100).toInt()}%",
          style: const TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 16),
        LinearPercentIndicator(
          lineHeight: 10.0,
          percent: job.progress.clamp(0.0, 1.0),
          padding: EdgeInsets.zero,
          barRadius: const Radius.circular(5),
          backgroundColor: const Color(0xFF1E293B),
          progressColor: const Color(0xFF3B82F6),
          animation: false,
        ),
      ],
    );
  }
}
